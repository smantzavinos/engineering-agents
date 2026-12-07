# Requirements Handling

This reference defines the process-level contract for requirements handling. It defines **what** repos should expose; each repo defines **how** requirements are stored, queried, updated, and referenced.

The model mirrors task tracking: the process defines common concepts and required hooks, while a repo maps them to Markdown, a requirements CLI, a tracker, generated reports, or another durable system.

---

## Core Boundary

Requirements describe durable product/system expectations. Plans describe temporary implementation work to satisfy, verify, or change those expectations.

```text
requirements      = durable expectations
plan.md           = current work: design, steps, and the requirement edits it will apply
model.docent.json  = the design diagram under change (repos with a pattern catalog)
tests             = verification evidence
backlog           = future work intake
```

Tests are verification evidence. Requirements live in the repo's canonical requirements system. Tests may cite the requirements they verify, but tests are not the default source of durable product/system intent.

Canonical requirements docs should normally describe the repo's **current accepted requirements**. Draft, unclear, or proposed requirement changes should live in planning artifacts until approved and applied.

---

## Conceptual Structure

Use this as the recommended conceptual model, while allowing repos to flatten or adapt it. Functional requirements sit alongside workflows under a use case; they are not children of workflows.

```text
Actor / Persona
  → Use Case
    → Workflow / Scenario(s)
    → Functional Requirement(s)

Cross-cutting:
  → Non-Functional Requirement(s)
  → Operational Requirement(s)
```

Definitions:

- **Actor / Persona** — a human, system, operator, admin, service, or external integration that interacts with or depends on the repo's output.
- **Use Case** — a goal an actor needs to accomplish.
- **Workflow / Scenario** — a concrete path through a use case, including mainline and important alternate/error flows.
- **Functional Requirement** — behavior or capability the system must provide for a use case. Workflows may exercise or demonstrate these requirements, but do not own them hierarchically.
- **Non-Functional Requirement** — quality constraints such as performance, reliability, security, accessibility, compatibility, maintainability, privacy, or usability.
- **Operational Requirement** — deployment, observability, migration, backup/restore, support, runbook, safety, or operating constraints.

---

## Required Repo Hooks

Every repo using requirements with this process should document the following hooks in `AGENTS.md`, a requirements doc, or equivalent repo guidance.

| Hook | Required question answered |
|------|----------------------------|
| Requirements store | Where do current durable requirements live? |
| Actor/persona definitions | Where are users, operators, systems, and integrations defined? |
| Use case definitions | Where are user/system goals defined? |
| Workflow/scenario definitions | Where are concrete flows and alternate/error paths defined? |
| Functional requirements | Where are required behaviors/capabilities defined? |
| Non-functional requirements | Where are quality constraints defined? |
| Operational requirements | Where are deployment/operations constraints defined? |
| Stable IDs | How are requirement-related IDs assigned or discovered? |
| Reference format | How should plans, reviews, commits, and summaries cite requirement IDs? |
| Test citation format | How should tests cite the requirement IDs they verify? |
| Traceability rules | Which links are manually maintained, and in which direction? |
| Apply approved requirement changes | How does execution update canonical requirements after approval? |
| Retire/change requirements | How are current requirements removed, replaced, or materially changed? |
| Validation/query commands | What read-only commands or reports exist, if any? |
| Approval policy | Which requirement changes require human approval before editing canonical requirements? |
| Tool/auth/fallback | What tool access is required, which operations mutate state, and what should agents do if the tool is unavailable? |

Repos may implement these hooks with files, issue trackers, CLIs, generated indexes, project docs, or another durable system.

---

## Minimum Contract

Keep the minimum contract lightweight.

### Requirement objects

Each durable requirement should have:

| Concept | Purpose |
|---------|---------|
| Stable ID | Allows plans, tests, reviews, commits, and search to reference the requirement |
| Title or summary | Human-readable requirement name |
| Requirement text | The actual durable expectation |
| Type | Functional, non-functional, or operational |
| Source or rationale | Why this requirement exists, if known |
| Trace context | The use case, workflow, area, or global scope it belongs to |

A status field is **not required** for the default process. By default, canonical requirements docs represent current accepted requirements. Draft/proposed/unclear changes live in planning artifacts until they are approved and applied.

