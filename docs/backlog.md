# Backlog

## System

This file is the canonical backlog for this repo. Record durable follow-up work here instead of leaving it only in chat, ephemeral notes, or plan discussions.

Use this backlog for non-critical work that the owner accepted but that does not belong in the current task. Agents add no item without the owner's explicit approval ("Finish in task"): work that belongs to the current task is done there, minor findings not fixed are listed under "Considered and not done", and genuine out-of-scope defects are proposed under "Proposed new issues (need your OK)" after a duplicate search. Critical discoveries that affect correctness, safety, scope, or verification are not backlog-only items: raise them immediately so the current plan can be adjusted.

## Required Operations

| Operation | Required contract |
|-----------|-------------------|
| Create item | Add a new item from the template below in the appropriate lifecycle section. |
| Assign stable ID | Give each new item the next unused `TASK-XXXX` identifier and never reuse an old ID. |
| Reference format | Refer to backlog items as `TASK-XXXX` in plans, worklogs, reviews, commits, and chat. |
| Source backlink | Every item must include a `Source:` line that points back to the originating plan, worklog, review, or discussion artifact. |
| List Inbox | Review `## Inbox` for newly accepted work that is not yet prioritized. |
| List Up next | Review `## Up next` for the highest-priority items that are ready to pull soon. |
| Mark Ready | Move an item into `## Ready` when it is clarified enough to execute without more triage. |
| Mark Done | Move an item into `## Done` when the work is finished and the durable record should remain visible. |
| Mark Canceled | Move an item into `## Canceled` when it will not be pursued; keep the ID and reason. |
| Defer / Icebox | Move an item into `## Icebox` when it is intentionally deferred with no near-term execution slot. |
| Your turn | Move an item into `## Your turn` when a person has to act (answer, approve, unblock), and say which in the item's Notes. |
| Critical item policy | If the discovery could change the current task or plan correctness, safety, scope, or verification, stop and raise it immediately instead of quietly adding it to the backlog. |

## Item Template

Use this template for every new item:

```markdown
### TASK-XXXX — Short title
- Status: Inbox
- Summary: One or two sentences describing the work.
- Source: <path, review section, issue, or conversation reference>
- Notes: Optional constraints, links, or acceptance cues.
```

The `TASK-XXXX` placeholder describes the required stable ID format. Replace `XXXX` with the next unused four-digit number.

## Related Docs
- `plans/README.md` — when plans and worklogs should capture accepted follow-up work here.
- `docs/requirements.md` — cite requirement IDs there when backlog work implies durable requirement changes.
- `docs/issues_learnings.md` — use the learnings log for repeat observations that are not yet accepted backlog work.

## Up next

_No items yet._

## Ready

_No items yet._

## Inbox

### TASK-0003 — Fix resource-snapshot.mjs Pi module path resolution through the startup wrapper
- Status: Inbox
- Summary: `tests/scripts/resource-snapshot.mjs` (`buildPiModulePath()`) locates the real `pi-coding-agent` package by resolving `which pi` and walking two directories up to find `lib/node_modules/{@earendil-works,@mariozechner}/pi-coding-agent/dist/index.js`. On hosts where the repo's own `pi` startup wrapper is on `PATH` (see `pi-startup-wrapper-spec.sh` / `pi-launch-wrapper.sh`), `which pi` resolves to the wrapper's Nix store package (which only contains `bin/pi`, no `lib/node_modules`), not the real `pi-coding-agent` package — so the entrypoint lookup fails with "Unable to locate Pi module entrypoint" and `./tests/run-tests.sh all` / the Pi proof-set step cannot run.
- Source: Chat discussion during team-mode wave execution follow-up (2026-07-15); observed running `./tests/run-tests.sh all` after deploying `plans/2026_07_14_team_mode_wave_execution/`. Same root cause independently noted in TASK-0002's pi-subagents entry ("the repo's `test-fast` runtime snapshot step is environmentally broken here — bin-only pi package").
- Notes: Root cause confirmed locally: `which pi` → `~/.nix-profile/bin/pi` → realpath → `/nix/store/<hash>-pi/bin/pi`, a wrapper script that `export`s `PI_WRAPPER_REAL_PI_BIN=/nix/store/<hash>-pi-0.80.6/bin/pi` and execs `pi-launch-wrapper.sh`. The real package (with the expected `lib/node_modules/@earendil-works/pi-coding-agent/` layout) lives under that `PI_WRAPPER_REAL_PI_BIN` path, one level further down. Fix should make `buildPiModulePath()` detect and unwrap the startup wrapper (e.g. read `PI_WRAPPER_REAL_PI_BIN` out of the wrapper script, or exec `pi` with an env-dump escape hatch) before falling back to the current two-levels-up heuristic, so proof-set verification works both with and without the wrapper enabled. Not caused by and unrelated to the team-mode wave execution work; that feature's own verification (fast suite + flake eval, including explicit "skill installed" checks for the new skills) is fully green.

