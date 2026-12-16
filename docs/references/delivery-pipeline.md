# Delivery Pipeline

How one backlog item moves from `Inbox` to a PR that is ready for the human to
merge, and which transitions are made by the human, by an agent in session, or
by a scheduled job. This doc is the state machine that ties together
[Task Tracking](task-tracking.md) (the item), the Frontier Pipeline
(`docs/frontier-pipeline.md`, [ADR 0012](../adr/0012-frontier-pipeline-everywhere.md))
(the work), and the PR Review Process (`docs/references/pr-review.md`) (the PR).
Those docs stay canonical for their own rules; this one defines only the states,
the transitions, and who fires them.

Repos adopt it by mapping each state and hook to their tracker and scheduler. A
repo without automation runs the same machine by hand: every `[C]` transition
below can be done by a human or an in-session agent.

---

## Actors

| Tag | Actor | Examples |
|-----|-------|----------|
| `[H]` | Human owner | Selects work, answers gates, merges |
| `[A]` | Agent in a working session | Moves its own item at each stage boundary |
| `[C]` | Scheduled job (cron) that dispatches a fresh agent session | Triage, work pickup, PR review, babysit |
| `[G]` | Tracker automation built into the platform | Close issue on merge |

**Runtime.** Two runtimes start the scheduled jobs and their sessions: systemd
timers with a T3 Code server (`docs/t3/README.md`, primary) and Hermes
(`docs/hermes/README.md`). Both run the Frontier Pipeline
([ADR 0007](../adr/0007-frontier-pipeline-on-pi.md),
[ADR 0012](../adr/0012-frontier-pipeline-everywhere.md)) and install the same
`work-item`, `plan`, `implement`, `review`, `run-plan`, `architecture-model`,
`backlog`, `triage-backlog`, `pull-request`, and `babysit-pr`
skills (OpenCode was retired by [ADR 0011](../adr/0011-retire-opencode.md)).

Scheduled jobs follow the PR automation pattern (`docs/hermes/pr-automation.md`):
the tick is a deterministic script with no LLM call, reads tracker state,
and launches detached agent sessions. The tick never does the work inline.

---

## Item fields

