# ADR 0013: Add Antigravity as a rendered harness (T3 Code)

Status: Accepted

Date: 2026-12-03

> Narrowed 2026-12-03: `create-skills` has been removed from the repository, so the Antigravity profile's `hiddenSkills` is now empty; the model-visible set still equals Pi's.

Requirement refs: FR-001, FR-002

## Context

ADR 0012 runs the Frontier Pipeline on Pi and Hermes from one canonical
`skills/` tree rendered through `harnesses/pi.json` and `harnesses/hermes.json`.
T3 Code can also run Google's Antigravity as a provider (the `agy` CLI over
ACP). Antigravity sessions in T3 saw none of these skills: T3 does not own
skills for that provider, and Antigravity discovers skills itself from
`~/.gemini/config/skills/`. An Antigravity orchestrator could not run `scope`,
`run-plan`, `work-item`, or the PR process that Pi and Hermes run in the same
T3 server.

Verified on Antigravity CLI 1.5.20 inside T3 Code:

- Global skills are read from `~/.gemini/config/skills/<name>/SKILL.md`, and
  directory symlinks into the Nix store are followed, including from a
  T3-launched Antigravity thread.
- `disable-model-invocation: true` hides a skill from the model's list while
  keeping it in `/skills`, which is Pi's manual-only behaviour.
- Antigravity threads in T3 have T3's tools (`delegate_task`, `task_status`,
  `task_cancel`, `t3_thread_send`), so the `delegate` skill's T3 launcher path
  works unchanged.
- Workspace skills are scanned only from `.agents/skills/`, and symlinks that
  resolve outside the workspace root are ignored, so a workspace install would
  have to copy real files into every downstream repository.
- Antigravity returns at most 800 lines or 46,080 bytes per file read. A body it
  inlines itself (preloaded skills) is truncated at 24,000 bytes, which does
  not affect on-demand activation.

The model-backed pipeline (`scope` → `plan` with a diagram model → `run-plan`)
could not author this change: this repository names no pattern-catalog path
file or `c4ish` profile, so `model-check` cannot run here. The owner approved
the design directly (thread 2026-12-03) and routed the catalog onboarding to
`TASK-0011`.

## Decision

1. Add `harnesses/antigravity.json` as a third rendered harness:
   `compatibility: antigravity`, `skillPathPrefix: ~/.gemini/config/skills/`,
   `hiddenSkills: [create-skills]`. It declares no `delegationStyle`, `roles`,
   or `notes`; the renderer fails loudly on a macro rendered for Antigravity,
   so introducing one is a deliberate decision.
2. Render `babysit-pr` for Antigravity as well (`harnesses: [pi, hermes,
   antigravity]`). With that, Antigravity exposes the same 17 model-visible
   skills as Pi; `configure-pi` and the Hermes-only skills stay out.
3. Add `homeManagerModules.antigravity` (`nix/modules/antigravity/default.nix`).
   `engineering-agents.antigravity.enable` links every directory in
   `dist/skills/antigravity/` into `~/.gemini/config/skills/` and installs the
   pinned `antigravity-cli` package from the `llm-agents.nix` input (`package`
   overrides it; `installPackage = false` skips it). The default module imports
   it, and `nix flake check` builds it (`antigravity-module`, `both-modules`).
4. Delegation is unchanged: an Antigravity orchestrator uses the `delegate`
   skill's T3 path, and `role.mjs` keeps resolving the role roster from the Pi
   agent directory, so the Pi module stays enabled on machines that run
   Antigravity orchestrators.
5. Project (workspace) skills for Antigravity are out of scope: downstream
   repositories install them as real files under `.agents/skills/`.

## Consequences

- `dist/skills/antigravity/` is committed and drift-tested. It differs from
  `dist/skills/pi/` only in the `compatibility:` line and the absence of
  `configure-pi`.
- `tests/specs/skill-render-spec.sh` covers every harness tree and asserts the
  Antigravity profile, the model-visible parity with Pi, and the per-read limits
  for every Antigravity `SKILL.md`. `tests/specs/flake-eval-spec.sh` builds the
  module and checks that each skill link resolves.
- A `SKILL.md` that grows past 800 lines or 46,080 bytes fails the fast suite,
  as do names over 64 characters and descriptions over 1,024. Reference files
  are read on demand and are not bounded by the test
  (`docs/references/task-tracking.md` already exceeds 800 lines). The
  24,000-byte preload cap is documented, not asserted: `assess-repo` (32 KB)
  exceeds it and still loads whole on demand.
- T3's `disabledSkills` setting does not apply to Antigravity, and an existing
  Antigravity thread must restart its agent session after a Nix switch. `/plan`
  is Antigravity's built-in plan-mode command, so the `plan` skill is invoked by
  name when it must be forced.
- The catalog onboarding that would let this repository run model-backed plans
  itself stays in `TASK-0011`.
