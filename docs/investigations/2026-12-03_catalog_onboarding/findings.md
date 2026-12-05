# Pattern-catalog findings: engineering-agents

**Date:** 2026-12-03 · **Mode:** start a catalog (`map-patterns`) · **Status:** working notes of the catalog author; not a catalog document

Everything found about existing code lives here, outside the catalog's paths
(`docs/patterns/`). The entries state the rules; this file holds the counts,
the twins, the partial fits, the decisions and what was not read. The
companion `assessment.md` is the `assess-repo` report.

Owner's standing instruction (2026-12-03): accept all recommendations, decide
and continue; every such call is recorded below as a dated decision marked
"to confirm in review".

## Decisions

Each decision is dated and names its source. The owner vetoes in review.

- **D1 (2026-12-03) — Requirements layout: keep the single `docs/requirements.md`.**
  Tested against the model's own when-rule (`docs/references/requirements.md`,
  Sequence-Doc Reference Implementation). This is a process and tooling repo:
  its four live use cases (UC-001…UC-004) are contributor and maintainer
  contracts, not user-facing flows; it has no end-to-end suite organised one
  workflow spec per use case (the levels are fast specs, `all` = specs + flake
  eval + proof-set, `full` = CLI smoke). The when-rule's "tooling,
  infrastructure or process repo → single file" row matches, so the sentence
  PR #46 wrote and ADR 0014's constraint hold. *Owner's standing instruction,
  2026-12-03: accept all recommendations; to confirm in review.*
- **D2 (2026-12-03) — Canonical requirement edits are proposals only.**
  `docs/requirements.md` is left byte-for-byte unchanged on this branch; every
  proposed edit is listed in the PR body under "Canonical requirement edits
  (need your approval)". Source: `AGENTS.md` (draft requirement changes stay in
  plan artifacts until approved). *To confirm in review.*
- **D3 (2026-12-03) — No `.pi/settings.json` for this repo.** The repo ships
  the canonical `agents/*.md`; a project override would shadow the machine's
  model set at `role.mjs` resolution time, and `.gitignore` ignores `.pi/*` by
  design. The role → model assignment is documented in `agents/README.md`
  from `nix/modules/pi/model-sets.nix`, with a manual fallback order for the
  critical roles. Source: `agents/AGENTS.md` (Override Guidance). *To confirm
  in review.*
- **D4 (2026-12-03) — Catalog location.** Area docs, profile and path file in
  `docs/patterns/`; one small `c4ish` model per entry beside them; this
  findings file and the assessment in `docs/investigations/` (the repo's
  precedent for non-plan investigation artifacts). *To confirm in review.*
- **D5 (2026-12-03) — `skills/**/SKILL.md` is listed under `noTag`.** A
  SKILL.md must start with the `---` frontmatter delimiter, which
  `tools/model-check.mjs#firstComment` reads as a `--` comment marker, so a
  whole-file tag there can never be read and a leading comment line would
  break frontmatter parsing in the renderer and in Pi. Source: read of
  `tools/model-check.mjs:214-290`. *To confirm in review.*
- **D6 (2026-12-03) — No conformance rule is written.** The repo has no rule
  engine; `rules` in the path file names a path that matches nothing yet.
  Rule sketches are under "Rules that could be written". *To confirm in
  review.*

## Requirements handling under the new model (evidence)

