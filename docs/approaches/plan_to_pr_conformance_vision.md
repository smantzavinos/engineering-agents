# Vision: Plan-to-PR Conformance & Full Requirement Traceability

**Status:** Living Vision (Proposed Evolution of the Frontier Pipeline) · **Date:** 2026-12-08

> This document captures the durable north-star workflow for approving work up front and reviewing PRs by conformance. It is intentionally separate from repo-specific implementation plans so the vision can evolve cleanly as we pilot and refine it.
>
> **Implementation plans derived from this vision:**
> - **Tooling (`docent` v0.4.0):** `docent/docs/PLAN_TRACE_AND_TESTS.md`
> - **Process, checks & skills (`engineering-agents`):** [`plans/2026_12_08_plan_conformance_and_traceability/plan.md`](../../plans/2026_12_08_plan_conformance_and_traceability/plan.md)

---

## 1. Core Thesis

Today, reviewing a non-trivial agent-built PR still requires too much human re-reading of diffs, scattered docs, and test files to be confident the right thing was built and proved.

The goal of this workflow is to **move human judgment cleanly to Plan Approval**, so that **PR review becomes conformance verification**:

1. **Before implementation begins**, the human reviews one complete, self-contained plan (`model.docent.json` + thin `plan.md`) containing:
   - the **full requirements trace tree** for the functionality being built,
   - the **architecture, patterns, contracts, and runtime flows** (C4 views + sequences + Design tour),
   - the **implementation plan** (waves, steps, non-diagram artifacts, gates + Plan tour), and
   - the **complete verification & evidence plan** — every unit test and E2E test to be created or updated, which Design Requirements (`DR`) each test traces to, a **readable step-by-step test script for every E2E test**, and the exact **evidence** each test must produce.
2. **At PR time**, if the human approved that plan, they should not have to re-audit every file from scratch. Instead, they review a concise, deterministic **Agent Plan Conformance Report** that proves:
   - shipped code, tags, and architecture match the approved model (with any deviations explicitly listed and classified),
   - canonical/staged requirements were updated and legally traced, and
   - **the final shipped tests match the approved test plan** — including unit tests, E2E test scripts, DR traceability, passing gate results, and proof artifacts.

---

## 2. The Requirement Stack (`UN → UC → FR → DR → Test`)

`engineering-agents` continues to support multiple repo-specific requirement hooks so lightweight repositories are never burdened by ceremony they do not need. At the same time, the **recommended high-assurance stack** — well-suited to regulated or high-integrity systems — is the 5-layer trace chain:

```
User Need (UN)           Domain objective a user is trying to achieve, independent of the product
  └─► Use Case (UC)      Product objective supporting that User Need
        └─► Functional Requirement (FR)   Product functionality required to meet the Use Case
              └─► Design Requirement (DR) Implementation requirement fulfilling the FR
                    └─► Test (Unit / Integration / E2E / TC)  Verification proving the DR is met
```

### Traceability invariants
- **Upward completeness:** Every new or updated `DR` in a plan traces upward through its `FR → UC → UN` ancestry (existing ancestors appear in the plan as reused context so the reviewer always sees *why* the `DR` exists). Multi-parent links are supported where one `FR` serves multiple `UC`s or one `DR` fulfills multiple `FR`s.
- **Legal test tracing:** Verification traces to testable requirements (`DR`, or when configured `UC`/`UN`) — **never directly to `FR`**. An `FR` is satisfied by `DR`s; tests prove `DR`s.
- **No unverified `DR`s:** Before a plan is approved, every active `DR` in scope has at least one implementing design element and at least one planned verification test (unit, integration, E2E, or manual).
- **Repo-agnostic mechanics:** The hierarchy (`allowedParents`) and testability (`verifiable`) are declared in the repository's profile (`profile.docent.json`) and hydrated/checked via pluggable repo hooks — never hardcoded into `docent` or forced on repos that use a simpler requirement taxonomy.

---

## 3. What a Complete Plan Must Show Before Approval

When `scope` presents a plan for human approval in `docent`, the human should be able to inspect and leave inline review comments on **four linked views** of the same model:

| Surface | What the human reviews | Key questions answered |
|---|---|---|
| **1. Requirements Trace Tree** | Full `UN → UC → FR → DR → Elements + Tests` hierarchy for the feature (reused ancestors + staged additions/edits/retirements) | *Why are we building this? Do all new DRs trace cleanly to a real UN/UC/FR? Is any DR missing an element or a test?* |
| **2. Design Tour (`#tour=review`)** | C4 views, catalog patterns, bespoke/proposed patterns, contracts, enforcement, and animated `sequences[]` | *Is the architecture sound, minimal, and faithful to the pattern catalog?* |
| **3. Plan Tour (`#tour=plan`)** | Topological execution waves, cumulative build-up over the C4 canvas, parallel siblings, non-diagram `artifacts[]`, and verification `gates[]` | *Is the build order sane? Are all migrations, configs, docs, and catalog files accounted for?* |
| **4. Verification & Evidence Plan** | Every **unit test** and **E2E test** (`added` / `modified` / `reused`), its exact `DR` traces, expected `testNames` / workflow IDs, expected **evidence** (logs, `.webm` video, screenshots), and for every **E2E test**, a **numbered human-readable test script** (`preconditions` + `action → expect` steps) | *If these exact tests are written and pass, do I trust that the feature works end-to-end and won't regress?* |