### Related objects

Actors/personas, use cases, and workflows/scenarios should have stable IDs when other artifacts reference them. Small repos may use stable headings; larger repos may use system-assigned IDs.

Recommended ID prefixes:

```text
ACT-001   actor/persona
UC-001    use case
WF-001    workflow/scenario
FR-001    functional requirement
NFR-001   non-functional requirement
OPR-001   operational requirement
```

Repos may use slug IDs instead:

```text
UC-config-authoring
FR-config-membership-editing
NFR-local-first-data
OPR-monthly-close-status
```

Document whichever ID scheme the repo uses.

A use-case-scoped scheme works when every functional requirement belongs to one use case:

```text
UC-4      use case
FR-4.1    first functional requirement scoped under UC-4
NFR-001   global constraints keep a flat prefix
```

Choose one spelling per prefix and keep it. File names may zero-pad (`UC-04_owner_takeover.md`); treat `UC-04` as an alias of `UC-4`, not a second ID.

---

## Requirement Changes in the Planning Lifecycle

Proposed requirement changes move through the plan artifacts before they become canonical. The artifact names below are the Frontier Pipeline's (`docs/frontier-pipeline.md`, ADR 0012); the sequential `brief.md`, `approach.md`, `worklog.md`, and `code_review.md` artifacts are retired.

### Scope

The input to `scope` (a prototype and its `PROTOTYPE.md`, or a documented scope such as a backlog item, issue, spec, or conversation) identifies requirement context and gaps. It may cite existing requirements and record questions, but does not edit canonical requirements.

```md
## Requirement Context

Relevant existing requirements:
- UC-004
- FR-4.1, FR-4.3
- NFR-002

Requirement questions:
- Is this behavior intended for all users or only admins?
- Does this change a UC-004 failure path?
```

A repo with sequence documents may start from the use case itself: the sequence doc is the documented scope, and its failure paths and unverified invariants are the plan's raw material.

### Plan / `plan.md`

The plan records which requirements it satisfies or changes and which requirement documents it edits. **Requirement refs** are a required line when the repo maintains requirements and the plan touches a use case; otherwise their absence is a minor. Draft requirement text goes under **Changes outside the model**, one list item per document, so the human approves it with the plan and the reviewer can check it was applied.

```md
## Goal
Deliver owner takeover for businesses whose operator left.
**Requirement refs:** UC-04, FR-4.1–FR-4.6, NFR-002

## Changes outside the model
- `docs/requirements/sequences/UC-04_owner_takeover.md` — add the revoked-invitation failure path and invariant 7.
- `docs/requirements/traceability.md` — point UC-04 at its workflow spec.
```

A plan may keep its evidence in a `findings/` directory beside `plan.md`, one file per topic and named for what it holds: what was read, what a probe measured, and links to the source documents. It supports the Goal and Context; it is not a design and carries no approval line.

### Review / `review.md`

In plan mode the reviewer checks that the refs are present and that every requirement document the plan will edit is listed under Changes outside the model. A plan that touches a use case without its refs is a major on a repo that maintains requirements, and a minor elsewhere. A requirement document edited but not listed is a major on any requirements-maintaining repo: it is an unapproved canonical edit. In code mode the reviewer checks that the listed requirement documents changed as approved, each new or changed invariant is asserted by the use case's workflow spec, and that workflow spec ran.

### Build and pull request

The implementer applies the approved edits in the change that needs them and records the changed IDs in the pull request. A requirement change that was not approved with the plan goes back to the human (see Agent Behavior).

## Traceability Expectations

Prefer manual links that flow in one direction and generated reverse links when tooling exists. Avoid requiring hand-maintained bidirectional trace links because they drift.

### Recommended manual trace direction

- Use cases reference their actor/persona.
- Workflows reference their use case.
- Functional requirements reference their use case and may reference related workflows.
- Non-functional and operational requirements reference their scope: global, area, use case, or workflow.
- Scopes, plans, reviews, and commits cite requirement IDs when relevant.
- Tests cite the requirements they verify.

Requirements should not be required to list every test that verifies them. Let tests point up to requirements; let tools aggregate reverse test coverage when the repo has tooling.

### Traceability index versus coverage claim

