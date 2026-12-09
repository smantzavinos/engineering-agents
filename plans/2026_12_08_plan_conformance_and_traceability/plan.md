# Plan: Plan-to-PR Conformance, Requirement Trace Trees & Self-Contained Docent Models

**Status:** Draft (Ready for Review) · **Date:** 2026-12-08
**Vision:** [`docs/approaches/plan_to_pr_conformance_vision.md`](../../docs/approaches/plan_to_pr_conformance_vision.md)
**Upstream Tool Dependency:** `docent` `v0.4.0` (`docent/docs/PLAN_TRACE_AND_TESTS.md`; builds on shipped `docent` `v0.3.0`)

---

## 1. Goal

Upgrade `engineering-agents` so the Frontier Pipeline realizes the [Plan-to-PR Conformance Vision](../../docs/approaches/plan_to_pr_conformance_vision.md):

1. **Consume `docent` v0.4.0** (durable/plan requirements with multi-level trace trees, Stage-2 `plan`, inline UI `comments[]`, auto-generated Plan tour, readable E2E test scripts, and `docent tests` / `docent requirements` / `docent comments` CLIs).
2. **Make `model.docent.json` the single home** for requirements, architecture, flows, implementation steps, non-diagram artifacts, tests (including E2E scripts & evidence), and review comments — keeping `plan.md` thin.
3. **Extend `tools/model-check.mjs`** to:
   - recognize `plan.artifacts[].path` alongside `plan.md` → `Changes outside the model`, and
   - add **Check 4 (`tests`)** verifying shipped unit & E2E tests and requirement traces against the approved `plan.tests[]` (treating dropped/weakened tests as **Re-approval**).
4. **Support pluggable requirement-tree hooks** (`requirementsTreeCommand`, `requirementsValidateCommand`) so repos using the `UN → UC → FR → DR → Test` stack get automatic ancestor hydration and legal-trace checks, while repos with simpler requirement setups continue working unchanged.
5. **Standardize the PR Plan Conformance Report** produced at `run-plan` Close / `pull-request`, giving the human one high-trust summary proving shipped code, requirements, and unit/E2E tests match the approved plan.

---

## 2. Work Breakdown

### Workstream 1 — Tooling Pin (`flake.lock`)
- After `docent` `v0.4.0` ships and is tagged, run `nix flake update docent` in `engineering-agents`.
- Verify `nix build .#docent` and `docent --help` expose `requirements`, `comments`, `tests`, and Plan tour flags.

### Workstream 2 — `tools/model-check.mjs` Upgrades
1. **Union `plan.artifacts[]` with `Changes outside the model`:**
   - At the latest approval commit, read `approvedModel.plan?.artifacts?.map(a => a.path)` and union it with `parsePlan(planMd).outsideModel`.
   - Preserve full backwards compatibility for existing plans that list paths only in `plan.md`.
2. **Verify `plan` & `comments` diff isolation (`approved` check):**
   - Confirm adding/editing `plan` (Stage 2) or resolving `comments` produces zero `structure` deviations in `model-check approved`.
   - Enforce that **removing or weakening approved `plan.tests[]`** (dropping a test ID, dropping a `verifies` ID, downgrading `layer` e.g. `e2e` → `unit`, dropping required `evidence`, or removing E2E `steps[]`) classifies as **Re-approval**, not a silent `plan` change.
3. **New Check 4: `model-check tests` (included in `model-check all` when `approvedModel.plan?.tests?.length > 0`):**
   - Reads the approved test manifest via `docent tests <approved-model> --json` (from the latest approval commit) and compares against the shipped repo:
     - **Spec existence & change state:** every `added` / `modified` `spec` exists in the shipped tree and was touched since base.
     - **Test identifier presence:** for every declared `testNames[]`, verify each name / workflow `id` exists in `spec` (using simple language-aware matching for Vitest `it`/`test`, Rust `fn <name>`, Python `def <name>`, and JSON `"id": "<name>"`).
     - **Requirement trace check:** when `spec` is a workflow JSON (`trace.requirements`) or carries `// @trace` / `Requirement:` comments, verify every requirement in `PlanTest.verifies[]` is traced.
     - **Repo validator hook:** if `paths.json` defines `requirementsValidateCommand`, run it and surface pass/fail in the check output.
     - **Ledger run cross-check:** confirm every approved `spec` appears in a passing run recorded on the final `HEAD^{tree}` in `review.md`.
   - Emit structured JSON (`--json`) so `review` and `pull-request` can render the PR **Plan Conformance Report** mechanically.