### Why E2E test scripts belong in the plan
- Writing E2E scripts as readable behavioral steps (`action` + `expect`) in the plan lets the human catch missing edge cases, weak assertions, or wrong user flows **before implementation starts** — when changing a test costs seconds instead of a full build-and-fix cycle.
- Behavioral steps avoid brittle coupling to DOM selectors or workflow JSON boilerplate while still being specific enough for a fresh reviewer to audit **script fidelity** against the shipped E2E workflow/spec.

### Approval Gate
A plan is ready for `Approved: <date> <commit>` only when:
1. `docent validate --strict` passes (`0 errors, 0 warnings`, including hierarchy, legal test tracing, `plan-coverage`, `test-coverage`, and `tour-coverage`),
2. `docent comments <model> --fail-on-open` passes (`0 open` review comments), and
3. Any configured repo requirement hook validates the staged requirement delta cleanly.

---

## 4. What the PR Conformance Report Must Prove

Once `run-plan` finishes building and verifying an approved plan, the PR body opens with a standardized **Plan Conformance Report** signed off by the fresh `reviewer` on the final commit:

1. **Overall Verdict:** `CONFORMS TO APPROVED PLAN (<approved-sha>)` or `DEVIATIONS REQUIRE REVIEW`.
2. **Architecture & Pattern Conformance:**
   - `model-check code`: every changed element matches its change state, `@pattern` tags agree, unaccounted lines are reviewed.
   - `model-check approved`: zero unrecorded structural deviations; any approved/minor deviations listed cleanly.
3. **Requirements Tree & Store Sync:**
   - Table of every `added` / `modified` / `retired` requirement in the approved tree, confirming staged/canonical requirement files were persisted and the repo's trace validator passed.
4. **Approved Test Plan vs. Shipped Tests (Centerpiece):**
   - **Unit & Integration Tests:** Every approved test mapped to shipped `spec` + `testNames[]` + traced `DR`s + `PASS` status (any extra tests added during implementation flagged explicitly).
   - **E2E Tests:** Every approved E2E test mapped to shipped workflow/spec + traced `DR`s + **Script Fidelity Verdict** (fresh reviewer verifies shipped steps perform every approved behavioral step & assertion without shortcuts, mocks, or loosened waits) + `PASS` + linked proof evidence (e.g. `.webm` video, log).
   - **Immutability guard:** Dropping an approved test, removing a `DR` trace, downgrading a test layer (e.g. `e2e` → `unit`), dropping required evidence, or materially weakening an E2E script triggers **Re-approval**, never silent drift.
5. **Gates & Review Hygiene:**
   - Final `plan.gates[]` pass table on `HEAD^{tree}`.
   - `docent comments --fail-on-open` = `0 open`.

---

## 5. Principles & Guardrails

- **Keep `docent` process-agnostic:** `docent` understands generic requirement hierarchies, test scripts, and structured CLI manifests; it never hardcodes `engineering-agents`, any external requirements tracker, or any repository's directory layout.
- **Keep hooks pluggable:** Repos without a formal `UN → UC → FR → DR` tree continue using lightweight flat requirements and existing repo hooks without friction.
- **Mechanical checks first, LLM judgment where semantic:** File/test existence, trace tags, model diffs, and gate runs are verified mechanically (`docent` + `model-check.mjs` + repo validators); the fresh `reviewer` focuses its judgment on behavioral E2E script fidelity, deviation legitimacy, and code quality.
- **Single source of truth:** Nothing is duplicated between `model.docent.json` and `plan.md`. `plan.md` stays short (goal, design rationale, rejected alternatives, budget/autonomy, `Approved:` / `Re-approved:` lines).

---

## 6. Expected Refinement Areas

As we pilot this workflow on real multi-repo features, we expect to iterate on:
- How large ancestor trees (`UN → UC → FR → DR`) should be scoped/collapsed in the `docent` viewer so complex features stay scannable.
- How tightly `testNames[]` should bind to test frameworks across languages (Vitest, Playwright, Rust `#[test]`, pytest, declarative JSON workflow runners).
- Whether staged requirement files in consumer repositories should be generated directly from `docent requirements --changes --json` or validated bidirectionally against hand-authored markdown.
- How PR Conformance Reports scale across multi-submodule PR sets (e.g. one rolled-up report in the root PR plus scoped slices in each submodule PR).
