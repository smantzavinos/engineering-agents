---
name: software-development
description: "Use when starting or continuing ANY software development work on Hermes, when the human says 'follow the dev process' (or similar), or when unsure which Frontier Pipeline stage comes next. The top-level entry: routes to the right Frontier Pipeline skill and enforces owner policy."
compatibility: hermes
---

# Software Development — Frontier Pipeline entry and routing

This is the top-level entry skill for Hermes agents running the engineering-agents
**Frontier Pipeline** ([ADR 0007](../../docs/adr/0007-frontier-pipeline-on-pi.md),
[ADR 0012](../../docs/adr/0012-frontier-pipeline-everywhere.md)). It owns
routing and owner-policy precedence; each stage skill owns its own contract.

```
[prototype OR documented scope / work-item]
  → scope (plan-author + model.c4ish.json + fresh reviewer + tour approval)
  → run-plan (or run-epic) → pull-request → babysit-pr
```

There are two parallel ways to enter `scope`:
- **Build-to-learn (`prototype`)**: a human-paired throwaway prototype whose
  pushed branch + `PROTOTYPE.md` define the accepted behavior.
- **Documented scope (`scope` or `work-item`)**: a backlog item, issue, spec,
  design note, or conversation when the desired behavior is already clear
  without a prototype.

From `plan` onward, both entry paths run the exact same pipeline.

| Job | Skill |
| --- | --- |
| Build or update a repo's pattern catalog | `map-patterns` |
| Audit or onboard a repository | `assess-repo` |
| Build-to-learn throwaway demo | `prototype` |
| Agree scope + model-backed plan with human | `scope` |
| Build one approved plan to a PR | `run-plan` |
| Build an approved multi-plan epic | `run-epic` |
| Unattended board work item (dispatched) | `work-item` |
| Role skills (called by orchestrators) | `plan`, `implement`, `review`, `delegate`, `architecture-model`, `test-quality` |
| Backlog & triage | `backlog`, `triage-backlog` |
| PR preparation, review & live fix loop | `pull-request`, `babysit-pr` |
| Sync upstream Hermes skills | `skill-sync` |

## Precedence and repo overlays

Order of authority: the human's instruction > the target repo's own docs
(`AGENTS.md` and what it links) > the agent's **repo overlay** skill > the
Frontier stage skills > this skill. A repo overlay is a local, repo-specific
skill (e.g. `<repo>-dev-overlay`) holding the repo's path map (plan directory,
test commands, backlog) and any deliberate deviations. Load it together with
this skill whenever one exists. Overlays are always `keep-local` in
`skill-sync`.

## Execution mode selection (Hermes)

The Frontier Pipeline and its roles (`plan-author`, `implementer`, `reviewer`,
`helper`, `researcher`, `oracle`) stay identical regardless of vehicle. Hermes
drives roles through `delegate` → `references/launching-a-role.md`:

| Situation | Mode |
| --- | --- |
| Default for `plan-author`, `implementer`, `reviewer`, and isolated work | **Pi subprocesses (`pi -p`)** (`references/execution-modes.md`) |
| Tiny read-only scouts or trivial single-sitting chores | **Hermes subagents** or single session |

Invariants:
- Reviews are always delegated to a **fresh `reviewer` session** (never the
  author's or implementer's session ID).
- Verification runs on the orchestrator's host or a dedicated `helper` — an
  implementer's report alone is not final evidence.
- **Commit signing is never a precondition.** If `git commit` fails only
  because signing fails, rerun with `git -c commit.gpgsign=false commit ...`
  and continue (re-sign only if the remote rejects unsigned commits).

## Locating yourself

- **Repo has no pattern catalog yet:** run `assess-repo`, then `map-patterns`
  with the human before `scope` will plan.
- **Unclear UX or behavior:** start with `prototype`, then hand `PROTOTYPE.md`
  to `scope`.
- **Clear documented scope / issue / spec:** start directly at `scope` (live)
  or `work-item` (unattended board dispatch).
- **Approved plan (`Approved:` line committed):** run `run-plan` (or `run-epic`
  for an approved `epic.md`).
- **Tiny obvious fix (`fast-path`):** implement with a regression test, run
  the repo's verification commands, and open a PR with `pull-request`.
- **PR review / babysit:** `pull-request` or `babysit-pr`.

## Decide, don't ask (NORMATIVE; owner policy)

The policy is in `references/owner-policy.md` ("Decide, don't ask"), shared
with the board and PR skills: ask only about items on its owner list
(contradictions sources cannot resolve, irreversible/external actions, spend,
security, FROZEN changes, safety, catalog changes, or new backlog items);
decide everything else from the sources and record it under **Decisions made**.

## Finish in task (NORMATIVE; owner policy)

The policy is in `references/owner-policy.md` ("Finish in task"): the backlog
shrinks, work that belongs to the item is done in the item, and no new backlog
item is created without the owner's explicit approval.