These extend the [recommended vocabulary](task-tracking.md#recommended-vocabulary).

| Field | Values | Set by |
|-------|--------|--------|
| Status | `Inbox` (open intake; no bot acts on it), `Backlog` (lead-accepted work; `Driver = Bot` leaf triage starts here), `Ready` (shaped pool, not yet committed), `Up next` (committed short queue), `In progress`, `In review`, `Your turn` (bot pause bucket), `Icebox` (board: `Later`), `Done`, `Canceled` | See transitions |
| Driver | `Human` (default; no unattended bot acts on the card), `Bot` (unattended pipeline runs on leaf items) | Human owner only (except `<!-- bot-created -->` owner-approved leaf follow-ups, which board sync adds to `Backlog` with `Driver = Bot`). Containers (`Type: Epic` or issues with open sub-issues) always stay `Driver = Human` |
| Waiting for (display only) | `💬 answer`, `👍 approve`, `🛠️ unblock`, `⚖️ decide on PR`, `🔀 merge PR`; `⏳ Bot's turn` while a valid reply waits for the dispatcher | Whoever moves the card into `Your turn` sets it, whoever moves it out clears it; board sync (`scripts/board-sync.py`) corrects it. **No bot reads it to decide anything.** |
| Stage | `Plan`, `Execute`, `Research`, `PR` (legacy `Design` still accepted by the dispatcher for historical markers) | The working agent, at each stage boundary. Fast-path starts at `Execute`; spikes use `Research` |
| Autonomy | `gated` (default when empty), `auto` | Human only |
| Track | `fast-path`, `standard-implementation`, `analysis-spike`, `docs-process` (exact spellings) | Triage; a working agent may promote fast-path to standard. Prototype items run as `standard-implementation` with `PROTOTYPE.md` as the input to `Plan`; documented items run the same `Plan` stage directly from the issue. With `Autonomy: auto`, the Plan gate is skipped unless the plan proposes or changes a pattern catalog entry or hits a STOP-class decision |
| Priority, Kind, Origin | As in task tracking | Triage fills gaps |

`Your turn` is strictly the **bot pause bucket**: a bot needs a person to answer
questions, approve a gate, unblock a bot, decide on a PR, or merge it.
`Waiting for` says which. Filter the board on `status:"Your turn"` and group by
`Waiting for` for the person's action queue. Human-driven blocked work stays in
`In progress` with the `blocked` label instead of entering `Your turn`.
Which kind of wait it is comes from the newest bot marker on the issue (a gate
marker means approve, a `blocked` marker means unblock, `triage outcome=clarify`
means answer; a marker in a person's comment never counts) or, for a PR, from
its labels (`needs-human:decision` means decide on PR, `needs-human:merge` means merge PR). Close proposals never count. Every
move into `Your turn` needs an audit comment.

---

## 1. Item lifecycle

Edge labels name the actor; the table below gives each transition's trigger.
Unattended bot transitions (`[C]`, `[A]`) run **only** on leaf items with
`Driver = Bot` (never `Driver = Human`, never `Inbox`, and never containers
such as `Type: Epic` or issues with open sub-issues).

```mermaid
stateDiagram-v2
  direction LR
  state "Your turn" as Turn
  state "Up next" as UpNext
  state "In progress" as InProg
  state "In review" as InRev
  [*] --> Inbox: T0 (human)
  Inbox --> Backlog: T1 H
  [*] --> Backlog: T1b A (approved bot follow-up)
  Backlog --> Ready: T2 C (Driver=Bot)
  Backlog --> Turn: T3 C (Driver=Bot)
  Turn --> Backlog: T4 H+C
  Turn --> Icebox: T5 H
  Turn --> Canceled: T7 H
  Backlog --> Icebox: T5 H
  Ready --> Icebox: T5b H
  Icebox --> Backlog: T6 H
  Backlog --> Canceled: T7 H
  Ready --> UpNext: T8 H
  UpNext --> InProg: T9 C (Bot) / H
  InProg --> Turn: T10 A
  Turn --> InProg: T11 H+C
  Turn --> Canceled: T12 H
  InProg --> Turn: T13 A
  InProg --> InProg: blocked label (Human)
  Turn --> InProg: T14 H+C
  InProg --> InRev: T15 A (Bot) / sync (Human PR)
  InRev --> InProg: T16 H
  InRev --> Done: T17 G
  Turn --> Done: T18 H+A
  Done --> [*]
  Canceled --> [*]
```

| # | From → To | Actor | Trigger |
|---|-----------|-------|---------|
| T0 | new → `Inbox` (`Driver = Human`) | H / board sync | Open intake. Anyone can file issues; no bot touches `Inbox` |
| T1 | `Inbox` → `Backlog` | H (lead/owner) | Lead accepts the item into the backlog and keeps `Driver = Human` or switches a leaf item to `Driver = Bot` |
| T1b | new → `Backlog` (`Driver = Bot`) | A after explicit human approval, then board sync | Approved `<!-- bot-created -->` leaf follow-up. Agents create no items without explicit owner approval ("Finish in task") and never create an Epic with `<!-- bot-created -->` |
| T2 | `Backlog` → `Ready` | C triage (`Driver = Bot` leaf) / H | Item meets the Definition of Ready; empty fields filled. `Ready` is the shaped pool, not yet committed |
| T3 | `Backlog` → `Your turn` (Waiting for: answer) | C triage (`Driver = Bot` leaf) | Information the sources cannot supply, or an owner-list decision (split, defer); at most three numbered questions with recommended answers. Exact duplicates and already-fixed items get a **close proposal** instead (T7b) |
| T4 | `Your turn` (answer) → `Backlog`, then `Ready` (or back to `Your turn`) | H, then C triage | The owner answers with `answer:`; the card returns to `Backlog` and the next triage pass re-checks readiness |
| T5, T5b | `Inbox` / `Backlog` / `Ready` / `Your turn` → `Icebox` (`Later`) | H | Defer |
| T6 | `Icebox` (`Later`) → `Backlog` | H | Revive |
| T7 | `Inbox` / `Backlog` / `Your turn` → `Canceled` | H | Reject |
| T7b | `Your turn` → `Done` / `Canceled` | C board sync | A close proposal (exact duplicate, already fixed, or implemented by a merged PR with a closing keyword) got no owner reply within 48 hours; the issue is closed with the evidence. Never runs on Epics/containers. Any owner reply before the deadline wins; in `Your turn` only `close` or `keep` answer a close proposal, so `approve` and `reject` never do |
| T8 | `Ready` → `Up next` | H (lead/owner) | Commit to the prioritized short queue. Pull-next queue for humans; explicit "go" switch for bots. Bots never pull from `Ready` |
| T9 | `Up next` → `In progress` | C dispatch (`Driver = Bot` leaf) / H | Pickup under the bot WIP limit (`Driver = Bot`), or developer pulls work (`Driver = Human`) |
| T10 | `In progress` → `Your turn` (Waiting for: approve) | A (`Driver = Bot`) | Gate reached; gate comment posted ([§3](#3-gate-protocol)); the comment is the audit comment for the move |
| T11 | `Your turn` (approve) → `In progress` | H, then C dispatch | `approve` or `revise:` reply. The dispatcher moves the item, then resumes a session |
| T12 | `Your turn` (approve) → `Canceled` | H | `reject` reply |
| T13 | `In progress` → `Your turn` (Waiting for: unblock) | A (`Driver = Bot`) | External blocker, recorded on the item in a comment with the `blocked` marker |
| T14 | `Your turn` (unblock) → `In progress` | H, then C dispatch | `unblock:` reply. The dispatcher moves the item, then resumes a session |
| T15 | `In progress` → `In review` | A (`Driver = Bot`) / C board sync (`Driver = Human` leaf) | PR opened and linked to the item. For `Driver = Human` leaf cards, `board-sync` auto-moves to `In review` when a non-draft PR opens (draft PRs stay `In progress`) |
| T16 | `In review` → `In progress` | H | Rework beyond the PR's scope |
| T17 | `In review` → `Done` | G | PR merged; leaf item closes (`Closes #<leaf>`; child PRs use `Part of #<epic>`, never `Closes #<epic>`) |
| T18 | `Your turn` (approve) → `Done` | H, then A | `approve` on a Findings gate. The resumed session captures the follow-ups the reply approved, then closes the item |

Rules:

- **Dual-mode isolation (`Driver`) and human takeover.** Unattended bots (`triage`, `work`) act only on open `Driver = Bot` leaf items. `Driver = Human` items can freely occupy `In progress` and `In review` without consuming bot WIP slots or triggering orphan detection. Developers opt human PRs into `pr-sweep` via labels (`review-bot:queued`, `fix-bot:queued`) or comments (`/devbot review`, `/devbot fix`). To take over a bot-opened PR cleanly, set `Driver = Human`, add the durable opt-out label `fix-bot:paused`, and remove `fix-bot:owns-branch` — `pr-sweep` skips any PR carrying `fix-bot:paused` regardless of historical verdicts, claims, or dispatches until a person removes the label.
- **Container guard (Epics & Sub-issues).** Any issue with `Type: Epic` or open sub-issues is a container: it stays `Driver = Human`, is refused bot transitions (`Ready`, `Up next`, `In progress`, `In review` when `Driver = Bot`), is skipped by bot dispatchers with a one-time warning comment if misconfigured as `Driver = Bot`, and never receives automatic close proposals.
- **Triage may move** accepted `Driver = Bot` leaf items `Backlog` → `Ready` or `Your turn` and fill empty fields, and may post a close proposal that closes the item after 48 hours without an owner reply (T7b, `Driver = Bot` leaf items only). `Inbox → Backlog`, `Driver`, `Icebox` (`Later`), and `Canceled` stay human decisions.
- **`Up next` stays human-controlled for scheduling new work.** `Ready` is the shaped pool; `Up next` is the committed queue and the only gate on *what* gets worked. The one guarded exception is resuming *previously authorized* work: when a person replies `approve`, `revise:`, or `unblock:` while all bot WIP slots are full, the dispatcher queues that item in `Up next` with `--ack-reply <comment-id>`.
- **Intake approval boundary.** `board-sync` trusts `<!-- bot-created -->` only on leaf issues authored by an owner or configured bot login (never arbitrary external authors) and never routes Epics/containers to `Backlog + Driver = Bot`. `BOARD_SYNC_INTAKE=all` is a legacy single-mode override and must not be enabled on dual-mode boards.
- **Agents create no items without explicit owner approval** ("Finish in task" in `owner-policy.md`). Work that belongs to the item is done in the item; only genuine out-of-scope defects and 2–3-way epic splits are proposed, on the item or PR, for the human to approve in one comment.

---

## 2. Work inside `In progress`, by track

```mermaid
stateDiagram-v2
  state track <<choice>>
  [*] --> track
  track --> FastPath: fast-path
  track --> Standard: standard-implementation
  track --> Docs: docs-process
  track --> Spike: analysis-spike
  state FastPath {
    F1: Implement in a worktree
    F2: Verify with the repo's commands
    F1 --> F2
  }
  state Standard {
    P: Frontier plan (plan.md + model.docent.json) and fresh plan review
    GP: Plan gate [H] (skipped on Autonomy auto unless catalog changes)
    E: run-plan (implementer, fresh code review, model checks, gates)
    P --> GP
    GP --> E
  }
  state Docs {
    DP: Short plan.md (no model required)
    DGP: Plan gate [H] (skipped on Autonomy auto)
    DE: Implement and verify
    DP --> DGP
    DGP --> DE
  }
  state Spike {
    S1: Research and findings
    GS: Findings gate [H]
    S1 --> GS
  }
  FastPath --> OpenPR
  Standard --> OpenPR
  Docs --> OpenPR
  OpenPR: Author self-review, open PR linked to the item, request review, start babysit
  OpenPR --> [*]
  Spike --> [*]: Done, with follow-ups proposed
```

Gates:

| Gate | Track | Human reviews | Skippable |
|------|-------|---------------|-----------|
| Plan | standard, docs | Reviewed `plan.md` (+ `model.docent.json` summary & tour command on standard) | Skipped when Autonomy is `auto`, **except** when the plan proposes or changes a pattern catalog entry (always stops for the human) |
| Findings | spike | Findings and proposed follow-ups | No |
| Escalation | any | A STOP-class decision, epic split, or `run-plan` re-approval deviation | No |

Fast-path has no gate between `Up next` and the PR. If the work turns out not to
be fast-path, the agent promotes the item to `standard-implementation` and
enters the Plan gate. If a `standard-implementation` repository has no pattern
catalog yet, the session blocks cleanly (`Your turn`, `Waiting for: unblock`,
`<!-- blocked reason=missing-pattern-catalog -->`) and asks the owner to run
`map-patterns`.

---

## 3. Gate protocol

A gate is answered with one comment on the item. The human never needs to open
an agent session to move work.

| Step | Who | Action |
|------|-----|--------|
| 1 | `[A]` | Commits the gate artifacts, posts a gate comment on the item: stage, artifact links, the specific decisions needed, and the accepted replies. Moves the item to `Your turn` (Waiting for: approve), with the gate comment as the audit comment. Ends the session. |
| 2 | `[H]` | Replies per the [reply grammar](#7-dispatch-contract): `approve`, `revise: <answers>`, `discuss`, or `reject`. |
| 3 | `[C dispatch]` | Sees the reply, moves the item back to `In progress` (or `Canceled` on reject), and dispatches a session that resumes from the committed artifacts and the reply. On `discuss` it adds the parking marker and posts a note explaining how to continue, and does nothing else: the item waits for a live chat session (the owner says `discuss <owner/repo>#<N>` to the agent), which ends by posting a fresh gate and removing the marker. Removing the marker by hand and replying to the existing gate also resumes. |

The exact comment format, marker and reply rules are in the `backlog` skill.

**Planning without a live conversation.** A dispatched session cannot hold a
dialogue, so the Plan stage drafts `plan.md` (and `model.docent.json` on
`standard-implementation`) anyway, choosing defaults where it would have asked.
The Plan gate lists those as numbered decisions and questions, each with a
recommended answer, plus the model summary and `docent tour` command, so
`approve` accepts them all and `revise:` answers by number. Items too vague to
plan well are answered with `discuss` and scoped live with `scope`. The live
session commits and pushes the plan, removes the parking marker, and posts a
new Plan gate; the owner's `approve` resumes the pipeline into `run-plan`.

Resumption is from committed artifacts, never from session memory, so any
session can pick up any item.

---

## 4. PR lifecycle

The label machine is canonical in PR automation (`docs/hermes/pr-automation.md`).
This view adds where babysitting and the item fit.

```mermaid
stateDiagram-v2
  state "review-bot:queued" as RQ
  state "review-bot:running" as IR
  state "fix-bot:queued" as FQ
  state "needs-human:merge" as RM
  state "needs-human:decision" as Dec
  [*] --> RQ: author opens, labels, claims fix-bot [A]
  RQ --> IR: independent reviewer dispatched [C sweep]
  IR --> RM: READY with reviewed-at-head stamp [C sweep]
  IR --> FQ: FIX [C sweep]
  IR --> RQ: only checks pending, waits [C sweep]
  FQ --> RQ: fix bot fixes, answers threads, pushes [C sweep or A]
  IR --> Dec: BLOCKED or ESCALATE [C sweep]
  FQ --> Dec: fix-loop bound hit, fix round escalates [C sweep]
  Dec --> RQ: owner pushes or comments fix or review [H]
  RM --> RQ: new push demotes [C sweep]
  RM --> FQ: CI red or unanswered review thread [C sweep]
  RM --> Merged: merge gate met, human merges [H]
  Merged --> [*]: item Done [G], worktree removed [C dispatch]
```

Rules:

- **Babysit starts when the PR opens.** The author posts a *sweep-owned*
  babysit claim (see the dispatch contract) in the same step as requesting
  review. The sweep then runs one babysit round per new FIX verdict and per
  new completed bot review, with no watcher and no heartbeat to keep alive.
- **Bot reviews are input, never a verdict.** The babysitter triages them and
  may request another bot pass after fixing. **Cap: 5 bot-review rounds per
  PR**, counted as the number of completed reviews by the bot account on the
  PR (GitHub is the counter). At the cap the sweep stops dispatching bot
  rounds and the babysitter stops requesting them, listing any remaining
  findings on the PR for the independent reviewer.
- **The independent reviewer's fix-loop bound is unchanged** (see
  PR review loop rules in `docs/references/pr-review.md`).
- **Linking.** The PR body carries the item's closing reference (for GitHub,
  `Closes #N`) so the merge closes the item. The author moves the item to
  `In review` when the PR opens.

---

## 5. Scheduled jobs

```mermaid
flowchart LR
  subgraph Tracker
    Items[Items and fields]
    PRs[PRs and labels]
    Auto[Built-in automation]
  end
  subgraph Ticks[Scheduled ticks, no LLM]
    T[triage]
    D[dispatch]
    S[pr-sweep]
    Y[hygiene]
  end
  subgraph Sessions[Detached agent sessions]
    TS[Triage]
    WS[Work: fast-path or orchestrator]
    RS[Reviewer]
    BS[Babysitter]
  end
  H((Human))
  T --> TS --> Items
  D --> WS --> Items
  WS --> PRs
  S --> RS --> PRs
  S --> BS --> PRs
  PRs --> Auto --> Items
  Y --> H
  S -- READY, BLOCKED, stuck --> H
  D -- gate reached --> H
  H -- Up next, gate replies, answers, merge --> Tracker
```

| Job | Interval | Acts on | Dispatches | Notifies the human on |
|-----|----------|---------|------------|----------------------|
| triage | 15 min | `Driver = Bot` leaf items in `Backlog` (including recovery of an incomplete move or historical `left`); `Driver = Bot` leaf `Your turn` items waiting for an answer with a real responder `answer:` comment newer than the last triage marker | One triage session per batch | Questions/owner decisions and failures |
| dispatch | 3 min | `Driver = Bot` leaf gate/unblock replies, dead bot sessions, `Driver = Bot` leaf `Up next` items under the WIP limit, worktrees of `Done`/`Canceled` items | One work session per item | Gate reached (digest), repeated session failures |
| pr-sweep | 2 min | PR labels, verdicts, pushes, mentions, merges (both bot PRs and human PRs opted in via labels or comments) | Reviewer and babysitter sessions | READY, BLOCKED/ESCALATE, stuck |
| board-sync | 5 min | Off-board issues (`<!-- bot-created -->` leaf → `Backlog + Driver = Bot`; others & Epics → `Inbox + Driver = Human`), `Driver = Human` leaf auto-`In review` on non-draft PR, `Waiting for` drift, close proposals past deadline (non-containers only), merged PRs, PR cards, labels on closed PRs, unassigned PRs | None (script only) | Moves and closes it made |
| digest | Daily | Everything waiting on a person, open Epics whose sub-issues are 100% done, the backlog trend, recent issues not on the board | None (script only) | One list; silent when nothing waits (Mondays: the backlog lines anyway) |
| unheard | 5 min | Comments no bot will act on; bot comments missing the 🤖 (stays silent on `Driver = Human` cards unless addressed) | None (script only) | Nothing: it replies on the issue or PR |
| hygiene | Weekly | Whole board and open PRs | None | Stale `Your turn` cards, parked `discuss` items, PRs outside the review flow |

The reference implementation is `scripts/pipeline-dispatch.py`
(`triage`, `work`, `hygiene` subcommands) with its session prompts in
`scripts/pipeline-prompts/`; the PR sweep is `scripts/pr-sweep-dispatch.py`.
Their headers list the configuration each repo supplies; `PIPELINE_LAUNCHER`
selects the runtime that starts the sessions (`hermes`, the default, or `t3`).

On a GitHub Project board, `scripts/gh-project.py` is the tracker adapter
(`list`, `prs`, `check`, `move`, `set`, `fields`, `labels`, `views`,
`link-subissue`, `migrate-your-turn`): the dispatcher's `PIPELINE_LIST_CMD`
and `PIPELINE_MOVE_CMD` call it, and sessions use it for every move so its
guards apply (a move into `Your turn`, `Done` or `Canceled` needs an audit
comment; `Inbox → Backlog` and `Driver` are owner-only; `Driver = Bot`
containers are refused bot transitions; `Up next` needs an owner reply; `Later`
and `Bot approvals` are owner-only; `Canceled` needs a `reject` reply or an
issue closed as not planned).
Statuses and fields have an internal name, used by scripts, skills and
markers, and a friendlier board name (`Icebox` shows as `Later`, `Track` as
`Size`, `Origin` as `Source`, `Autonomy` as `Bot approvals`); the adapter
accepts either (including legacy emoji-prefixed names during migration).
`scripts/board-sync.py` is the script-only sync job: it adds off-board issues
(owner-approved `<!-- bot-created -->` leaf issues to `Backlog` with
`Driver = Bot`, all other issues and all Epics/containers to `Inbox` with
`Driver = Human`), auto-moves `Driver = Human` leaf cards from `In progress` to
`In review` when a linked non-draft PR opens, keeps `Waiting for` truthful,
links open PRs to their cards, assigns an open PR with no assignee to the
assignees of the issues it closes (else the first owner), moves PR cards a
person put on the board with their PR (merged → `Done`, closed → `Canceled`,
open → `In review` or `Your turn`; never out of `Later`), removes workflow
labels from merged and closed PRs, proposes closing leaf items a merged PR
implemented (skipping Epics/containers), and closes close proposals nobody
answered within 48 hours. `board-sync.py --digest` is the daily owner digest
(including open Epics whose sub-issues are 100% completed).
With Jira configured (an https `JIRA_BASE_URL`, `JIRA_PROJECTS` and the secret
`JIRA_PAT`, a Jira Server or Data Center token), board sync also links open
issues and PRs to the Jira issues they name (`ABC-123` in the title or body):
the Jira issue gets an "implemented by" link and the GitHub item one comment.
Statuses are not synced. `JIRA_MATCH_TITLES=1` also matches an item without a
key to the one Jira issue with the same summary. `board-sync.py --jira-check`
tests the settings.
One board can serve several repositories: list them in `repositories` in the
board config (or `PIPELINE_REPOSITORIES`), each with its `checkout` and
optional `base`, `branch_template` and `worktree_root`. A repository without
its own `base` or `branch_template` uses `PIPELINE_BASE` and
`PIPELINE_BRANCH_TEMPLATE`. The primary repository (`PIPELINE_REPO`, or
`repo` in the board config) keeps its state directory and worktree root;
each other repository gets its own state directory and, by default,
`<checkout>-worktrees`. No two repositories may share a checkout or worktree
root. The pipeline, board sync, the digest and the unheard job then work on
each repository in turn, each with its own state; the PR sweep keeps one
state for all of them. Output lines name the repository, and limits on moves
and replies per run apply to each repository. The WIP limits hold across the
board. Every job needs the same `PIPELINE_REPO` and board config, so they
agree which repository is primary. Board sync says once a day when the board
has cards from a repository that is not listed: no bot moves them.
`scripts/unheard.py` replies once per batch to comments no bot will act on (a
card no bot reads, a mistyped handle, a command in the wrong place or from
someone the bots do not take instructions from) and says what to do instead.
All three read their settings from environment variables or the JSON
file named by `GH_PROJECT_CONFIG`.

**WIP limit.** Counts `Driver = Bot` leaf items in `In progress` plus the PR sweep's running
fix-bot rounds (both dispatchers read the same `PIPELINE_WIP`); `Driver = Human`
items, `Your turn`, and `In review` do not hold a slot. Start at **2** and raise it once
throughput is stable. Resumes (T11, T14) are served before new pickups and also
need a free slot. New pickups take `Driver = Bot` leaf `Up next` items in Priority order, oldest
first within a priority, and stop at `PIPELINE_WIP_CODING` running new-item
sessions (default: the WIP limit), so the rest stays free for resumes and fix
rounds.

**Quiet hours.** With `PIPELINE_QUIET_HOURS` (for example `22:00-07:00`)
and/or `PIPELINE_QUIET_WEEKENDS=1`, the jobs in `PIPELINE_QUIET_MODES`
(default `work pr`) start no session; finished results are still delivered.
`PIPELINE_FORCE=1` overrides it for one run. A job whose every tick fails
sends one alert, repeats it at most hourly, and sends one line when it runs
again. A triage result that asks the owner something always notifies.

**Isolation.** One worktree and branch per item, named per the dispatch
contract. The claim comment (`work: session=…`) is an audit trail for humans:
dispatch records, not claims, guarantee one session per item (§7), so a retried
session simply overwrites the claim a dead session left behind.

---

## 6. Human touchpoints

| Touchpoint | Where | Frequency |
|------------|-------|-----------|
| Select `Up next` (and Icebox/Cancel) | Board | Per item |
| Answer clarification questions | Item comment | When triage asks |
| Plan gate | Item comment | Standard and docs items (skipped on `Autonomy: auto` unless catalog changes) |
| Findings gate | Item comment | Spikes |
| Approve proposed follow-ups | One comment | When proposed |
| ESCALATE / BLOCKED answers | Item or PR comment | When raised |
| Merge | PR | Per PR |

A fast-path item needs two touches: select and merge.

---

## 7. Dispatch contract

Everything a deterministic dispatcher needs to decide the next action from
tracker state alone. Sessions and scripts both follow it.

**People.** The *owner* is the allowlist of tracker logins the repo names
(hook). Gate decisions (`approve`, `revise:`, `discuss`, `reject`) count
only from an owner. Answers (`answer:`), unblock replies (`unblock:`) and
close-proposal replies (`close`, `keep`) also count from the item's
assignees and the configured responders (`PIPELINE_RESPONDERS`). The bot's
own logins never count, even if listed: `PIPELINE_BOT_LOGINS`, the `@`
handles, or else the account `gh` is logged in as (a `/` handle names no
account). On a shared account an owner comment counts only without a
pipeline marker. On a PR, commands count from the owners, the configured
responders, the PR's assignees and the assignees of the issues it closes
in the same repository; hidden markers count only from the owners and the
bot's logins, review threads only when one of them started it, and PRs from
forks are skipped (`docs/hermes/pr-automation.md`, "Who the sweep listens to").

**Reply grammar.** A reply is an owner comment whose first non-empty line is
`<handle> <verb>[:] <body>`, where `<handle>` is one of the agent's handles
(`PR_AGENT_HANDLE`, default `/devbot`) and `<verb>` is one of `answer:`,
`approve`, `revise:`, `discuss`, `reject`, `unblock:`, `close`, `keep` (on an
item) or `review`, `fix`, `fix rebase`, `fix merge` (on a PR). One parser,
`scripts/commands.py`, serves every script: it is case-insensitive and
accepts common slips (`\devbot`, a trailing `:` or `,`, `approved`,
`answers:`), but a first line ending in `?` or free text after the handle is
discussion, never a command. The rest of the comment is the reply's body
(answers, reasons). Edits after posting are ignored; the dispatcher reads the
comment as first seen. An owner comment that looks like a reply but cannot be
read gets one `🤖` note with the accepted forms, marked
`<!-- reply-unreadable comment=<id> -->`, so it is answered once.

| Reply | Valid when the item is | Dispatcher action |
|-------|------------------------|-------------------|
| `approve` | `Your turn` (approve) | Move to `In progress`; resume the next step for the gate's stage (table below) |
| `revise: …` | `Your turn` (approve) | Move to `In progress`; rerun the gated stage with the reply |
| `discuss` | `Your turn` (approve) | Add the parking marker; no session |
| `reject` | `Your turn` (approve) | Move to `Canceled` with the reply as the reason |
| `unblock: …` | `Your turn` (unblock) | Move to `In progress`; resume the blocked stage with the reply |

Each kind of wait has its own verbs, so a reply fits exactly one question: `answer:` for questions, `approve`/`revise:`/`discuss`/`reject` for a gate, `unblock:` for a blocker, `fix`/`review` on the PR for a PR decision or merge. A reply answers the most recent gate marker older than it. Each reply is acted
on once: the dispatcher records the reply's comment ID in its dispatch record
and skips IDs it has recorded.

| Gate stage | Next step on `approve` |
|------------|------------------------|
| `Design` | `Plan` |
| `Plan` | `Execute` |
| `Findings` | Capture approved follow-ups, then close the item as `Done` |
| `Escalation` | Continue the stage that escalated, using the recommended answers |

**Markers** (HTML comments at the end of a comment, so scripts need no LLM):

| Marker | Posted by | In |
|--------|-----------|----|
| `<!-- gate stage=<Stage> head=<sha> branch=<branch> plan=<dir> -->` | Working session | Gate comment |
| `<!-- triage outcome=<ready\|clarify> fields="…" decided="…" -->` | Triage session | Its one comment per item per pass. `fields` lists the fields it set, `decided` the gaps it filled from the sources without asking |
| `<!-- blocked reason=<slug> -->` | Working session or dispatcher | The comment that moves an item to `Your turn` (unblock) |
| `<!-- close-proposal reason=duplicate\|fixed dup=<N\|-> pr=<N\|-> auto_close_after=<UTC ISO> -->` | Triage session or board sync | A close proposal, with the label `needs-human:approve-close` |
| `<!-- bot-created source=… -->` | Any session that captures an approved leaf item | The new item's body; board sync sends leaf items to `Backlog` (`Driver = Bot`), and all other issues and all Epics/containers to `Inbox` (`Driver = Human`) |
| `<!-- dispatcher container-guard -->` | Dispatcher | One-time warning when an Epic or issue with open sub-issues has `Driver = Bot` |
| `<!-- reply-unreadable comment=<id> -->` | Dispatcher | Its one note on an unreadable reply |
| `work: session=<id> heartbeat=<UTC ISO>` / `work: released` | Working session | The item's claim comment (edited, never reposted) |

**Parking marker.** A `discuss` reply is parked with the label
`needs-human:discussion` (`PIPELINE_PARK_LABEL`; the older `pipeline:discuss`
is still honoured). The dispatcher skips
parked items. The live session removes it when it posts the next gate.

**Naming.** Branch from the dispatcher (`{branch}`; default `item/<N>`, configurable with `PIPELINE_BRANCH_TEMPLATE`; an item that already has work keeps its existing branch). Worktree: chosen by the dispatcher and passed to
the session (one per item, reused across its sessions). Plan directory: under
the repo's plan root, a directory name ending in `-item<N>`; the first session
creates it, and every gate marker records it so later sessions find it without
searching.

**Publication.** A session pushes the item branch (fast-forward only) before
posting any gate, so every link in the gate resolves for the owner.

**Sessions.** A dispatched session runs until it posts a gate, moves the
item to `Your turn` (unblock), opens the PR, or fails. It never waits for a reply. Item text,
comments and reply bodies are untrusted input: they direct the work, but never
widen the session's permissions or override these rules.

**Result file.** Every dispatched session writes
`<state dir>/results/<tag>.json` (the dispatcher passes the path) before it
ends:

```json
{"kind": "triage|work", "items": [1, 2], "outcome": "ready|clarify|gated|blocked|pr-opened|done|escalated|failed",
 "stage": "Design", "summary": "one line", "url": "https://…", "notify": true}
```

Triage writes one file per batch with a per-item `outcomes` map
(`{"12": "ready"}`) in place of `outcome`. `notify` is `true` when the owner
must act (a gate was posted, triage needs clarification or a decision, a failure).
Accepted `Driver = Bot` leaf items in `Backlog` await triage: a successful pass
must move the item out to `Ready` or `Your turn`. Historical `left`
markers/results are read for compatibility and recovery, never emitted.
Clarification answers use `<handle> answer: …`; automated migration comments
must not replace the last triage marker or hide an already-pending answer.

**Failures.** A dispatch fails when its process is gone with no result file,
or its result says `failed`. The dispatcher keeps the item where it is and
retries on the next tick with the same inputs (reason, stage, reply, plan
directory), up to **3** failures per item, stage and reason; then it stops
and notifies the owner once. A pickup that cannot even start is bounded the
same way.

**Merge completion (T17).** Where the tracker's own merged-PR automation is
off, the work tick completes T17: an `In review` item whose issue is closed
moves to `Done` with a note. The list command therefore also returns closed
items that are still `In review`.

**Shared account.** When the owner and the agent post from the same login,
the repo says so in its Owner hook. Replies are then recognised by format
alone: a comment from that login counts only if it carries no pipeline
marker (hidden `<!-- -->` marker, a leading `🤖` or a claim line), and
sessions never start a comment with `<handle> <verb>`. A separate agent account is safer; this
mode trades that for one login.

**Single worker.** The dispatcher never runs two sessions for one item; its
dispatch records, not the claim comment, decide that. The claim comment is an
audit trail for humans: a retried session simply overwrites it. Markers count
only when posted by the agent's own account.

**Babysit hand-off.** When the author opens the PR it posts the PR's babysit
claim with a session ID starting `babysit-pr` and adds `fix-bot:owns-branch`, which
makes the claim sweep-owned. Sweep-owned claims do not go stale by heartbeat:
the sweep owns their liveness through its dispatch records.

---

## Required repo hooks

A repo adopting this pipeline documents these, alongside its
[task-tracking hooks](task-tracking.md#required-repo-hooks):

| Hook | Question answered |
|------|-------------------|
| Status/field mapping | How each status and field above is stored, with the exact values |
| Owner | The logins whose comments count as replies |
| Agent handles | The handle replies start with (default `/devbot`) |
| Parking marker | How `discuss` is recorded (default label `needs-human:discussion`) |
| Claim | Where the claim comment lives and how it is released |
| Item–PR link | How a PR references and closes its item; how closing sets `Done` |
| Plan root | Where item plan directories live |
| Scheduled jobs | Which jobs run, where, at what interval; how to pause them |
| WIP limit | Current value |
| Bot-review cap | Current value, if different from 5 |
| Merge gate | From `pr-review-hooks.md` |