- Posture: **maintains requirements**, single file (`docs/requirements.md`).
- Evidence tier 1 (contract tests): strong on the test side — 62
  `Requirement:` citations under `tests/`. The chain `FR → UC › test` is only
  partly walkable:
  - Coherent: `tests/specs/repo-readiness-docs-spec.sh` cites FR-001…FR-005,
    FR-009, FR-010, NFR-002, OPR-001 and asserts those contracts;
    `tests/specs/proof-set-runtime-spec.sh` cites FR-006;
    `tests/specs/skill-content-spec.sh` cites FR-009 and FR-010 for the
    PR #46 hooks.
  - Coherent by convention: `repo-structure-spec.sh`, `flake-eval-spec.sh`,
    `skill-render-spec.sh` and `skill-content-spec.sh` cite the retired
    FR-007, FR-008, NFR-003 and OPR-003. Those specs assert that the retired
    team-mode artefacts stay absent, so they guard the *Retired* notes. The
    sequence-doc model keeps a retired entry in place with its reason; a test
    that guards the retirement cites it. Kept.
  - Mis-citations: `board-tools-spec.sh`, `pr-sweep-dispatch-spec.sh`,
    `pipeline-dispatch-spec.sh` and `hermes-docs-spec.sh`, twelve
    `tests/scripts/test_*.py`, `tests/lib/t3-dispatch-cases.sh` and two
    `tests/spec-fixtures/session-launcher/*` files cite `FR-001` (root
    routing) for behaviour no requirement covers (the tracker adapter, the
    dispatchers, the sweep). Added by `404321c`. Recommendation: a test with no
    covering requirement cites nothing, or the owner adds FRs for the shipped
    tool families (proposal in the PR body).
- Evidence tier 2 (one E2E workflow spec per use case): not present and not
  required — the use cases are not user-facing. Tier 3 (demo) and tier 4
  (coverage report): N/A.
- **Not verified** today (no test asserts them): NFR-001 (lightweight, local,
  Markdown); WF-003 / FR-003 beyond a structural check of the backlog's
  operations table; OPR-002 (requirement changes recorded in commits).
- Validation that exists: the grep queries in `docs/requirements.md`. None
  checks that a cited ID exists. Proposal: one read-only check in
  `tests/specs/repo-readiness-docs-spec.sh` — every `Requirement: <ID>` under
  `tests/` names an ID defined in `docs/requirements.md` (fails on a seeded
  `FR-999`).

## Area: tooling (`tools/`, `nix/modules/pi/*.mjs`)

Survey by `helper` (read-only), spot-checked by the author.

### `nix/modules/pi/*.mjs` — the contract helpers

| file | lines | exit 2 | exit 3 | spec |
|---|---|---|---|---|
| `compile-managed-packages.mjs` | 847 | unknown arg, missing flag (`parseArgs` :20-45), missing source (:213) | malformed contract, overlap, unknown hidden skill (`compiler-contract-spec.sh:221-319`) | `tests/specs/compiler-contract-spec.sh` |
| `check-managed-package-status.mjs` | 769 | unknown arg, missing `--manifest` (:101-106) | internal failure (:768) | `tests/specs/managed-package-status-spec.sh` (`assert_exit_code` :109) |
| `build-managed-package-install-state.mjs` | 325 | unknown arg, missing flag (:39-43) | internal failure (:324) | `tests/specs/managed-package-install-state-spec.sh` |

The three share one skeleton, copied file to file: `class ExitError`
(:9 / :9 / :8), `function usage()`, `function parseArgs(argv)`,
`async function readJson(filePath, { exitCode, label })`, and
`main().catch(...)` writing the message to stderr and exiting with
`error.exitCode`, else `internal … failure` and exit 3
(`compile-managed-packages.mjs:833-847`). Every list it emits is sorted with
`localeCompare` (`compile-managed-packages.mjs:123,190,219,245,294,461-476,594`).
The only shared code is `nix/modules/pi/skill-visibility.mjs` (11 lines,
`manualSkill`), imported by the compiler. `nix/AGENTS.md` calls the compiler "a
contract helper, not a scratch script" and names its CLI surface, exit codes,
deterministic ordering and output shape as the contract.

### `tools/`

Ten files. Only `model-check.mjs` documents its exit codes (0 pass · 1 a check
failed or re-approval needed · 2 usage or environment; `:48`), with
`UsageError` (:559) and `process.exitCode` (:884). The rest diverge:
`render-skills.mjs` and `sync-skills.mjs` exit 1 on usage (`fail()` :35-38 /
:23-26); `scenario-trace.mjs` (:52) and `process-sim.mjs` (:44) exit 2;
`measure-gate-cost.sh` exits 64 (:21); `pi-work-trace.mjs`,
`work-trace-render.mjs` and `critical-path.py` exit 1 through an uncaught
throw. So there is no repo-tool exit-code convention to catalogue; the
contract-helper entry names the three Nix helpers only.