A hand-maintained one-row-per-use-case index (`traceability.md`) is acceptable as a **discovery aid**: it tells a reader which invariant list, workflow spec, and contract tests to open for a use case. It is not a coverage claim. Say so in its header, keep it coarse, and never let it grow into a per-assertion reverse map. When the repo has tooling, prefer a generated report (for example, which exported operations the end-to-end suite exercises) and let the index point at it.

### Example traces

Requirement doc:

```md
### FR-004 — Credit-card payments are excluded from expense totals

- Type: functional
- Use case: UC-004
- Related workflows: WF-003
- Source: human-request

Credit-card payment transfers must not be counted as business expenses in P&L reports.
```

Test file:

```python
# Requirement: FR-004
def test_credit_card_payments_excluded_from_expense_totals():
    ...
```

Plan task:

```md
**Requirement refs:** FR-004, OPR-002
```

---

## Agent Behavior

### Do not silently invent requirements

Agents may cite existing requirements and propose new or changed requirements, but must not silently convert implementation details into durable requirements.

If implementation reveals a missing, unclear, or conflicting requirement:

1. If it affects current-plan correctness, safety, scope, or verification: stop and ask whether to update the plan, change the requirement, or adjust scope.
2. If it is useful but non-blocking: capture it as a proposed requirement change in the appropriate planning artifact or as a backlog item according to repo policy.
3. If canonical requirements must change: apply only approved changes using the repo's documented mechanism.

### Tests are evidence

Tests should reference requirement IDs when the repo maintains requirements traceability. Tests should not be the only durable record of product/system intent.

---

## Repo Requirements Documentation Pattern

Repos should keep root `AGENTS.md` concise and route agents to a detailed requirements document.

### Root AGENTS.md blurb

```md
## Requirements

Requirements system: <Markdown | requirements CLI | tracker | generated docs | none>
Details: `<path/to/requirements-doc.md>`

Rules:
- Current durable requirements live in `<location/system>`.
- Requirement IDs use `<FR-001 | FR-slug | system assigned IDs>`.
- Tests cite requirements they verify; requirements do not need to list tests manually.
- Draft requirement changes live in plan artifacts until approved and applied.
- Durable requirement changes require human approval unless explicitly delegated.
```

### Detailed repo doc skeleton

```md
# Requirements Handling

## System

This repo uses <system> as the canonical requirements store.

## Required Operations

| Operation | How to do it |
|-----------|--------------|
| Find current requirements | <file/command> |
| List actors/personas | <file/command> |
| List use cases | <file/command> |
| List workflows/scenarios | <file/command> |
| List functional requirements | <file/command> |
| List non-functional requirements | <file/command> |
| List operational requirements | <file/command> |
| Assign/discover ID | <rule/command> |
| Cite requirement | <format> |
| Apply approved requirement change | <edit procedure/command> |
| Retire or replace requirement | <edit procedure/command> |
| Validate/query requirements | <optional commands> |
| Approval policy | <when to ask before editing> |

## Traceability Rules

- <manual link direction and required references>
- <test-to-requirement citation format>
- <plan/review citation expectations>
```

The operations table is the most important part: it gives agents a stable contract regardless of the backing system.

---

## Simple Markdown Reference Implementation

For small repos, the recommended lightweight implementation is a single canonical file:

```text
docs/requirements.md
```

The file describes current accepted requirements. Proposed or unclear requirement changes live in planning artifacts until approved and applied.

### Root AGENTS.md blurb

```md
## Requirements

Requirements system: Markdown
Details: `docs/requirements.md`

Rules:
- Durable current requirements live in `docs/requirements.md`.
- IDs use `ACT-001`, `UC-001`, `WF-001`, `FR-001`, `NFR-001`, and `OPR-001`.
- Tests cite the requirements they verify.
- Draft requirement changes live in `plan.md` under Changes outside the model until approved.
- Canonical requirement edits require human approval unless explicitly delegated.
```

### `docs/requirements.md` skeleton

