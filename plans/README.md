# Plans Directory Guide

This directory stores repo-specific planning artifacts. Use it together with the process docs, but treat this file as the local contract for how plans should be written and verified in this repository.

## Canonical Verification Sources
- `docs/testing-strategy.md` — canonical mapping from standard test levels to this repo's exact commands and gate roles.
- `tests/README.md` — suite inventory, file layout, and spec entry points.
- `tests/specs/` — targeted fast-feedback commands used during TDD loops when a task touches a specific contract surface.
- `docs/development-environment.md` — setup/apply prerequisites for commands that depend on local tooling.

Use the commands documented there instead of inventing new top-level verification commands. This supports `FR-002` and the gate policy in `OPR-001`.

## Repo-Specific Plan Constraints
- Keep plan directories under `plans/YYYY_MM_DD_<slug>/` as described in `docs/plan-directory-structure.md`.
- Use the repo's documented command surface: `bash tests/specs/<spec>.sh` for fast feedback and `./tests/run-tests.sh fast|all|full` for broader gates.
- Do not invent a second canonical source for verification, backlog, or requirements policy; route to `docs/testing-strategy.md`, `docs/backlog.md`, and `docs/requirements.md`.
- When a plan introduces or changes repo-operating docs, update the touched readiness spec, the canonical doc, and the root `AGENTS.md` route together.
- Finish in task: do work that belongs to the current task now, and list minor findings left undone under "Considered and not done". Propose genuine out-of-scope defects under "Proposed new issues (need your OK)" after a duplicate search; capture only owner-approved follow-ups in `docs/backlog.md` with `TASK-XXXX` IDs. Add no new TODOs for future work.
- Cite requirement IDs from `docs/requirements.md` when tasks implement or verify durable repo behavior, and keep test citations in the documented `Requirement: <ID>` format.
- Keep execution logs operational: sequential `worklog.md` uses one current `NEXT STEP`.

## Artifact Expectations for This Repo

### Frontier Pipeline (Pi + T3 Code & Hermes — ADR 0007, ADR 0012)
- `PROTOTYPE.md` (optional) records the throwaway prototype handoff and acceptance demo when starting from a prototype.
- `findings/` (optional) holds the evidence behind `plan.md`, one file per topic and named for what it holds: what was read or measured, with links to its sources. Not a design, and no approval line.
- `plan.md` stays short (~120 lines): goal, design decisions, changes outside the model, scenarios, contracts to test, T1 gates, deliverables, risks, handoff, and recorded approval lines (`Approved:` / `Re-approved:`).
- `model.docent.json` holds the diagram model built against the project's pattern catalog; validated with `docent validate --strict` and `tools/model-check.mjs`. The catalog's path file is `docs/patterns/path.json` and its profile `docs/patterns/profile.docent.json`; both are committed before approval, and `tools/model-check.mjs` reads them at the approval commit.
- `review.md` is the durable review ledger (review passes, author responses, implementer gate/model-check evidence, deliverables map, and recorded deviations).
- `state.json` stores minimal orchestrator memory (approvals, runs, passes, budgets, stops).
- `epic.md` (epics only) captures cross-plan contracts, claims, groups, gates, checkpoints, and autonomy.

### Historical Sequential Plans *(Retired — ADR 0012)*
Older plans in `plans/` predating ADR 0012 may contain `brief.md`, `approach.md`, `worklog.md`, `plan_review.md`, and `code_review.md`. Do not create those sequential artifacts in new plans (nor retired team-mode `team_plan.md` / `team-worklog.md`).

## Related Docs
- `docs/frontier-pipeline.md` — Frontier Pipeline overview and artifact lifecycle.
- `docs/plan-directory-structure.md` — generic artifact layout and naming rules.
- `docs/testing-strategy.md` — command-level verification policy for this repo.
- `docs/backlog.md` — follow-up capture mechanism used by plans and worklogs.
- `docs/requirements.md` — canonical requirement IDs and approval boundary.
- `docs/issues_learnings.md` — operational memory for recurring issues and confirmed learnings.
- `docs/adr/README.md` — accepted architecture decision record index and format.