Twins in `tools/`: `walkFiles` (`render-skills.mjs:296-303` ↔
`sync-skills.mjs:41-49`, divergent return shapes); `fail()` (:35 ↔ :23); the
`--validate-with` block (`scenario-trace.mjs:229-235` ↔
`pi-work-trace.mjs:486-492`); an unnamed argv loop in three trace tools.

Coverage: `model-check.mjs` has unit tests (`model-check.test.mjs`, 9 describe
groups, run by `tests/specs/model-check-spec.sh`); `render-skills.mjs` has a
wrapper spec only. No spec or test references `sync-skills.mjs`,
`pi-work-trace.mjs`, `scenario-trace.mjs`, `work-trace-render.mjs`,
`process-sim.mjs`, `critical-path.py` or `measure-gate-cost.sh`.
`docs/architecture.md` omits `sync-skills.mjs` from its `tools/` list. The
seven `.mjs` files carry a shebang but no executable bit (invoked as
`node tools/…`).

Not read: the bodies of the four trace tools and `process-sim.mjs`; their
headers and argument parsing only.

## Area: skill rendering (`skills/`, `harnesses/`, `skill-resources.json`)

Survey by `helper` (read-only); author re-read `tools/render-skills.mjs:240-330`
and the header of each `SKILL.md`.

- 21 canonical skills. `name` equals the directory in all 21 — and **nothing
  enforces it**: the rule is in `skills/AGENTS.md` (Naming Rules) only.
- Enforced by `tools/render-skills.mjs`: frontmatter starts the file (:188-190)
  and is terminated (:191-192); `description` present (:224-226);
  `compatibility` stripped and injected per harness (:220, :227, :236);
  `harnesses:` parsed, absent meaning all (:204-212, :274-277);
  `disable-model-invocation` stripped and re-injected from `hiddenSkills`
  (:222, :233-235); every macro expanded (:128, :132, :183, :251, :257).
  `tests/specs/skill-render-spec.sh` adds: no `compatibility` in canonical
  (:84-102), injected value per harness (:228-238), Pi delegation blocks are
  valid JavaScript (:313-333), `dist/` drift (:50-54), the Antigravity size
  limits (:287-307) and that its model-visible set equals Pi's (:261-281).
- **No skill uses a macro.** `{{delegate:…}}` and `{{note:…}}` occur in 0 of 21
  `SKILL.md` files (only in `skills/AGENTS.md` as documentation). The role maps
  in `harnesses/pi.json:10-35` and `hermes.json:9-28` are exercised only by
  spec fixtures. `antigravity.json` has no `delegationStyle` by design (ADR
  0013): a macro rendered for it fails the render.
- `skill-resources.json`: an object keyed by skill name; each entry an array of
  `{ source, target }`. Validated in `loadSkillResources`
  (`tools/render-skills.mjs:49-82`): valid JSON, object keyed by skill, known
  skill, array entries, string `source` and `target`, no absolute or `..`
  path, no repeated target, source exists; and a target that collides with a
  skill's own file fails in `buildRenderTree` (:285-288). 9 skills carry
  resources (assess-repo 6, backlog / triage-backlog / work-item /
  software-development 4 each, pull-request and architecture-model 3,
  babysit-pr 2, map-patterns 1).
- `tools/sync-skills.mjs`: read-only diff of an installed tree against
  `dist/skills/<harness>/`; exit 1 on any usage error; no test.

## Area: board and pipeline automation (`scripts/`)

Author's own reading of every `gh()` wrapper, `gh-project.py#mutate_field`,
`gh-project.py#post_comment`, `post-comment.py`, `pipeline_runtime.py`, and
the import block of each script. Survey by `helper` pending at the time of
writing (see "Pending surveys").