```md
# Requirements

## System

This file is the canonical source for current accepted requirements.

## Required Operations

| Operation | How to do it |
|-----------|--------------|
| Find current requirements | Read this file |
| List actors/personas | Read `## Actors / Personas` |
| List use cases | Read `## Use Cases` |
| List workflows/scenarios | Read `## Workflows / Scenarios` |
| List functional requirements | Read `## Functional Requirements` |
| List non-functional requirements | Read `## Non-Functional Requirements` |
| List operational requirements | Read `## Operational Requirements` |
| Assign ID | Find highest existing prefix and use next number |
| Cite requirement | Use IDs such as `FR-001`, `NFR-002`, `OPR-003` |
| Apply approved requirement change | Edit this file as part of the approved plan task |
| Retire or replace requirement | Remove/replace the current requirement; record rationale in the approving plan |
| Validate/query requirements | Use `rg` for IDs and references |
| Approval policy | Ask before editing canonical requirements unless explicitly delegated |

## Actors / Personas

| ID | Persona | Goal |
|----|---------|------|
| ACT-001 | Maintainer | Safely change and validate the system |

## Use Cases

| ID | Actor | Use Case |
|----|-------|----------|
| UC-001 | ACT-001 | Validate configuration changes before applying them |

## Workflows / Scenarios

### WF-001 — Run fast validation before applying changes

- Use case: UC-001
- Actor: ACT-001

Steps:
1. Edit configuration.
2. Run fast validation.
3. Review failures.
4. Apply only after validation passes.

## Functional Requirements

### FR-001 — Fast validation command exists

- Type: functional
- Use case: UC-001
- Related workflows: WF-001
- Source: human-request

The repo must provide a documented fast validation command for common local changes.

## Non-Functional Requirements

### NFR-001 — Fast validation remains quick

- Type: non-functional
- Scope: UC-001
- Source: human-request

Fast validation should complete within the repo-defined target time.

## Operational Requirements

### OPR-001 — Apply commands are explicit

- Type: operational
- Scope: global
- Source: human-request

Commands that mutate user/system state must be documented separately from read-only validation commands.
```

### ID assignment

Use normal repo search to find existing IDs:

```bash
rg "(ACT|UC|WF|FR|NFR|OPR)-[0-9]{3}" docs/requirements.md
```

Then choose the next unused number for the relevant prefix. If there is ambiguity or concurrent editing risk, ask before assigning an ID.

### Compact table variant

Very small repos may keep requirements in tables, similar to:

```md
## Functional Requirements

| ID | Requirement | Scope |
|----|-------------|-------|
| FR-001 | Canonical ledger data is stored in CSV. | UC-001 |
| FR-002 | Imported transactions preserve source IDs for dedupe. | UC-001 |
```

When a table row becomes too terse to drive implementation or review, expand it into a headed item. When the repo has user-facing workflows and an end-to-end suite, use the sequence-doc layout below instead.

---

## Sequence-Doc Reference Implementation

Use this layout when the repo has **user-facing workflows and an end-to-end suite**: each use case gets a sequence document whose numbered invariants are what the tests assert. `assess-repo` offers the layout by posture; this repo, a process repo whose requirements are contracts rather than flows, keeps the single file.

| Repo posture | Layout |
|--------------|--------|
| User-facing workflows and an end-to-end suite | Sequence-doc layout (this section) |
| Tooling, infrastructure, or process repo; or user-facing workflows not yet under an E2E suite (revisit when the suite lands) | Single file (Simple Markdown Reference Implementation) |
| Requirements managed by a CLI or tracker | CLI-Backed Reference Implementation |
| No durable product expectations | None; say so in `AGENTS.md` |

### Folder skeleton

```text
docs/requirements/
├── README.md          rules: citation chain, approval status, retire/change, ID spelling
├── requirements.md    actors, use cases, functional, non-functional, and operational requirements
├── sequences/
│   └── UC-04_owner_takeover.md
├── traceability.md    one row per use case: invariants, workflow spec, contract tests
└── pages/             optional rendered docs; generated, never edited
```

`sequences/` may be called `workflows/` or `use-cases/`; keep one name. The zero-padded file name is an alias of the use case ID, not a second ID.

### Root AGENTS.md blurb

```md
## Requirements

Requirements system: Markdown, sequence-doc layout
Details: `docs/requirements/README.md`

