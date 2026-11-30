# Execution Approaches

Which execution approach an agent runs depends on the harness ([ADR 0006](../adr/0006-retire-parallel-execution.md), [ADR 0007](../adr/0007-frontier-pipeline-on-pi.md)):

| Approach | Harness | Status | Notes |
|---|---|---|---|
| [Frontier pipeline](../frontier-pipeline.md) | Pi | **Current** | Prototype → `scope` (diagram-backed plan + pattern catalog) → `run-plan` / `run-epic` unattended build with `model-check.mjs` and fresh review. |
| [Sequential](../process.md) | Hermes | **Current (Hermes)** | Discovery → Design → Plan → Worklog → Task-by-task build → Fresh review, with opportunistic parallel dispatch at the orchestrator's discretion. (OpenCode retired by [ADR 0011](../adr/0011-retire-opencode.md).) |
| Parallel (DAG / fences) | — | **Retired** | Retired by [ADR 0006](../adr/0006-retire-parallel-execution.md). Historical artifacts archived under `docs/investigations/2026-09-23-retired-parallel-execution/`. |
| Team / Crew | — | **Retired** | Superseded by ADR 0004 and retired by ADR 0006. Do not use in new process work. |