- **One `gh()` per script.** `gh-project.py#gh(config, *args)` (:313) is the
  canonical wrapper: `GH_BIN`, 90 s timeout, `RuntimeError` on a non-zero
  exit, JSON parsed, `--slurp` paged; `graphql(config, query, **variables)`
  (:333) is built on it. `board-sync.py` and `unheard.py` reach it through a
  wrapper (`ctx.gh` → `gp.gh(self.config, *args)`, `board-sync.py:200`,
  `unheard.py:335`). Three copies predate the shared-module model and carry
  the token-file read themselves: `pipeline-dispatch.py#run`/`gh` (:427-446,
  token file read in `env_clean` :421-425), `pr-sweep-dispatch.py#gh`
  (:415-430, 60 s timeout, no explicit encoding, error text cut at 300) and
  `post-comment.py#gh` (:47-54). Each script has exactly one
  `subprocess.run` site for `gh`. `GH_TOKEN` is read in exactly one place per
  dispatcher. Twins: the three copies of `gh()` — the direction already noted
  by TASK-0009.
- **Guarded tracker write.** Every field change goes through
  `gh-project.py#mutate_field(config, number, field, value, comment, expect,
  ack_reply)` (:723-768): the field must exist; `--expect` is a
  compare-and-set; `Up next` needs `--ack-reply` naming a human reply
  (`verify_ack_reply` :658-669); `Autonomy`, `Later` and unacknowledged
  `Up next` are refused (`validate_change` :687-695); `Canceled` needs a
  reject or a not-planned close (:672-681); an audit comment is posted and
  read back **before** the write (:756); the value is written and read back.
  `board-sync.py#move` (:226) wraps it; the CLI `move` / `set` subcommands
  call it; `docs/references/delivery-pipeline.md` §5 and
  `docs/references/task-tracking.md` already say "use the adapter's `move` and
  `set` for every change so its guards apply".
- **Bot comment.** `gh-project.py#post_comment` (:698-705) forces the 🤖
  prefix (`bot_body`), posts, and reads the body back. `post-comment.py`
  lints with `comment_style.lint` and refuses (exit 2) from
  `COMMENT_STYLE_ENFORCE_FROM`. On a shared owner/agent account only a
  comment that is not a bot comment counts as an owner reply
  (`human_comment`, `gh-project.py:582`).
- **Dispatch record.** Both dispatchers append one JSON line per session start
  to `dispatches.jsonl` (`pipeline-dispatch.py#record` :778-783;
  `pr-sweep-dispatch.py#record` :763-768 — twins, `sort_keys=True`), and
  `pipeline_runtime.live_authors` is the one reader that turns those records
  into the board's shared WIP limit.
- `pipeline_runtime.py` (299 lines) is the shared tick-helper module:
  `fresh_lines`, `job_down` / `job_up`, `quiet_now`, `live_authors`,
  `repositories`, `board_states`. Imported by `board-sync.py:51`,
  `gh-project.py:62`, `pipeline-dispatch.py:93`,
  `pr-sweep-dispatch.py:70`, `unheard.py:38`. `commands.py` is imported by
  the same five plus nothing else; `comment_style.py` by `post-comment.py:26`
  and lazily by `unheard.py:389`.

## Area: verification (`tests/`)

Author's own reading of `tests/lib/common.sh`, `tests/run-tests.sh`,
`model-check-spec.sh`, `preset-spec.sh`, `board-tools-spec.sh`, the import
block of every `tests/scripts/test_*.py` and the header of
`tests/scripts/fake_github.py`. Survey by `helper` pending.

- **Shell spec.** `tests/lib/common.sh` (64 lines) holds only path and lookup
  helpers: `tests_dir`, `repo_root`, `require_commands` (exit 2 when a
  command is missing), `settings_path`, `hostname_val`, `nix_bin`,
  `home_manager_bin`, `pi_bin`, `assert_writable_regular_file`. Every spec
  re-declares its own `pass` / `fail` counters and `PASS`/`FAIL` printing;
  `assert_file_contains` is defined per spec, not in `common.sh`. 24 specs are
  wired into `tests/run-tests.sh` by an explicit list (:57-80), each listed in
  `tests/README.md` and `docs/testing-strategy.md`; a listed spec that is not
  executable fails the run (:83-92). `board-tools-spec.sh` computes `ROOT`
  itself and never sources `common.sh` (a partial fit).