Rules:
- Current requirements live in `docs/requirements/requirements.md`; each use case's flow and invariants live in `docs/requirements/sequences/`.
- IDs use the scheme in the README (`UC-4`, `FR-4.1`); cite the spelling the requirements file uses.
- Tests cite the invariant they assert; requirements do not list tests.
- Draft requirement changes live in `plan.md` under Changes outside the model until approved.
- Durable requirement changes require human approval unless explicitly delegated.
```

### Sequence document

````md
# UC-04 — Owner takeover

**Status:** approved <date> | proposed | imported reference, not approved as a specification
**Serves:** UN-2, UN-5 · **FRs:** FR-4.1–FR-4.6
**Source:** <the decision, issue, or conversation that produced it>

## Participants
- **Owner** — the actor taking over
- **System** — the product
- **Provider** — an external integration, if any

## Happy path

```mermaid
sequenceDiagram
  autonumber
  actor Owner
  participant System
  Owner->>System: Accept the invitation
  System-->>Owner: Confirmation and the business dashboard
```

## Failure paths
- **Invitation expired:** Owner sees the expired state; System offers a new invitation.
- **Already claimed:** System refuses the second takeover and notifies the first owner.

## Invariants asserted
1. Only the invited owner can complete takeover. (FR-4.1)
2. An invitation expires after 72 hours. (FR-4.3)

## Walkthrough
Poster: `pages/uc-04.png` · Recording: <link> · Recorded from `e2e/workflows/uc04-owner-takeover.strict.spec.ts`
````

Rules for the sequence documents:

- **Invariants are the test contract.** Number them once, never renumber, and cite the FRs each one protects. A retired invariant stays in place with a *Retired* note and the reason.
- **Every path ends in an invariant.** A failure path with no invariant is either untested or undescribed; say which.
- **`Serves` names what the use case is for.** Where the repo tracks user needs above use cases (`UN-2`, a goal in the user's words that several use cases serve), cite them; otherwise cite the actors.
- **State the approval status in the header.** An imported or proposed document is not a specification; a plan does not treat it as approved until the owner changes the header.
- **Retire explicitly.** When a use case is replaced, mark its sequence document with the date, the reason, and the replacement ID instead of deleting it.

### README conventions

The README carries the operations table from Repo Requirements Documentation Pattern plus the citation chain:

```text
FR-4.1  →  UC-04 › Invariants asserted › 1  →  e2e/workflows/uc04-owner-takeover.strict.spec.ts › "rejects a non-owner"
```

- A test cites the invariant it asserts, with a file and assertion name stable enough to grep.
- A plan cites the use case and the FRs it touches, so a reviewer can walk the chain with one search per link.
- List use cases and invariants with **no** verifying test under **Not verified** (`UC-07 invariant 3 — manual walkthrough only`) instead of implying coverage.
- Read-only validation: every use case has a sequence document, every numbered invariant cites an FR, every workflow spec cites its use case.

  ```bash
  rg -o '^\| UC-[0-9]+ \|' docs/requirements/requirements.md | sort -u   # use cases in the table
  ls docs/requirements/sequences/                                            # one sequence document per use case
  rg -n '^[0-9]+\. ' docs/requirements/sequences/ --glob '!*template*' | rg -v '\((FR|NFR|OPR)-[0-9.]+'   # invariants citing no requirement: expect no output
  rg -n 'UC-[0-9]+' e2e/workflows/                                           # every workflow spec cites its use case
  ```

### Evidence tiers per use case

| Tier | Artifact | Required when |
|------|----------|---------------|
| 1 | Contract or unit tests for invariants that are pure logic | Always |
| 2 | One end-to-end workflow spec per use case (`e2e/workflows/ucNN-*.spec.ts`) that walks the happy path and the failure paths and asserts each invariant | The use case is user-facing |
| 3 | A demo recording produced **from the tier-2 spec**, its steps as chapters | The owner needs to see the flow (review, handoff, onboarding) |
| 4 | A generated coverage report (which operations the suite exercises) | The suite is too large for a reviewer to hold |

Tier 3 is never a separate script: the same spec is the test and the demo, so a demo that plays is a test that passed. Recording modes (a `DEMO_VIDEO` flag, a capture lane) stay out of pull-request CI; they run on demand or on a schedule.

### Demos and hosting

Keep recordings out of the repository. They are evidence, not source: large, binary, and regenerable from the spec. Host them where the audience can watch them and state the choice in the README.

| Option | Inline playback | Access | Cost and caveats |
|--------|-----------------|--------|------------------|
| Private object storage with app-authenticated presigned URLs | Yes (`<video>`) | Whoever the app authorizes | Pennies per month; needs a bucket, an auth-gated route, and a CI role allowed to write |
| GitHub Release assets on a rolling release | No (download) | Organization members for private repos | Free; 2 GB per asset |
| GitHub Pages | Yes | Public only | Unavailable for private repos on a GitHub Free organization; use only when synthetic demos may be public |
| Git LFS in the repository | No (github.com strips `<video>`) | Repository readers | Counts against the storage and bandwidth quota on every refresh; click-to-download |

Refresh policy: record on demand and on a schedule; publish only when application or end-to-end sources changed (record the commit SHA in the manifest); never auto-commit recordings to the default branch; refresh poster images through a pull request. Demos use synthetic fixtures only: no customer data, tokens, or provider traffic.

## Workflow Documentation Pattern

For a product specified before its tests exist, a repo may split workflow documentation into an overview and a detailed companion file. A repo with an end-to-end suite prefers the sequence-doc layout above, where each path ends in an asserted invariant.

### Overview document structure

```md
# <Area> User Workflows

