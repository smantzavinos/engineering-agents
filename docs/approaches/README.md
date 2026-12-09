# Execution Approaches

All active harnesses run the Frontier Pipeline ([ADR 0007](../adr/0007-frontier-pipeline-on-pi.md), [ADR 0012](../adr/0012-frontier-pipeline-everywhere.md)):

| Approach | Harness | Status | Notes |
|---|---|---|---|
| [Frontier pipeline](../frontier-pipeline.md) | Pi (T3 & terminal), Hermes | **Current** | Prototype or documented scope / `work-item` → `scope` (diagram-backed plan + pattern catalog) → `run-plan` / `run-epic` unattended build with `model-check.mjs` and fresh review. |
| [Plan-to-PR conformance & requirement traceability vision](plan_to_pr_conformance_vision.md) | Pi (T3 & terminal) | **Vision / Proposed evolution** | Evolves the Frontier Pipeline toward full `UN → UC → FR → DR → Test` trace trees, readable E2E test scripts in approved plans, and deterministic PR Plan Conformance Reports. |
| [Sequential](../process.md) | — | **Retired** | Retired across all harnesses by [ADR 0012](../adr/0012-frontier-pipeline-everywhere.md) (OpenCode retired by [ADR 0011](../adr/0011-retire-opencode.md)). Docs remain for historical reference only. |
| Parallel (DAG / fences) | — | **Retired** | Retired by [ADR 0006](../adr/0006-retire-parallel-execution.md). Historical artifacts archived under `docs/investigations/2026-09-23-retired-parallel-execution/`. |
| Team / Crew | — | **Retired** | Superseded by ADR 0004 and retired by ADR 0006. Do not use in new process work. |