- **Unit test of a script.** Each `tests/scripts/test_*.py` loads its subject
  with `importlib.util.spec_from_file_location(name, SCRIPTS / file)` (the
  same four lines in eleven files: `test_board_sync.py:20-24`,
  `test_gh_project.py:22-23`, `test_unheard.py:20-24`,
  `test_pipeline_workspace.py:20-23`, …), patches `gh` / `graphql` with
  `fake_github.FakeBoard`, isolates state in `tempfile`, and is run by a
  wrapper spec (`board-tools-spec.sh`, `pipeline-dispatch-spec.sh`,
  `pr-sweep-dispatch-spec.sh`). `tests/scripts/fake_github.py` serves the same
  routes twice: as a patched module and, run as `GH_BIN`, as an executable over
  `FAKE_GH_STATE`, which lets a spec drive a CLI end to end with no network.
- `tools/model-check.test.mjs` uses `node:test`, builds fixture repositories
  in temp dirs, and is run by `tests/specs/model-check-spec.sh`.

## Rules that could be written (sketches; none written)

1. *Skill name equals directory.* Trivially checkable on the frontmatter;
   passes on all 21, fails on a seeded rename. Fits one assertion in
   `tests/specs/skill-render-spec.sh` more than a rule engine.
2. *Every `gh` subprocess call sits in the script's one `gh()` wrapper.* A
   grep-shaped rule over changed `scripts/*.py`: any `subprocess.run([…"gh"…])`
   outside the wrapper fails. Sketch only.
3. *A spec cites only defined requirement IDs.* See the proposal under
   "Requirements handling".

## Pending surveys

Launched through `delegate_task`, role `helper`
(`zai-coding-plan/glm-5.3-flash`, thinking `low`, provider instance `pi`), all
read-only. Completed: tools, skill rendering. Results consumed and digested
above.

| area | taskId | state |
|---|---|---|
| `tools/` | `…delegate-task%3A5db9254e-6b55-485e-968e-ec0f8d44f280` | consumed |
| rendering | `…delegate-task%3A6ee3b31d-3fb3-42b0-b27e-6bf66eb1123e` | consumed |
| `scripts/` | `…delegate-task%3A32cba9e8-69bc-47f7-806f-54d88e6bb09e` | consumed |
| `tests/` | `…delegate-task%3A5ec838bc-b6a0-4fec-8970-e314225d30f2` | consumed |
| `nix/` | `…delegate-task%3A5cf39e1d-85ce-467b-8fe5-ac0ca23e2374` | pending |

(The full ids share the prefix
`node:delegated-task:command%3Amcp%3Aeda83fbb-62a2-4cae-85c5-565815f51290%3A`.)

## Addendum: surveys consumed after the first draft

### `tests/` survey (consumed)

- 24 specs, all `set -euo pipefail`; 22 source `common.sh` (not
  `board-tools-spec.sh`, not `pi-tasks-bridge-spec.sh`); 21 in the fast list.
  **Unwired:** `pi-module-content-spec.sh` and `pi-vendor-spec.sh` run in no
  mode; `flake-eval-spec.sh` only in `all`. `tests/README.md`'s Quick Commands
  omits `model-check-spec.sh`, `pipeline-dispatch-spec.sh`,
  `pr-sweep-dispatch-spec.sh`.
- **Orphaned suite:** `tests/scripts/test_pipeline_workspace.py` (6 tests) is
  run by no spec, runner or doc.
- `tests/lib/t3-dispatch-cases.sh` is sourced by the two dispatcher specs only
  (`t3_run`, `t3_prepare`, `t3_snapshot`, `t3_flow_cases`; callers pre-define
  `t3_tick`, `t3_seed_session`, `t3_seed_result`, `t3_expected_title`,
  `check` / `refute`).
