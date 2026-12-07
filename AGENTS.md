# Project Agent Guide

Use this file as the repo entry point. It routes to the canonical docs for this repository's local working rules.

## Rules
- Keep this file short and routing-oriented; put detailed policy in the linked docs.
- Prefer small, focused changes that preserve the existing command surface.
- Follow the Frontier Pipeline process contract (`docs/frontier-pipeline.md`; ADR 0007, ADR 0012) and the verification rules in `docs/testing-strategy.md`.

## Tech Stack
- Markdown docs define the process and contributor contract.
- Nix flake modules install and configure Pi (and Claude Code).
- Bash and Node-based test helpers verify repo structure and packaging contracts.

## Architecture
- `docs/architecture.md` — repository purpose, primary surfaces, core flows, and boundaries.

## Skill Rendering
- `docs/skill-rendering.md` — how canonical `skills/` are rendered per harness into `dist/` via `harnesses/*.json` and `tools/render-skills.mjs`.
- Canonical skills are harness-neutral; never hand-edit `dist/`. After changing a skill, run `node tools/render-skills.mjs --write` and commit `dist/`.

## Coding Rules
- `docs/coding-rules.md` — repo-wide editing, shell, documentation, and verification rules, including the per-task verification classes.

## Development Environment
- `docs/development-environment.md` — required tooling, setup/apply flow, and verification entry points.

## Test Infrastructure
- `docs/testing-strategy.md` — canonical testing levels, task/final gates, scope, timing, and prerequisites.
- `tests/README.md` — suite inventory, individual spec entry points, and file-layout details.

## Task Tracking
- `docs/backlog.md` — canonical backlog and task-tracking contract for durable non-critical follow-up work.
- Finish in task: agents add no backlog item without the owner's explicit approval. Work that belongs to the task is done there; minor findings left undone go under "Considered and not done"; genuine out-of-scope defects are proposed under "Proposed new issues (need your OK)".
- Owner-approved follow-up work belongs in the backlog with a stable `TASK-XXXX` ID and a source backlink.
- Critical discoveries that affect correctness, safety, scope, or verification must be raised immediately instead of being deferred into backlog-only tracking.

## Requirements
- `docs/requirements.md` — canonical requirements system for the repo's current accepted requirements.
- Stable IDs use `ACT-001`, `UC-001`, `WF-001`, `FR-001`, `NFR-001`, and `OPR-001`.
- Tests cite requirements they verify using `Requirement: FR-001`.
- Draft requirement changes stay in plan artifacts until approved.
- Canonical requirement edits require human approval unless explicitly delegated.

## Planning Artifacts
- `plans/README.md` — repo-specific planning guidance, canonical verification sources, and plan/worklog constraints for this repo.
- `docs/frontier-pipeline.md` — Frontier Pipeline for Pi in T3 Code or a terminal (model-backed plans, pattern catalog, `scope`/`work-item`/`run-plan`/`run-epic`; ADR 0007, ADR 0012). Hermes consumes the skills but no longer launches roles.
- `docs/process.md` — historical sequential pipeline reference (retired by ADR 0012).
- Use plan/worklog artifacts to reference the canonical testing, backlog, and requirements docs instead of restating their policies inconsistently.

## Pattern Catalog
- `docs/patterns/README.md` — the catalog: chooser tables, one entry per pattern (each a draft until approved), and what each area does not cover yet. Read before adding a shape a plan will reuse.
- Path file `docs/patterns/path.json`, profile `docs/patterns/profile.docent.json`: `tools/model-check.mjs` reads both; `scope` stops until they are committed.

## Board Automation
- `docs/references/delivery-pipeline.md` — the board pipeline: statuses, gates, commands and scheduled jobs.
- `docs/t3/README.md` — run the board ticks with systemd timers and one T3 server per board; `docs/hermes/README.md` — the Hermes runtime.

## Operational Memory
- `docs/issues_learnings.md` — lightweight log for recurring issues and confirmed learnings that should stay visible across plans.
- `docs/adr/README.md` — ADR index and format guidance for durable repo-level decisions.

## Per-Directory Rules
- `agents/AGENTS.md` — read before editing agent files, frontmatter, role boundaries, or model override guidance.
- `skills/AGENTS.md` — read before creating or changing skill structure, naming, references, or templates.
- `tests/AGENTS.md` — read before adding specs, fixtures, or changing verification wiring.
- `nix/AGENTS.md` — read before editing Nix modules, compile helpers, guardrails, or generated-package behavior.
- `templates/AGENTS.md` — read before editing starter content or placeholders.

## LLM Instruction Files
Read these only when editing the matching surface or reviewing generated changes against it.
- `.llm/process_docs_rules.txt` — read before editing process documentation, routing docs, or cross-link-heavy Markdown.
- `.llm/nix_rules.txt` — read before editing Nix modules, guardrails, or generated-package helpers.