4. **Unit & shell tests:**
   - Expand `tools/model-check.test.mjs` and `tests/specs/model-check-spec.sh` covering:
     - `plan.artifacts[]` recognition for outside-model and catalog/rule/profile changes,
     - `plan` / `comments` diff aspect isolation,
     - Check 4 `tests` pass, missing spec, missing `testName`, missing `DR` trace, and dropped-test re-approval trigger.

### Workstream 3 — Pluggable Repo Hooks (`paths.json` & `assess-repo`)
Extend the optional project path file contract (`architecture-model` → `references/pattern-catalog.md` & `docs/plan-directory-structure.md`):
- `requirementsTreeCommand` *(optional)*: command a `plan-author` runs to pull a feature's existing requirement ancestry (e.g. `UN → UC → FR → DR` as `reused` nodes) into `model.docent.json` JSON format.
- `requirementsValidateCommand` *(optional)*: command run at plan approval and by `model-check tests` to verify canonical/staged requirement files and test traces.
- Update `assess-repo` and `map-patterns` guidance so repos with canonical requirement docs configure `profile.requirements.store` and `profile.requirements.categories` (`idPattern`, `label`, `allowedParents`, `verifiable`).
- Keep all new fields optional so repos without formal requirement trees remain 100% valid.

### Workstream 4 — Canonical Skill Updates (`skills/` → `dist/`)
Update canonical skills and regenerate harness outputs via `node tools/render-skills.mjs --write` (also completing any remaining `c4ish` → `docent` references in skill text):

| Skill | Changes |
|---|---|
| `architecture-model` | Update *"One home per kind of content"* so `requirements[]` (trace tree), `plan` (`steps[]`, `artifacts[]`, `tests[]` with E2E scripts/evidence, `gates[]`), and `comments[]` live in `model.docent.json`, keeping `plan.md` thin. Add Check 4 (`model-check tests`), re-approval rules for weakened/dropped approved tests, and new `docent` CLI commands (`comments`, `requirements`, `tests`, `tour --tour plan`). |
| `scope` | Support **two-stage review** (Stage 1 Design tour `#tour=review` → Stage 2 `plan` + Trace Tree + Plan tour `#tour=plan`). Use **inline UI comments** (`docent view`) as the primary human feedback channel; feed `docent comments --open --json` back to `plan-author`; require `docent validate --strict`, `docent comments --fail-on-open`, and `requirementsValidateCommand` (if set) before recording `Approved:`. |
| `plan` | Instruct `plan-author` to hydrate the requirement trace tree (`requirementsTreeCommand` when configured, otherwise authored `requirements[]`), link design elements via `satisfies`, and author `model.plan` (`steps[]`, `artifacts[]`, `tests[]` with `change`, `testNames[]`, `verifies[]` legally traced to `DR`s, `preconditions[]`, numbered E2E `steps[]`, `evidence[]`, and `gates[]`). On revisions, read `docent comments --open --json` and `reply`/`resolve` addressed comments. |
| `review` | **Plan mode:** walk Requirements Trace Tree + Design tour + Plan tour; verify hierarchy/legal traces, `plan-coverage`, `test-coverage`, wave DAG, E2E test scripts, and `plan.artifacts[]`. **Code mode:** own verdicts on all 4 checks (`validate`, `code`, `approved`, `tests`), perform an explicit **E2E Script Fidelity** audit (comparing shipped E2E workflow/spec steps against approved `plan.tests[].steps[]`), and sign off on the **PR Plan Conformance Report**. |
| `implement` | Follow `model.plan.steps[]` waves, create/update exact `plan.tests[]` (matching `spec`, `testNames[]`, `DR` traces, E2E steps, and `evidence[]`), persist durable requirement changes via repo hooks (`docent requirements --changes`), and run `model-check all` (including Check 4 `tests`) before handoff. |
| `run-plan` | Pass approved test expectations to `implementer` and `reviewer`; treat Check 4 re-approval triggers (dropped/weakened tests) identically to structural re-approval stops; at **Close**, assemble the **PR Plan Conformance Report** from `model-check all --json`, `docent requirements --changes`, `docent tests`, `docent comments --fail-on-open`, and the reviewer's E2E script-fidelity verdict. |
| `pull-request` | Embed the standardized **PR Plan Conformance Report** at the top of the PR body (and for multi-submodule PR sets, place the rolled-up report on the root PR with scoped conformance tables in each submodule PR). |