- Two tools under test follow the contract-helper exit vocabulary:
  `tests/scripts/resource-snapshot.mjs` (0 · 2 `EXIT_ENVIRONMENT` · 3
  `EXIT_INTERNAL`, :34-36) and `tests/scripts/assert-contract.sh` (1
  `EXIT_CONTRACT` · 2 · 3, :12-14); both called by `proof-set-runtime-spec.sh`
  and `tests/test-fast.sh`. `run-startup-warning-extension.mjs` is a harness
  (exit 0; 1 on an uncaught error).
- Python suites: 14 files, all `unittest`; 12 re-implement the
  `spec_from_file_location` loader under different names (`load`, `_load`,
  `load_launcher`, inline); two use `runpy.run_path`. Canonical shape
  `tests/scripts/test_gh_project.py:22-25`.
- `tests/scripts/fake_github.py` (357 lines): `FakeBoard` (:31) with
  `add_issue` (:65), `comment` (:114), `graphql` (:148), `gh` (:228), and a
  `cli` entry (:328) serving `$FAKE_GH_STATE` as an executable `GH_BIN`.
- `tools/model-check.test.mjs`: `node:test`, 9 describe blocks, 72 cases,
  fixture repos via `run` / `git` / `put` / `repository()` (:605-613).
- `Requirement:` citations under `tests/`: FR-001 in 22 files (25×), FR-007
  5, FR-008 5, NFR-003 3, OPR-003 3, FR-009 2, FR-010 2, FR-006 2, others 1.

### `nix/` survey (consumed)

- Contract helpers: **none documents its CLI in a header**; the contract lives
  in `nix/AGENTS.md` (Compile Helper Behavior). `check-managed-package-status.mjs`
  is the only one with `--help` (:95-98). Duplicated across all three:
  `ExitError`, `usage()`, `parseArgs`, `readJson`, `isPlainObject`
  (compile :9-74, check :9-158, build :8-78). Invoked from
  `config.nix:591-596` (`runCommand "pi-managed-packages"`); the status helper
  is no derivation, it is wired as an env helper in `flake.nix:146,157` and
  called by `scripts/check-updates.sh:17` and `scripts/pi-launch-wrapper.sh:10`.
- **Pure helpers consumed by more than one module** (all in
  `nix/modules/pi/config.nix`, signature `{ lib, pkgs, self }`, no `config`):
  `makePiConfig` (:1005), `makePiManagedPackages` (:517), `makeManualSkill`
  (:901), `mergePiSettings` (:836), `mergeMcpConfig` (:857),
  `mergeWebSearchConfig` (:881), `defaultPowerlineTheme`; consumers
  `default.nix:25-37`, `nixos-user.nix:36-43`, `flake.nix:112-116` (`lib`).
- **Managed-package pin pair.** Seven git-source packages pin a 40-hex commit
  twice: spec in `managedPackages` (`config.nix:46-260`) and `rev` + tarball
  in `gitSources` (`config.nix:262-323`): pi-ext-leader-key :158-159 / :264-266,
  pi-powerline-footer :95-96 / :272-274, pi-zentui :104-105 / :280-282,
  pi-guardrails :178-179 / :288-290, pi-checkpoint :72-73 / :304-306,
  pi-subdir-context :119-120 / :296-298, pi-tasks :253-254 / :313-315.
  Enforced by `tests/specs/pi-vendor-spec.sh:123-137` — **which is wired into
  no test mode**, so the documented enforcement never runs in a gate.
  `tests/fixtures/proof-set.json` (schemaVersion 2) pins `sourceSpec` commits,
  checked by `proof-set-runtime-spec.sh:539-541` through
  `tests/scripts/assert-contract.sh:119`.
- Extensions (`nix/modules/pi/extensions/*/index.ts`): three self-contained,
  differently shaped files — `pi-lens-policy` ESM default export (:91),
  `startup-staleness-warning` CJS `module.exports` + `.default` + `.hooks`
  (:211-215), `pi-tasks-subagents-bridge` ESM (:111). No shared code. Not a
  pattern; each is bespoke.
