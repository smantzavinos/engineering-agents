# ADR 0014: Offer the sequence-doc requirements layout and tie plans to requirement evidence

Status: Accepted

Date: 2026-12-03

Requirement refs: FR-004, FR-009, FR-010

## Context

`docs/references/requirements.md` (shipped to `assess-repo`) offered one Markdown
layout: a single `docs/requirements.md` whose requirements are a list of IDs. It
said nothing about what proves a requirement, so a plan could cite `FR-004` and
still ship no test that owns it. The Frontier skills (`scope`, `plan`, `review`,
`test-quality`) never mentioned product requirements: a plan's Goal, Changes
outside the model and Tests had no place for the requirement IDs it satisfies or
the requirement documents it edits, and a reviewer had no rule for their absence.

The source of the pattern is `laminar-logic-systems/full-book` (items #56 and
#57). Its `docs/requirements/sequences/UC-04_owner_takeover.md` carries a
numbered **Invariants asserted** list, each entry citing its FRs;
`e2e/workflows/uc04-*.strict.spec.ts` asserts those invariants end to end, and
the same spec records the demo the operator watches, hosted on a private bucket
behind app authentication. Its `traceability.md` is one row per use case with a
header saying it is an index, not a coverage claim; item #57 adds a generated
coverage report for what the suite exercises. The review thread (2026-12-03)
asked for this to be offered to other repositories as a reference, not a
prescription.

Constraints found on the way: `assess-repo`'s `SKILL.md` must fit one
Antigravity read (ADR 0013), so detail goes in the reference and the skill gains
one option and a few checklist rows; `templates/AGENTS.md` forbids inventing
use-case content in starter files, so the scaffold ships placeholders only; and
this repository's own requirements are contracts, not user-facing flows, so it
keeps the single file and serves as the reference's example of that choice.

The model-backed pipeline could not author this change: this repository names no
pattern-catalog path file or `c4ish` profile, so `model-check` cannot run here.
The owner approved the design directly (thread 2026-12-03, choosing the
direct-PR route) and the catalog onboarding stays in `TASK-0011`.

## Decision

1. `docs/references/requirements.md` gains a **Sequence-Doc Reference
   Implementation**: the folder skeleton (`docs/requirements/` with `README.md`,
   `requirements.md`, `sequences/`, `traceability.md`), a sequence-document
   template whose numbered invariants cite FRs and never renumber, README
   conventions (the citation chain `FR → UC › invariant → test and assertion`,
   an approval-status header, retire rules, a **Not verified** list), evidence
   tiers per use case (contract tests → one E2E workflow spec per use case → an
   optional demo recorded from that spec → an optional coverage report), a
   hosting options table for recordings (private object storage with app
   authentication, Release assets, Pages, LFS) with their caveats, and a refresh
   policy that never commits recordings to the repository. The lifecycle and
   traceability sections name the Frontier artifacts and say a one-row-per-use
   case index is a discovery aid, not a coverage claim. The ID scheme is a
   parameter: flat `FR-001` and use-case-scoped `FR-4.1` are both valid, and a
   zero-padded file name is an alias of its ID.
2. `assess-repo` offers the layout by posture as **Option A2** with a when-rule
   (user-facing workflows and an E2E suite → sequence documents; tooling,
   infrastructure or process repository, or user-facing workflows without a
   suite yet → single file; no durable product expectations → none), ships a placeholder scaffold in
   `templates/requirements-sequence-docs/`, and reports sequence documents,
   workflow specs and demo evidence as posture-conditional rows. Hardcoded
   three-digit IDs give way to the scheme the requirements file documents.
3. The Frontier skills carry one hook each. `plan` requires a **Requirement
   refs** line when the repository maintains requirements and the plan touches a
   use case, lists each requirement document it edits under Changes outside the
   model, and extends the use case's existing workflow spec. `review` treats a
   missing **Requirement refs** line as a major (`scope`) in that case and a
   minor otherwise, and a requirement document edited without being listed as a
   major on any requirements-maintaining repository, because it is an
   unapproved canonical edit. In code mode it checks that the listed requirement documents changed as approved, each new or changed invariant is asserted by the use case's workflow spec, and that workflow spec ran.
   `test-quality` lets a requirement invariant be the contract a test names.
   `scope` accepts a use case or sequence document as documented scope.
   `docs/frontier-pipeline.md` and `docs/plan-directory-structure.md` carry the
   same mapping; the sequential artifact table stays as a historical note.
4. The plan directory's `findings/` directory, which `work-item` already
   writes for an analysis spike, is the evidence home for every plan: optional,
   one file per topic and named for what it holds (what was read or measured,
   links to the sources; distilled, not raw; no design, no approval line).
   `plan.md` names the files that matter, so the plan, the review and the
   build each load only what they need. The directory is documented beside the
   Frontier plan layout. An earlier draft of this change proposed one
   companion file in its place; the owner chose the directory.
5. `docs/references/standard-test-levels.md` and its identical `assess-repo`
   copy say the E2E level is organized one workflow spec per use case when
   requirements exist, and that recording modes stay out of pull-request CI.

## Consequences

- A downstream repository with user-facing workflows gets, from `assess-repo`, a
  layout in which every use-case path ends in an invariant a test asserts. A
  tooling repository is not pushed into it.
- A plan on a requirements-maintaining repository that touches a use case cannot
  pass review without saying which requirements it satisfies; on a repository
  without requirements the line is optional and its absence is a minor. A
  requirement document edited but not listed is a major on any
  requirements-maintaining repository.
- Hosting recordings is a documented choice, not a prescription: the reference
  states each option's caveats (GitHub Pages is unavailable for private
  repositories on a Free organization; github.com strips `<video>` for
  LFS-backed files) and leaves the choice to the repository.
- `tests/specs/skill-content-spec.sh` asserts the hooks in `plan`, `review`,
  `test-quality`, `scope` and `assess-repo`; `tests/specs/repo-readiness-docs-spec.sh`
  asserts this ADR, the reference section and the scaffold.
- Requirement documents stay hand-maintained. A generated coverage report is
  recommended where tooling exists and is left to the repository; no generator
  is added here.
- The catalog onboarding that would let this repository run model-backed plans
  itself stays in `TASK-0011`.
