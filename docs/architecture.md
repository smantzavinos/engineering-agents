# Repository Architecture

## Repository Purpose
This repository packages a reusable autonomous software-delivery process. It combines process documentation, agent definitions, skills, Nix modules, templates, and verification helpers so another repository can install the tooling and follow the workflow consistently.

## Primary Surfaces
- `docs/` — canonical process and reference documentation.
- `agents/` — agent definitions and preset configuration.
- `skills/` — canonical, harness-neutral workflow skills (the single source edited by hand).
- `harnesses/` — per-harness render profiles (`pi.json`, `opencode.json`, `hermes.json`) consumed by the skill renderer.
- `scripts/` — board automation and helper scripts: `gh-project.py` (GitHub Project v2 adapter), `board-sync.py` (deterministic board sync, intake, and digest), `pipeline-dispatch.py` (board triage/work dispatcher), `pr-sweep-dispatch.py` (PR review/fix sweep), `session_launcher.py` (Hermes and T3 launchers), `unheard.py` (unhandled-comment replies), `commands.py` (owner command parser), `comment_style.py` / `post-comment.py` (bot comment linter/poster), plus `pi-dev.sh` and `check-updates.sh`.
- `tools/` — repo tooling: `render-skills.mjs` (canonical skills × harness profiles → `dist/`), `model-check.mjs` (architecture model-to-code and approved-vs-shipped checks), `critical-path.py` (plan DAG critical path and throughput thresholds), `measure-gate-cost.sh` (verification profile cost measurement), `pi-work-trace.mjs` and `scenario-trace.mjs` (recorded Pi sessions or a hand-written scenario → Work Trace JSON), `work-trace-render.mjs` (Work Trace → SVG).
- `dist/` — generated per-harness skill trees (`dist/skills/<harness>/`), committed and drift-tested, never hand-edited. See `docs/skill-rendering.md`.
- `nix/` and `flake.nix` — installation and packaging for Pi/OpenCode integration.
- `templates/` — starter files for downstream repositories.
- `tests/` — shell specs and contract checks for repo integrity and packaging behavior.
- `plans/` — plan artifacts used to change this repository with the same process it teaches.

## Core Flows
1. **Consume the repo**: import the flake module, enable the Pi/OpenCode modules, apply with Home Manager, then use the installed agents and skills.
2. **Read the process**: start in `README.md`, then move into `docs/` for workflow, orchestration, setup, and references.
3. **Change the repo safely**: on Pi, follow the frontier pipeline in
   `docs/frontier-pipeline.md` (diagram-backed plan, pattern catalog, `model-check.mjs`,
   fresh review; see ADR 0007). On OpenCode and Hermes, follow the sequential pipeline in
   `docs/process.md` (opportunistic parallel dispatch at the orchestrator's discretion; see
   ADR 0006). For Pi-module changes, run
   `scripts/pi-dev.sh --verify` against the current checkout before the active-install final gate
   through `tests/run-tests.sh`.

## Boundaries and Constraints
- The existing top-level command surface is stable: `./tests/run-tests.sh fast|all|full` remains the verification entry point.
- Repo-local docs are the canonical source for how this repository works; agent prompts and plan artifacts should route to them instead of duplicating policy.
- Nix modules, agent definitions, skills, and tests should evolve together so packaging and documentation stay aligned.