- Policy data: `guardrails.json` is validated by
  `tests/specs/pi-module-content-spec.sh:27-49` (**also unwired**);
  `pi-lens-global.json` by `flake-eval-spec.sh:266-282`.
- Deprecated Nix attrs (TASK-0012), confirmed: `pkgs.stdenv.isLinux` at
  `t3-code/default.nix:21,65,66`; `pkgs.system` at `t3-code:85-93`,
  `claude-code:15`, `pi/default.nix:41-43,180-181`, `nixos-user.nix:130,144,145`.

### `scripts/` survey

Consumed after this addendum; its digest is under "Addendum: the `scripts/` survey". The author’s own reading under
"Area: board and pipeline automation" stands until it arrives.

## Lint debt in two golden-example files (pre-existing)

`pi-lens` reports these on `scripts/gh-project.py` and `scripts/board-sync.py`
whenever the files are touched. They are byte-identical at `origin/main`; the
catalog's change to each file is one `@pattern` comment line. None is a
correctness defect: the two unguarded `json.loads` sites are caught by the
scripts' `__main__` handlers (ValueError, OSError → exit 1), which is their
documented contract. Left out of the onboarding branch because they are
unrelated production edits in the tracker the board runs on a schedule
(`docs/coding-rules.md:24`, `AGENTS.md:7`). Proposed to the owner as one issue.

| file | line | finding |
|---|---|---|
| `scripts/gh-project.py` | 210 | `json.loads(path.read_text())` without try/except (`load_config`) |
| `scripts/gh-project.py` | 331 | `json.loads(text)` without try/except (`gh`) |
| `scripts/gh-project.py` | 635 | prefer `dict` over a useless lambda |
| `scripts/gh-project.py` | 643, 889, 1058 | ambiguous variable name `l` |
| `scripts/gh-project.py` | 694 | single `if` instead of nested `if` |
| `scripts/gh-project.py` | 866 | loop control variable `field` not used |
| `scripts/gh-project.py` | 1078 | identity operator with a literal |
| `scripts/board-sync.py` | 830 | `urlopen` for a URL built from configuration (audit the scheme) |
| `scripts/board-sync.py` | 869 | percent format instead of format specifiers |
| `scripts/board-sync.py` | 1066 | `zip()` without `strict=` |

## Decisions after the first draft

- **D7 (2026-12-03) — Seven entries, not ten.** Left out, each for a stated
  reason: `skill/canonical-skill` (every skill follows the shape, but no
  golden example can carry its tag, D5; the remedy is one tool change,
  proposed); `automation/dispatch-record` (the two writers are deliberate
  copies under the copy-one-file install model and the reader has unit tests;
  it becomes an entry when the shared-module model reaches the dispatchers);
  `automation/bot-comment` (one linted poster for sessions, five unlited
  posters in the scripts: two paths for one job is a decision, not a
  pattern). *Owner's standing instruction, 2026-12-03: accept all
  recommendations; to confirm in review.*
- **D8 (2026-12-03) — False citations removed on the test side.** `cc864ba`
  deletes `Requirement: FR-001` from 21 files under `tests/` (four specs,
  `tests/lib/t3-dispatch-cases.sh`, fourteen unit-test docstrings, two
  fixtures). FR-001 is root routing; a test whose behaviour no requirement
  covers now cites nothing. FRs for the tracker adapter, the dispatchers and
  the sweep are proposed to the owner in the PR body. *To confirm in review.*
- **D9 (2026-12-03) — Test fixes, each in its own commit with a seeded-fault
  proof.** `2bde378` wires `pi-vendor-spec.sh` and
  `pi-module-content-spec.sh` into the fast list and the orphaned
  `test_pipeline_workspace.py` into its wrapper (zeroed `rev` → 23/1;
  version `0.18.0` → 29/1; a seeded failing test → `FAIL: unit tests:
  test_pipeline_workspace`); `ae180f7` pins the install-state helper's exit
  codes (an unknown flag made to exit 1 → `expected exit 2, got 1`);
  `665dfb0` adds the citation-existence check (a stray `FR-999` →
  `FAIL: Requirement: citations name undefined IDs: FR-999`). All pass after
  the revert. *To confirm in review.*
