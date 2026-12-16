"""Unit tests for dual-mode (Driver = Human vs Bot), Inbox vs Backlog, and Epic/container guards in pipeline-dispatch.py."""
import importlib.util
import os
import pathlib
import tempfile
import unittest
from unittest.mock import patch

HERE = pathlib.Path(__file__).resolve().parent
SCRIPTS = HERE.parents[1] / "scripts"


def load_dispatcher():
    env_patch = {
        "PIPELINE_REPO": "o/r",
        "PIPELINE_OWNERS": "owner",
        "PR_AGENT_HANDLE": "/devbot",
        "PIPELINE_BOT_LOGINS": "bot",
    }
    with patch.dict(os.environ, env_patch):
        spec = importlib.util.spec_from_file_location("pipeline_dispatch_dual_mode", SCRIPTS / "pipeline-dispatch.py")
        assert spec and spec.loader
        mod = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mod)
        return mod


pd = load_dispatcher()


def item(n, status, driver="Human", track="fast-path", priority="P1", issue_type="", sub_issues=None, is_container=False):
    return {
        "number": n,
        "title": f"Item {n}",
        "status": status,
        "driver": driver,
        "track": track,
        "priority": priority,
        "issue_type": issue_type,
        "sub_issues": sub_issues or {"total": 0, "completed": 0, "percent_completed": 0},
        "is_container": is_container,
        "state": "OPEN",
        "prs": [],
    }


class DualModePureDecisions(unittest.TestCase):
    def test_needs_triage_only_runs_on_driver_bot_leaf_in_backlog_or_answered_your_turn(self):
        self.assertFalse(pd.needs_triage(item(1, "Inbox", driver="Bot"), []))
        self.assertFalse(pd.needs_triage(item(2, "Backlog", driver="Human"), []))
        self.assertFalse(pd.needs_triage(item(3, "Backlog", driver="Bot", issue_type="Epic"), []))
        self.assertFalse(pd.needs_triage(item(4, "Backlog", driver="Bot",
                                              sub_issues={"total": 2, "completed": 1}), []))
        self.assertTrue(pd.needs_triage(item(5, "Backlog", driver="Bot"), []))
        # Already triaged as ready in Backlog with no newer answer -> not due again
        triaged = [{"id": 1, "user": {"login": "bot"}, "body": "🤖 ok\n<!-- triage outcome=ready -->"}]
        self.assertFalse(pd.needs_triage(item(5, "Backlog", driver="Bot"), triaged))
        # C1: Backlog card with prior clarify/left marker (e.g., returned from Your turn when batch overflowed) IS due!
        clarified = [
            {"id": 1, "user": {"login": "bot"}, "body": "🤖 ask\n<!-- triage outcome=clarify -->"},
            {"id": 2, "user": {"login": "owner"}, "body": "/devbot answer: 1A"},
        ]
        self.assertTrue(pd.needs_triage(item(5, "Backlog", driver="Bot"), clarified, owners=("owner",)))
        left_mark = [{"id": 1, "user": {"login": "bot"}, "body": "🤖 left\n<!-- triage outcome=left -->"}]
        self.assertTrue(pd.needs_triage(item(5, "Backlog", driver="Bot"), left_mark))
        # C4: CLOSED issues are never due for triage or pickup.
        closed_item = {**item(8, "Backlog", driver="Bot"), "state": "CLOSED"}
        self.assertFalse(pd.needs_triage(closed_item, []))
        self.assertEqual(pd.pickup_order([{**item(9, "Up next", driver="Bot"), "state": "CLOSED"}]), [])
        # Answered Your turn -> due for Driver=Bot leaf only
        self.assertTrue(pd.needs_triage(item(6, "Your turn", driver="Bot"), clarified, owners=("owner",)))
        self.assertFalse(pd.needs_triage(item(7, "Your turn", driver="Human"), clarified, owners=("owner",)))

    def test_free_slots_and_pickup_order_ignore_human_cards_and_containers(self):
        items = [
            item(1, "In progress", driver="Human"),
            item(2, "In progress", driver="Human", issue_type="Epic"),
            item(3, "In progress", driver="Bot"),
            item(4, "Up next", driver="Human", priority="P0"),
            item(5, "Up next", driver="Bot", issue_type="Epic", priority="P0"),
            item(6, "Up next", driver="Bot", priority="P2"),
            item(7, "Up next", driver="Bot", priority="P1"),
        ]
        # Only #3 consumes a bot WIP slot (1 of 2 used -> 1 free).
        self.assertEqual(pd.free_slots(items, wip=2), 1)
        # Only #7 then #6 are eligible for bot pickup (#4 Human, #5 Epic skipped).
        self.assertEqual([i["number"] for i in pd.pickup_order(items)], [7, 6])