## Why this document exists
## Primary interaction model
## Workflow family
## Core concepts and naming
## Core rules

## Workflow 1 — <name>

### Goal
### Typical starting point
### Typical user intents
### High-level step flow
### Key questions the workflow should answer

## Surface model
## Relationship to other documents
## Open questions
```

### Details document step template

```md
## Step N — <name>

**Related use case:** UC-001
**Related requirements:** FR-001, NFR-002

**Primary surface:** <surface>
**Supporting surfaces:** <surfaces>

**Context the system should know:**
- ...

**Data visible to the user:**
- ...

**Actions that should be available:**
- ...

**Agent/chat actions that should be available:**
- ...

**Exact user action pattern:**
1. ...

**Result / exit condition:**
- ...
```

This pattern captures enough detail to drive implementation without making workflows children of functional requirements. Workflows and functional requirements remain siblings under a use case and link to each other by ID.

---

## CLI-Backed Reference Implementation

For repos with a requirements management tool or custom CLI, document exact commands. The process does not mandate a specific tool.

### Root AGENTS.md blurb

```md
## Requirements

Requirements system: `<req-system>`
Details: `docs/engineering/requirements.md`
CLI: `<req-cli>`

Rules:
- Read operations are safe.
- Mutating operations require human approval unless explicitly delegated.
- Run `<req-cli> check` after requirements edits.
- Tests cite requirements they verify.
```

### Required operations table

| Operation | Command |
|-----------|---------|
| List actors | `<req-cli> actors list` |
| Show actor | `<req-cli> actors show ACT-001` |
| List use cases | `<req-cli> use-cases list` |
| Show use case | `<req-cli> use-cases show UC-001` |
| List workflows | `<req-cli> workflows list --use-case UC-001` |
| Show workflow | `<req-cli> workflows show WF-001` |
| List requirements | `<req-cli> requirements list` |
| Show requirement | `<req-cli> requirements show FR-001` |
| Apply approved requirement change | `<req-cli> requirements update FR-001 ...` or documented edit procedure |
| Retire/replace requirement | `<req-cli> requirements replace FR-001 --by FR-009` or documented edit procedure |
| Link workflow to requirement | `<req-cli> links create WF-001 FR-001` |
| Link test/evidence | `<req-cli> evidence add FR-001 tests/foo_test.py::test_bar` |
| Validate graph | `<req-cli> check` |
| Show evidence gaps | `<req-cli> gaps` |
| Export report | `<req-cli> export --format markdown` |

If a repo expects agents to use a CLI, it must document exact command names, arguments, output formats, whether commands mutate durable requirements, and what approval is required before mutating commands run.

### Validation expectations

CLI-backed systems should consider validation checks inspired by requirements aggregation tools:

- duplicate IDs
- missing parent/context links
- tests referencing nonexistent requirements
- workflows without use cases
- functional requirements without use-case scope
- requirement IDs that are not referenced by any plan/test when the repo expects coverage
- deprecated/replaced IDs still referenced by active tests or plans, if the repo tracks history

Validation can start as warning-only during migration, then become stricter as the repo's requirements system matures.
