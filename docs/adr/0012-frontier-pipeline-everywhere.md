# ADR 0012: Frontier Pipeline everywhere (Pi and Hermes); retire the sequential pipeline

Status: Accepted

Date: 2026-12-01

> Narrowed 2026-12-03: Hermes still consumes the Frontier Pipeline skills and runs the board automation, but no longer launches roles through its own `pi -p` subprocesses. `harnesses/hermes.json` carries no `delegationStyle` or `roles`, and the Hermes-only `software-development` router skill is removed.

Requirement refs: FR-001, FR-002, OPR-001

## Context

ADR 0007 adopted the Frontier Pipeline (`prototype` → `scope` → `plan` +
`model.c4ish.json` → `run-plan` / `run-epic`) on Pi while temporarily keeping
the older sequential pipeline (`discovery`, `design`, `create-plan`, `create-worklog`,
`execute-task`, `execution-orchestrator`, `review-code`, `work-item`, etc.) for
Hermes and unattended board work sessions. ADR 0011 retired OpenCode.

Keeping two complete pipelines in the repository created permanent drift across
documentation, skills, agent roles, and board automation:
- `scope` assumed a prototype was the only entry path, even when a well-documented
  issue or conversation was ready for planning directly.
- `PIPELINE_LAUNCHER=t3` (ADR 0010) could not schedule `pipeline-dispatch.py work`
  because `work-item` only drove the retired sequential skills.
- Hermes and Pi still ran different workflows, different role rosters, and
  different skill trees.

## Decision

1. **Multi-input `scope`.** `scope` accepts parallel inputs: a prototype
   (`PROTOTYPE.md` + branch) **or** a documented scope (backlog item / issue,
   spec, design note, or conversation). Both enter the exact same `plan-author`
   + `model.c4ish.json` → fresh `reviewer` → approval → `run-plan` / `run-epic`
   pipeline.
2. **Unified Frontier `work-item` on Pi and Hermes.** `work-item` renders for
   both Pi and Hermes and drives the Frontier Pipeline unattended:
   - `standard-implementation`: requires a committed pattern catalog (blocks
     cleanly with `missing-pattern-catalog` otherwise); runs `plan-author` +
     fresh `reviewer` from either an attached prototype or the issue scope;
     commits and pushes `plan.md` + `model.c4ish.json`; posts one **Plan gate**
     (`<!-- gate stage=Plan ... -->`) on the issue (skipped on `Autonomy: auto`
     **unless** proposing or changing a pattern catalog entry or hitting a
     STOP-class decision); on `approve`, records `Approved:` and runs
     `run-plan` → `pull-request`. Single-plan only (escalates if epic-sized).
   - `docs-process`: short `plan.md` without requiring a `c4ish` model → Plan
     gate → implement & verify → PR.
   - `fast-path`: direct implementation + tests + PR (promotes to
     `standard-implementation` if a design choice surfaces).
   - `analysis-spike`: research into `findings/` → Findings gate → follow-ups
     → Done.
   - `PIPELINE_LAUNCHER=t3` now supports the work tick (`pipeline-dispatch.py work`).
3. **Switch Hermes to Frontier and retire the sequential pipeline.** All
   Frontier Pipeline skills (`prototype`, `scope`, `run-plan`, `run-epic`,
   `map-patterns`, `plan`, `implement`, `review`, `architecture-model`,
   `delegate`, `test-quality`, `work-item`) render for both Pi and Hermes.
   `delegate` (`launching-a-role.md`) covers T3, terminal Pi, and Hermes
   (`pi -p`). `software-development` becomes the Hermes Frontier entry router.
4. **Remove the 14 retired sequential skills** (`discovery`, `design`,
   `discover-and-design`, `discover-and-design-simple`, `research`,
   `review-approach`, `review-epic`, `create-plan`, `review-plan`,
   `create-worklog`, `execute-task`, `execution-orchestrator`, `review-code`,
   `prototype-first`) from `skills/` and `dist/skills/`. Historical sequential
   docs (`docs/process.md`, `docs/orchestration.md`, `docs/plan-levels.md`,
   `docs/agent_architecture_and_workflow.md`, `docs/extension-spec.md`) are
   marked as historical references rather than an active alternate pipeline.

## Consequences

- One process (the Frontier Pipeline) and one role set (`plan-author`,
  `implementer`, `reviewer`, `helper`, `researcher`, `oracle`) govern both Pi
  (T3 and terminal) and Hermes.
- Both interactive prototyping and documented-scope / board-item workflows feed
  into the exact same model-backed planning and build machinery.
- T3 board automation (`docs/t3/README.md`) now supports the full board loop:
  `board-sync`, `unheard`, `triage`, `work`, and `pr-sweep`.
- Hermes deployments updating to this revision run `skill-sync` to replace the
  retired sequential skills with the rendered Frontier skills in
  `dist/skills/hermes/`.