class DualModeJobs(unittest.TestCase):
    def setUp(self):
        self.tmp = pathlib.Path(tempfile.mkdtemp(prefix="pd-dual-mode-"))
        pd.STATE = self.tmp
        pd.PR_STATE = self.tmp / "pr"
        pd.LAST_STATUS = self.tmp / "last-status.json"
        pd.DISPATCH = self.tmp / "dispatches.jsonl"
        pd.RESULTS = self.tmp / "results"
        pd.LOGS = self.tmp / "logs"
        pd.out.clear()
        pd.err_out.clear()
        pd.MOVED.clear()

    def test_job_work_never_flags_human_in_progress_cards_as_orphans_and_warns_once_on_bot_epic(self):
        items = [
            item(1, "In progress", driver="Human"),
            item(2, "In progress", driver="Human", issue_type="Epic"),
            item(3, "Up next", driver="Bot", issue_type="Epic"),
        ]
        moves, comments = [], []
        reported = set()
        with patch.object(pd, "try_move", lambda n, s, **kw: moves.append((n, s)) or True), \
                patch.object(pd, "comment_on", lambda n, body: comments.append((n, body))), \
                patch.object(pd, "dispatch_work", lambda *a, **kw: self.fail("must not dispatch")):
            pd.job_work(items, [], reported)
            pd.job_work(items, [], reported)
        self.assertEqual(moves, [])  # #1 and #2 untouched (no orphan bounce to Your turn!)
        self.assertEqual(len(comments), 1)
        self.assertEqual(comments[0][0], 3)
        self.assertIn("container-guard", comments[0][1])

    def test_job_triage_moves_answered_your_turn_back_to_backlog_and_skips_inbox(self):
        items = [
            item(1, "Inbox", driver="Bot"),
            item(2, "Backlog", driver="Human"),
            item(3, "Your turn", driver="Bot"),
        ]
        answered = [
            {"id": 10, "user": {"login": "bot"}, "body": "🤖 ask\n<!-- triage outcome=clarify -->"},
            {"id": 11, "user": {"login": "owner"}, "body": "/devbot answer: 1A"},
        ]
        moves, spawned = [], []
        with patch.object(pd, "comments_of", lambda n: answered if n == 3 else []), \
                patch.object(pd, "responders_of", lambda n: ("owner",)), \
                patch.object(pd, "react", lambda cid: None), \
                patch.object(pd, "react_issue", lambda n: None), \
                patch.object(pd, "try_move", lambda n, s, **kw: moves.append((n, s, kw.get("expect"))) or True), \
                patch.object(pd, "spawn", lambda kind, n, title, ctx: spawned.append((kind, ctx["items"])) or (999, "t1")), \
                patch.object(pd, "record", lambda recs, rec: recs.append(rec)):
            pd.job_triage(items, [], set())
        self.assertEqual(moves, [(3, "Backlog", "Your turn")])
        self.assertEqual(spawned, [("triage", "#3")])


if __name__ == "__main__":
    unittest.main()
