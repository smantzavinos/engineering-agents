# ADR 0011: Retire OpenCode

Status: Accepted
Date: 2026-11-30
Requirement refs: FR-007, FR-008, NFR-003

## Context

ADR 0007 moved Pi to the frontier pipeline (`scope`, `run-plan`, `run-epic`, diagram-backed plans, and pattern catalogs) and ADR 0009 moved Pi delegation onto T3 Code (`delegate_task` + `skills/delegate/role.mjs`). OpenCode remained pinned to the older sequential pipeline (`docs/process.md`), keeping a separate Nix module tree (`nix/modules/opencode/`), harness profile (`harnesses/opencode.json`), rendered skill tree (`dist/skills/opencode/`), and configuration skill (`skills/configure-opencode/`).

Maintaining OpenCode as a co-equal harness alongside Pi + T3 Code split the repository's documentation, tests, and flake outputs across two divergent processes and created friction for consumers trying to adopt the primary Pi + T3 workflow.

## Decision

Retire OpenCode completely from this repository:

1. **Remove OpenCode artifacts:** delete `nix/modules/opencode/`, `harnesses/opencode.json`, `dist/skills/opencode/`, and `skills/configure-opencode/`.
2. **Remove OpenCode flake outputs and checks:** drop `homeManagerModules.opencode`, `nixosModules.opencode-for-user`, `lib.<system>.makeOpenCodeConfig`, `packages.<system>.opencode-config-default`, and the OpenCode flake checks from `flake.nix`. `homeManagerModules.default` now imports `pi` and `claude-code`.
3. **Narrow sequential skills to Hermes:** update the sequential pipeline skills' `harnesses:` frontmatter from `[opencode, hermes]` to `[hermes]`, remove `opencode-task` from `tools/render-skills.mjs`, and re-render `dist/skills/`.
4. **Keep Hermes sequential skills active for now:** Hermes still runs the sequential pipeline (`docs/process.md`, `dist/skills/hermes/`) for unattended `work-item` runs until Pi gains a `work-item` bridge to `scope`/`run-plan` (ADR 0007, ADR 0010).
5. **Update consumer documentation:** make Pi + T3 Code (Frontier Pipeline) the clear primary path in `README.md` and canonical docs.

## Consequences

- **Simpler surface:** the repository now supports two rendered skill harnesses (`pi` for the frontier pipeline, `hermes` for the sequential runtime) and removes OpenCode-only Nix modules, plugins, and test checks.
- **Downstream consumer coordination:** any flake consumer that still imports `homeManagerModules.opencode`, `nixosModules.opencode-for-user`, or `makeOpenCodeConfig` must remove those imports before updating to a commit containing this ADR.
- **History preserved:** prior OpenCode modules and skill outputs remain recoverable in git history if ever needed.
