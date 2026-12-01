# T3 Code + Pi Consolidation & OpenCode Retirement Plan

| | |
|---|---|
| **Created** | 2026-11-30 |
| **Status** | Phases 1–3 complete & verified (paused before merge to `main`) |
| **Branch** | `feat/t3-pi-consolidation` (starting from `055c453f`) |
| **Goal** | Make `engineering-agents` crisp, coherent, and centered on **T3 Code + Pi (Frontier Pipeline)**, fully retire OpenCode, align delegation docs around T3 Code, clean up legacy Pi agents, and track the remaining full-switch items. |

---

## Scope & Execution Order

### Phase 1 — Content Consistency, README Front-Door, and OpenCode Retirement
1. **ADR 0011 — Retire OpenCode (`docs/adr/0011-retire-opencode.md` + `docs/adr/README.md`):**
   - Record the full retirement of the OpenCode harness, Nix modules (`homeManagerModules.opencode`, `nixosModules.opencode-for-user`), `harnesses/opencode.json`, `dist/skills/opencode/`, and `skills/configure-opencode/`.
   - Note that **Hermes** remains active for the sequential pipeline (`docs/process.md`, `dist/skills/hermes/`) until Pi gains a `work-item` bridge (ADR 0007 / ADR 0010).
   - **Downstream coordination note:** check consumer flakes (e.g. dotfiles Home Manager `engineering-agents.opencode.enable` and NixOS `nixosModules.opencode-for-user` imports) before removing the flake outputs, or remove those imports in dotfiles in lockstep.
2. **Retire OpenCode artifacts:**
   - Remove `nix/modules/opencode/`, `harnesses/opencode.json`, `dist/skills/opencode/`, `skills/configure-opencode/`.
   - Update `flake.nix` (`homeManagerModules.default`, `opencode`, `nixosModules.opencode-for-user`, `lib`/`packages`/`checks`), `tools/render-skills.mjs` (if harness list is hardcoded), `skills/*/SKILL.md` (`harnesses:` frontmatter: `[opencode, hermes]` → `[hermes]`), `docs/skill-rendering.md`, `skills/AGENTS.md`, `nix/AGENTS.md`, `AGENTS.md`, `docs/architecture.md`, `docs/development-environment.md`, `templates/default/flake.nix`.
   - Re-render `dist/skills/` via `node tools/render-skills.mjs --write`.
   - Update affected specs: `tests/specs/flake-eval-spec.sh`, `tests/specs/skill-render-spec.sh`, `tests/specs/skill-content-spec.sh`, `tests/specs/repo-structure-spec.sh`, `tests/specs/repo-readiness-docs-spec.sh`, `tests/README.md`.
3. **Rewrite `README.md` as a clean T3 Code + Pi front door:**
   - Lead with **T3 Code + Pi (Frontier Pipeline)** as the primary recommended workflow (`prototype` → `scope` → `run-plan` / `run-epic`, `map-patterns`, `assess-repo`).
   - Clearly separate **Shared / T3 Pi Nix options** (`modelSet`, `zai.enable`, `extraModels`, `defaultProvider`/`defaultModel`, `enabledModels`) from **Terminal-only Pi options** (`footer`, `powerline.*`, `theme`, `preset.jsonc`).
   - Group `docs/` cleanly into: **Primary (Pi + T3 Frontier Pipeline)**, **Board Automation (T3 & Hermes)**, **Repo Operating Contracts**, and **Sequential Pipeline (Hermes)**.
   - Replace stale sequential `Core Principles` holdovers (`task(T<N>)` worklog commits, verification classes) with frontier-pipeline principles (model-backed plans, pattern catalog, `model-check.mjs`, fresh review).
   - Remove the stale OpenCode section and the stale note about this repo's `.pi/settings.json` assuming `copilot`.
4. **Immediate consistency polish:**
   - `agents/code-reviewer.md`: remove stale `tasks.json` reference (or retire in Phase 2).
   - `docs/orchestration.md`: remove retired `Parallel execution roles`, `Rigor tradeoffs`, and `Runtime constraints` sub-tables (preserving sequential role/model mapping tables checked by `skill-content-spec.sh`).
   - `plans/README.md` & `docs/plan-directory-structure.md`: document the Pi frontier plan directory (`PROTOTYPE.md`, `plan.md`, `model.json`, `review.md`) alongside the Hermes sequential layout.
   - `docs/references/agent-roles.md`: clearly distinguish the 6 Pi frontier roles (`plan-author`, `implementer`, `reviewer`, `helper`, `researcher`, `oracle`) from the Hermes sequential roles.
   - `docs/extension-spec.md` & `docs/repo-setup.md`: mark `extension-spec.md` clearly as Hermes/sequential-only; update `repo-setup.md` to cover pattern catalog (`map-patterns`) and `pr-review-hooks.md`.
   - `pr-review-hooks.md`: align `agent handle` (`/devbot` vs `@smantzavinos`).
   - `templates/default/flake.nix`: drop OpenCode wiring; keep clean Pi + T3 starter.