### Workstream 5 — Standardized PR Plan Conformance Report Template
Define one concise, scannable report format (owned by `pull-request` / `review`):

```markdown
## Plan Conformance Report

**Verdict:** CONFORMS TO APPROVED PLAN (`<approved-sha>`) | DEVIATIONS REQUIRE REVIEW
**Plan:** `<path/to/model.docent.json>` · **Open review comments:** 0 (`docent comments --fail-on-open`)

### 1. Architecture & Pattern Conformance
- `model-check code`: PASS (X/X elements, tags agree, Y unaccounted lines reviewed)
- `model-check approved`: PASS (0 unrecorded deviations)
- Deviations: none *(or bullet table with class & reviewer verdict)*

### 2. Requirements Traceability
- Repo validator (`<requirementsValidateCommand>`): PASS
| ID | Category | Change | Ancestor Trace | Canonical Target Updated |
|---|---|---|---|---|

### 3. Approved Tests vs. Shipped Tests
#### Unit & Integration Tests
| Plan ID | Change | Traced DRs | Shipped Spec & Test Name(s) | Result |
|---|---|---|---|---|

#### E2E Tests & Script Fidelity
| Plan ID / TC | Change | Traced DRs | Shipped Spec | Script Fidelity (Reviewer) | Result & Evidence |
|---|---|---|---|---|---|

- Extra tests added beyond plan: none *(or brief list with reason)*

### 4. Verification Gates (`HEAD^{tree}`)
| Gate | Command | Result |
|---|---|---|
```

### Workstream 6 — Repo Docs & Canonical Requirements Sync
- Update `docs/frontier-pipeline.md`, `docs/plan-directory-structure.md`, and `docs/requirements.md` (with owner approval for any canonical requirement edits) to reflect Check 4, the conformance report, and self-contained `model.docent.json` artifacts.

---

## 3. Consumer Repository Integration Pattern (Example)

Any repository using a multi-level requirement store (such as `UN → UC → FR → DR`) can opt into full tree hydration and conformance checking with two small repo-local additions:
1. **Requirements tree & trace script:** expose a read-only CLI command (for example `--docent-slice <id1,id2,...>`) that emits the feature's existing ancestor/staged requirement slice in `docent`'s `requirements[]` JSON format, alongside a trace validation command.
2. **Profile & path file (`profile.docent.json` & `paths.json`):**
   - Declare `requirements.categories`: e.g., `UN` (`allowedParents: []`, `verifiable: true`), `UC` (`allowedParents: ["UN"]`, `verifiable: true`), `FR` (`allowedParents: ["UC"]`, `verifiable: false`), `DR` (`allowedParents: ["FR"]`, `verifiable: true`).
   - Register `requirementsTreeCommand` and `requirementsValidateCommand` in `paths.json`.

---

## 4. Verification & Done Criteria

- `node tools/render-skills.mjs --check` passes (all harness renders in `dist/` in sync with canonical `skills/`).
- `node --test tools/model-check.test.mjs` passes (including `plan.artifacts[]`, diff aspect isolation, and Check 4 `tests`).
- `bash tests/specs/model-check-spec.sh` passes.
- `./tests/run-tests.sh all` passes with zero regressions.
- End-to-end dry run on a sample model with a `UN → UC → FR → DR → Test` tree and E2E script produces a passing `model-check all` verdict and a complete **PR Plan Conformance Report**.