- **D10 (2026-12-03) — Lint debt in two golden examples left as is.** See
  "Lint debt in two golden-example files". *To confirm in review.*
- **D11 (2026-12-03) — Layout as built.** `docs/patterns/`: `README.md`
  (index), `tooling.md`, `packaging.md`, `verification.md`, `automation.md`,
  `skill.md` (what is not covered yet), `profile.c4ish.json`, `path.json`,
  `diagrams/*.c4ish.json` (seven). Findings and the assessment in
  `docs/investigations/2026-12-03_catalog_onboarding/`. Root `AGENTS.md`
  names the path file and the profile. *To confirm in review.*

### Rests on a decision

The catalog as committed rests on D1 (single requirements file), D2
(canonical edits are proposals), D3 (no `.pi/settings.json`), D5 (`SKILL.md`
under `noTag`), D6 (no rule written), D7 (seven entries), D8 (citation
removal) and D10 (lint debt left). The owner vetoes in review.

## Verification recorded (c4ish)

- `c4ish validate --strict` on each of the seven diagrams with
  `--profile docs/patterns/profile.c4ish.json`: `0 error(s), 0 warning(s)`.
- `c4ish code docs/patterns/profile.c4ish.json --root .`: exit 0, seven
  references resolved, each with its tag.
- `c4ish code <diagram> --profile … --root .` on each diagram: the golden
  reference resolved.
- `c4ish profile docs/patterns/profile.c4ish.json`: exit 0.
- Ids in the docs, the profile and the README are one set (checked by
  script); every `catalog` link resolves to its entry heading.

## Addendum: the `scripts/` survey (consumed)

- 17 files. Every script routes all of its `gh` calls through exactly one
  helper, and no script has a second `gh` subprocess site:
  `gh-project.py#gh` (12 call sites), `board-sync.py` (`ctx.gh` / `ctx.gql`
  → `gp.gh`, 15 sites), `pipeline-dispatch.py#gh` (11), `pr-sweep-dispatch.py#gh`
  (16), `unheard.py` (`Run.gh` → `gp.gh`, 4), `post-comment.py#gh` (5).
  `session_launcher.py` never runs `gh`.
- Token reads: `pipeline-dispatch.py#env_clean` (`GH_TOKEN`, `GH_TOKEN_FILE`),
  `pr-sweep-dispatch.py#gh` (same), `board-sync.py#jira_token` (`JIRA_PAT`).
- Twins, with the canonical owner: `load_gp` (identical in `board-sync.py`,
  `unheard.py`); `bot_body` (identical in `gh-project.py`,
  `pipeline-dispatch.py`); `wait_kind`, `review_status`, `comments_of`,
  `by_agent`, `parse_reply`, `reply_menu`, `in_pr_stage` (near-identical
  private copies in `pipeline-dispatch.py`); the whoami fetcher (four
  copies); `alive` (identical in both dispatchers); `record`,
  `load_records`, atomic `tmp + os.replace` (five copies); `first_line`
  (`commands.py`, `unheard.py`).
- Bot-comment path: `post-comment.py` lints with `comment_style.lint` and is
  the poster the four prompts mandate; five other posting functions post
  without it (13 call sites, plus every guarded move that carries a comment).
- Environment variables read but not documented in the script's own header:
  `pi-launch-wrapper.sh` (11 of 11), `check-updates.sh` (9), `session_launcher.py`
  (4; documented in its callers), `pipeline_runtime.py` (5).
- Unit tests without a wrapper of their own but run by one:
  `test_session_launcher.py`, `test_comment_style.py`, `test_commands.py`.

## Gate runs

Recorded in the PR body as they were run; none is recorded that was not run.