### Phase 2 — T3 Code Delegation Alignment & Legacy Pi Agent Cleanup
1. **Center Pi delegation docs on T3 Code (`delegate_task` + `skills/delegate/role.mjs`):**
   - Audit `skills/delegate/SKILL.md`, `skills/delegate/references/launching-a-role.md`, `skills/configure-pi/SKILL.md`, `skills/assess-repo/references/agent-configuration.md`, `agents/README.md`, and `agents/AGENTS.md`.
   - Make T3 Code `delegate_task` + `role.mjs` the primary documented path for role/model/thinking resolution, with terminal `pi-subagents` as the secondary/fallback path.
   - Clarify (or improve in `role.mjs` with fallback) why `.pi/settings.json` uses `subagents.agentOverrides` for per-repo role model overrides in T3 Code, so consumers aren't confused.
   - Audit terminal-only vs T3-active Pi packages/extensions in `nix/modules/pi/config.nix`, `docs/development-environment.md`, and `nix/AGENTS.md` (explicitly documenting what `t3-profile.args` loads vs excludes).
2. **Retire legacy sequential Pi agents (ADR 0007 "Not done"):**
   - Remove `agents/planner.md`, `agents/plan-reviewer.md`, `agents/code-reviewer.md` (and evaluate `worker`, `worker-high`, `worker-low`, `ui-worker`, `vision` — keep `worker`/`vision` only if desired for ad-hoc terminal/T3 use; confirm zero remaining `agentOverrides` references first).
   - Update `nix/modules/pi/model-sets.nix`, `nix/modules/pi/default.nix`, `tests/specs/preset-spec.sh`, `tests/specs/flake-eval-spec.sh`, `agents/README.md`, `README.md`.
   - Clean up unused Pi delegation macros/roles in `harnesses/pi.json` if confirmed unused.
   - Clean up or update this repo's `.pi/settings.json` (currently outdated pre-ADR-0007/0009 `github-copilot/*` overrides for legacy roles).

### Phase 3 — Frontier Pipeline Everywhere (Multi-Input `scope`, Unified `work-item`, Full Hermes Switchover)
- **Step 3A:** Generalize `scope` and `plan` (and `review` epic mode) to accept parallel inputs: **prototype** (`PROTOTYPE.md` + branch) OR **documented scope** (issue / spec / design note / conversation); remove Pi-only harness restriction from Frontier skills; add Hermes (`pi -p`) launcher section to `skills/delegate/references/launching-a-role.md`.
- **Step 3B:** Rewrite `work-item` for both Pi and Hermes to run the Frontier Pipeline unattended (`standard-implementation` Plan gate + `Autonomy: auto` rule with catalog-change stop + `missing-pattern-catalog` block + single-plan escalation; `docs-process` / `fast-path` / `analysis-spike` without requiring a model), enable `pipeline-dispatch.py work` on T3 (`docs/t3/README.md`), and update `scripts/pipeline-prompts/work.md` and `docs/references/delivery-pipeline.md`.
- **Step 3C:** Write ADR 0012 (`docs/adr/0012-frontier-pipeline-everywhere.md`), retire and delete the 14 sequential skills across both Pi and Hermes, update `software-development` as the Hermes Frontier router, align `harnesses/{pi,hermes}.json` and `skill-resources.json`, and regenerate `dist/skills/`.
- **Deferred (separate follow-up):**
  - Onboard `engineering-agents` itself to the frontier pipeline (`map-patterns`, held off per owner request).
  - Existing `docs/backlog.md` Inbox items: `TASK-0003`, `TASK-0006`, `TASK-0009`, `TASK-0010`.

---

## Verification Gates (per `docs/testing-strategy.md`)
- `node tools/render-skills.mjs --check`
- `./tests/run-tests.sh fast`
- `./scripts/pi-dev.sh --verify`
- `./tests/run-tests.sh all`
- Relative Markdown link check across active docs + public-hygiene scan (`git diff origin/main`)

---

## Progress Tracker
- [x] **Phase 1.0:** Audited downstream consumer wiring (flagged for lockstep update before merging to `main` / bumping flake lock)
- [x] **Phase 1.1:** Write ADR 0011 and retire OpenCode artifacts + update specs
- [x] **Phase 1.2:** Rewrite `README.md` as T3 Code + Pi front door
- [x] **Phase 1.3:** Apply consistency polish (`docs/orchestration.md`, `plans/README.md`, `docs/plan-directory-structure.md`, `docs/references/agent-roles.md`, `docs/extension-spec.md`, `docs/repo-setup.md`, `pr-review-hooks.md`, `templates/default/flake.nix`)
- [x] **Phase 1 Gate:** Pass `render-skills --check`, `run-tests.sh fast`, `flake-eval-spec.sh`, `pi-dev.sh --verify`
- [x] **Phase 2.1:** Align delegation docs & `role.mjs` config guidance around T3 Code + audit terminal-only vs T3 Pi config
- [x] **Phase 2.2:** Remove legacy Pi agents (`planner`, `plan-reviewer`, `code-reviewer`, `worker-high`, `worker-low`, `ui-worker`); note `.pi/settings.json` is gitignored/local-only
- [x] **Phase 2 Gate:** Pass `render-skills --check`, `run-tests.sh fast`, `pi-dev.sh --verify`, `run-tests.sh all`
- [x] **Phase 3A–3D:** Multi-input `scope`/`plan`, unified Frontier `work-item` + T3 work tick, ADR 0012 + full Hermes switchover & retirement of 14 sequential skills, docs updated
- [x] **Phase 3 Gate:** Update specs and pass `render-skills --check`, `run-tests.sh all`, `pi-dev.sh --verify`, link check, hygiene scan