### TASK-0006 — Plumb required-vs-advisory checks into the sweep engine
- Status: Inbox
- Summary: The sweep engine demotes `needs-human:merge` on ANY completed failing check (engine-level red); the required-vs-advisory split lives in each repo's `merge-gate` manifest row and binds only the Reviewer's verdict (contracted in `docs/references/pr-review.md`, Merge). Once a real advisory check lands on a swept repo, add an engine input (e.g. `PR_SWEEP_REQUIRED_CHECKS`, repo→check-names map, default all = current behavior) consumed by `ci_round_due`.
- Source: Independent review of PR #24 (finding F1, 2026-09-30); contract note added in the same PR.
- Notes: Deliberately deferred — no swept repo currently runs an advisory check, so the env would be dead config. Revisit when the first advisory check appears. Checks only a person can satisfy are already excluded with `PR_HUMAN_CHECKS`; this item is about advisory code checks.

### TASK-0009 — Unit-test the pipeline-dispatch.py copy of the shared sweep helpers
- Status: Inbox
- Summary: `scripts/pipeline-dispatch.py` carries duplicated copies of the `reported.json` / `dispatches.jsonl` helpers from `scripts/pr-sweep-dispatch.py` (the repo's copy-one-file install model, documented in each script header). The Python unit suite imports only `pr-sweep-dispatch.py`; the pipeline copy is covered only where `tests/specs/pipeline-dispatch-spec.sh` happens to exercise it (now including the corrupt-ledger rebuild case from PR #38). Add direct unit coverage for the pipeline copy so future drift between the two files fails a test instead of surviving silently.
- Source: Independent review of PR #38 (finding F3, 2026-10-09); https://github.com/smantzavinos/engineering-agents/pull/38
- Notes: Either import the pipeline script the same way the unit suite imports `pr-sweep-dispatch.py`, or (better, if the duplication is ever consolidated) extract a shared module both scripts embed at install time. Renumbered from a duplicate `TASK-0007` (the Done item keeps that ID). Since the board-pipeline adoption the scripts already share `scripts/commands.py` and `scripts/comment_style.py` from their own directory, and `tests/scripts/test_pipeline_triage_markers.py` imports `pipeline-dispatch.py` directly, so a shared ledger module is now the natural fix.

### TASK-0010 — Automate GitHub ProjectV2 custom view creation in `scripts/gh-project.py`
- Status: Inbox
- Summary: Add a `views [--dry]` subcommand (or include view reconciliation in board setup) to `scripts/gh-project.py` using GitHub's REST API (`POST /orgs/{org}/projectsV2/{number}/views` and `/users/{user}/projectsV2/{number}/views`) to create the standard workflow views (`Board` by `Status`, `Your turn` filtered `status:"🧑 Your turn"` grouped by `Waiting for`, `Active pipeline`, and `Triage & Backlog`) and check for them in `gh-project.py check`.
- Source: Board onboarding follow-up (2026-11-30); verified live that the existing `project` token scope already supports `POST /orgs/{org}/projectsV2/{number}/views` (GraphQL reads existing views via `projectV2.views`, REST creates them).
- Notes: GraphQL has no `createProjectV2View` mutation, which is why `gh-project.py` currently stops at fields/options/labels and leaves newly aligned boards with only the default `View 1` table. Document the recommended default view set in `docs/references/task-tracking.md` and `docs/references/delivery-pipeline.md` alongside the script subcommand.

### TASK-0012 — Replace deprecated `pkgs.stdenv.isLinux` and `pkgs.system` in Nix modules
- Status: Inbox
- Summary: Replace deprecated `pkgs.stdenv.isLinux` and `pkgs.system` references in `nix/modules/t3-code/default.nix`, `nix/modules/pi/default.nix`, and related Nix helpers with `pkgs.stdenv.hostPlatform.isLinux` and `pkgs.stdenv.hostPlatform.system`.
- Source: NixOS 26.05 evaluation warning observed after landing `6469eb5b` (`plans/2026_11_30_t3_pi_consolidation/plan.md`, 2026-12-01).
- Notes: Silences the Nix 26.05 deprecation warning (`stdenv.isLinux is deprecated, use stdenv.hostPlatform.isLinux instead`) and removes the need for consumer flakes to carry a `pkgs.system` compatibility overlay. Verify with `bash tests/specs/flake-eval-spec.sh`.

### TASK-0013 — Export a shared T3 Code wrapper helper in `lib.<system>` for NixOS service consumers
- Status: Inbox
- Summary: Extract the T3 Code CLI/desktop wrapping logic (`LD_LIBRARY_PATH` native libs, default telemetry opt-out, launcher path, `extraWrapperArgs`) from `nix/modules/t3-code/default.nix` into a pure `lib.<system>.makeT3CodePackages` (or `wrapT3Code`) helper so NixOS service modules can reuse it without duplicating `symlinkJoin` / `makeWrapper` plumbing.
- Source: Downstream NixOS service alignment after landing `homeManagerModules.t3-code` in `6469eb5b` (`plans/2026_11_30_t3_pi_consolidation/plan.md`, 2026-12-01).
- Notes: Mirrors the `nix/modules/pi/config.nix` pure-helper pattern consumed by both Home Manager (`default.nix`) and NixOS (`nixos-user.nix`). Keep `homeManagerModules.t3-code` option surface unchanged and add flake-eval coverage.


## In progress

_No items yet._

## In review

### TASK-0014 — Normalize relative Markdown links in canonical and rendered skills
- Status: In review
- Summary: Rendered skill bundles are self-contained: the renderer rewrites relative `.md` links in materialized resources (a sibling also materialized into the skill stays a bundle link; anything else becomes plain text with its repo path), `babysit-pr` and `assess-repo/references/agent-configuration.md` name repo docs by path instead of linking out of the bundle, and `tests/specs/skill-render-spec.sh` fails on any relative `.md` link under `dist/skills/` that does not resolve inside its bundle. The four skills named in the original summary were all fixed this way (`software-development` was removed with the Hermes delegation cleanup).
- Source: Link check during `plans/2026_11_30_t3_pi_consolidation/plan.md` Phase 3 verification (2026-12-01).
- Notes: Distinguishes links that resolve inside an installed skill bundle (e.g., `references/pattern-catalog.md`) from repo-doc references, and adds the rendered-skill link assertion the item asked for. Rule documented in `docs/skill-rendering.md` ("Links in materialized resources").

## Your turn

_No items yet._

## Icebox

_No items yet._

## Done

### TASK-0011 — Onboard `engineering-agents` itself to the Frontier Pipeline pattern catalog
- Status: Done
- Summary: Run `map-patterns` against `engineering-agents` to establish its own pattern catalog, profile, and golden examples so future work on this repository can use the Frontier Pipeline (`scope` / `run-plan`) end to end. Includes the `assess-repo` prerequisites: a committed pattern-catalog path file and `c4ish` profile named by the root `AGENTS.md`.
- Source: `plans/2026_11_30_t3_pi_consolidation/plan.md` (Deferred follow-up, 2026-12-01); `docs/adr/0013-add-antigravity-harness.md` (owner routed that work around the blocked pipeline, 2026-12-03).
- Notes: Intentionally deferred during the T3 + Pi consolidation milestone (`6500f6f4`) while the pipeline itself was being restructured. Interactive human approval is required for every catalog entry per `skills/map-patterns/SKILL.md`. Observed 2026-12-03: `scope` and `run-plan` stop at their start checks in this repo because the root `AGENTS.md` names no pattern-catalog path file and no `c4ish` profile or catalog is committed (`docs/repo-setup.md`), so `model-check` cannot run and model-backed plans cannot be approved here; model-less plans are the working precedent (`plans/2026_11_30_t3_pi_consolidation/plan.md`, `plans/2026_11_24_backlog_on_t3_stage1/review.md`).
- PR (2026-12-03): https://github.com/smantzavinos/engineering-agents/pull/47 (draft, stacked on #46). Delivers the first pattern catalog (seven draft entries, profile, path file, diagrams), the findings, the `assess-repo` report with its fixes, and four test-side commits. Every entry stays a draft until the owner approves it.
- Resolution (2026-12-04): Landed on main in `d493198`, a merge of `t3/assess-skill-requirements-pattern` into main, after the stack merged out of order: #46 took the base branch to main before #47 landed the catalog on it. Path file, profile, catalog, findings and the `assess-repo` report are on main and `scope`'s start check passes. The seven entries stay drafts until the owner approves each one before the plan that uses it.
### TASK-0008 — Fix README skills-table count and stage coverage
- Status: Done
- Summary: `README.md` "Skills (`skills/`)" section omitted newer skills (`prototype-first`, `assess-repo`, `babysit-pr`, `configure-opencode`, `configure-pi`, `discover-and-design`, `discover-and-design-simple`, `skill-sync`, `software-development`, `triage-backlog`).
- Source: PR #39 review finding F3 (MINOR, pre-existing staleness made visible by the install-all change).
- Resolution: Updated `README.md` skills tables to cover all 36 canonical skills accurately grouped by harness (`[pi]`, `[opencode, hermes]`, `[hermes]`, `[pi, hermes]`, `[all]`).

### TASK-0002 — Fork-currency audit: retire out-of-date forks where upstream has the fix
- Status: Done
- Summary: Audit the historical personal Pi package forks against upstream.
- Source: Package-update review session; fork/upstream compares via GitHub API (2026-07-13).
- Resolution:
  - **pi-subagents:** retired fork in favor of upstream `nicobailon/pi-subagents` (2026-07-13).
  - **pi-gitnexus:** removed completely as unused (2026-09-23).
  - **pi-hooks:** removed completely from every Pi profile by ADR 0009 (`docs/adr/0009-delegation-through-t3.md`).

### TASK-0004 — Un-pin llmAgents input once upstream Copilot Enterprise compaction fix lands
- Status: Done
- Summary: `flake.nix` pins the `llmAgents` input to `github:numtide/llm-agents.nix/70ff0e7f69a5fe712d675ac29b484e91e98daff0` (pi **0.80.7**), rolling back from latest (pi 0.80.10) because pi >=0.80.8 broke `/compact` and auto-compaction for GitHub Copilot Enterprise accounts (`Error: Compaction failed: Turn prefix summarization failed: 421 Misdirected Request`). Root cause: the 0.80.8 "Unified model runtime and provider authentication" (`ModelRuntime`) refactor stopped threading the resolved Enterprise base URL into the compaction/summarization call path, so it falls back to the individual-account Copilot endpoint and gets rejected.
- Source: Chat discussion diagnosing multi-worktree compaction failures (2026-07-20); upstream bug https://github.com/earendil-works/pi/issues/6768.
- Notes: A community fix exists but is unmerged as of 2026-07-20: https://github.com/earendil-works/pi/compare/main...Marvae:fix/copilot-summarization-base-url. To un-pin: watch https://github.com/numtide/llm-agents.nix/commits/main/packages/pi/hashes.json for a bump to a pi version where #6768 is closed, then in `flake.nix` restore `url = "github:numtide/llm-agents.nix";` and run `nix flake lock --update-input llmAgents`. Re-verify `pi --version` and test `/compact` on a Copilot Enterprise session before considering this done.
- Resolution (2026-10-12): Pi fixed #6768 and #7579 in core ("Fixed GitHub Copilot compaction and branch summaries using the Individual endpoint instead of the credential-resolved Business or Enterprise endpoint"). The 0.80.7 pin was lifted in `0ff58f4`; `pilot/frontier-pipeline` pins Pi 1.1.0. The same class of bug in pi-checkpoint's summarizer is patched at build time (`1266657`) and reported upstream as nicknisi/pi-extensions#165. Verified in the sandbox: `self_compact` compaction succeeds on a Copilot Enterprise account with Claude and GPT models, top level and in a subagent.

### TASK-0007 — Fix two stale specs failing on clean main (repo-readiness-docs, skill-content)
- Status: Done
- Summary: Two specs failed on a clean `origin/main` checkout (verified on a pristine stash, 2026-10-09): `repo-readiness-docs-spec.sh` asserted a consumption-model phrase `docs/hermes/README.md` no longer carried, and `skill-content-spec.sh` asserted the removed `harnesses: [opencode]` restrictions and the retired "Team mode" distinction.
- Source: feat/prototype-first-entry PR (author self-review, verification rows); baseline proof: stashed clean tree, same 8 failures (1 + 7).
- Notes: **DONE (PR #37, commit `74cce47`)** — specs realigned with post-ADR-0006 content truth (the rendered-tree model; harness-neutrality; per-task verification evidence retained). Fast suite exit 0 on main and on the prototype-first branch.

### TASK-0001 — Upgrade @aliou/pi-guardrails 0.9.5 → 0.17.0
- Status: Done
- Summary: Bump the held pi-guardrails managed package to 0.17.0, enable ask-mode outside-workspace path access, allow normal pushes while auto-denying force pushes, and document repository-local Guardrails configuration in `configure-pi`.
- Source: Package-update review session (commits 822f83d..80a8d19) and follow-up configuration discussion; changelog https://github.com/aliou/pi-guardrails/releases
- Notes: v0.12.0 split Guardrails into four manifest extensions (policy / path-access / permission-gate / Herdr) and renamed public events; v0.14.0 migrated `pathAccess.allowedPaths` to `{ kind, path }[]`. The Nix compiler auto-discovers the latest manifest entries. The repo config uses `pathAccess.mode: ask`; ordinary `git push` is not configured as a gate, while `--force`, `-f`, `--force-with-lease`, and `+refspec` force-push forms are auto-denied. `./tests/run-tests.sh fast`, `./tests/run-tests.sh all`, and `./scripts/pi-dev.sh --verify` pass. `skills/configure-pi/SKILL.md` documents `.pi/extensions/guardrails.json`.

### TASK-0005 — Onboard engineering-agents itself with a root pr-review-hooks.md manifest
- Status: Done
- Summary: The repo defines the PR review process (`docs/references/pr-review.md`) and its Required Repo Hooks table, but has no root `pr-review-hooks.md` manifest of its own — a reviewer of this repo's PRs proceeds on task-supplied facts instead of the fixed-shape manifest (found during the independent review of PR #18, 2026-09-28). Fix: run `assess-repo` against this repo and draft the manifest (review-inputs / review-rules / verification-commands / evidence-captures / pr-tracking / merge-gate), routing it from root `AGENTS.md`.
- Source: Reviewer MINOR finding on PR #18 (review comment 5880478914); parent session onboarding run 2026-09-28.
- Resolution (2026-09-29): manifest drafted at repo root (fixed-shape sections); verification rows copied from the repo's own canonical commands (`docs/testing-strategy.md`); devShell gained `python3` (fixes the 4 red fast-suite specs on `main`); root `AGENTS.md` routing line added (owner-approved in-session).

## Canceled

_No items yet._
