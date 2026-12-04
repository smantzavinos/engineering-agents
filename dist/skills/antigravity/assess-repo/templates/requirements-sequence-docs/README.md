# Requirements

Sequence-doc layout. This directory is the canonical source for the repo's current accepted requirements; each use case's flow and invariants live in `sequences/`.

**Choosing this layout:** the repo has user-facing workflows and an end-to-end suite. A tooling, infrastructure, or process repo keeps a single `docs/requirements.md`; a repo with no durable product expectations documents that in `AGENTS.md` instead.

## System

- **Posture:** this repo maintains requirements because <reason>.
- **Store:** `requirements.md` for actors, use cases, and requirements; `sequences/` for one document per use case; `traceability.md` as an index.
- **ID scheme:** <`ACT-001`, `UC-001`, `FR-001` flat | `UC-4`, `FR-4.1` scoped per use case>. Cite the spelling used in `requirements.md`. A zero-padded file name (`UC-04_<slug>.md`) is an alias of the ID, not a second ID.
- **Approval status:** every sequence document states `approved <date>`, `proposed`, or `imported reference, not approved as a specification` in its header. A plan does not treat a document as approved until the owner changes the header.

## Required Operations

| Operation | How to do it |
|-----------|--------------|
| Find current requirements | Read `requirements.md` |
| List actors/personas | Read `## Actors / Personas` in `requirements.md` |
| List use cases | Read `## Use Cases` in `requirements.md`; `ls sequences/` |
| Read a use case's flow and invariants | Open `sequences/<UC>_<slug>.md` |
| Assign ID | <find the highest existing ID for the prefix and use the next one, in the documented scheme> |
| Cite requirement | Use the ID in `plan.md` under **Requirement refs**, in `review.md`, commits, and the pull request |
| Cite requirement in tests | `Requirement: <FR ID>` plus the invariant, for example `UC-04 invariant 2` |
| Apply approved requirement change | Edit the document in the change the approved `plan.md` lists under Changes outside the model; record the changed IDs in the pull request |
| Retire or replace a use case | Mark its sequence document with the date, the reason, and the replacement ID; never renumber invariants |
| Validate/query | The read-only commands under Read-only validation |
| Approval policy | Ask before editing canonical requirements unless the approved plan delegates the listed edits |

## Traceability Rules

The citation chain runs one way, from requirement to evidence:

```text
FR-4.1  →  UC-04 › Invariants asserted › 1  →  e2e/workflows/uc04-<slug>.spec.ts › "<assertion name>"
```

- Invariants are the test contract. Number them once, never renumber, and cite the FRs each one protects. A retired invariant stays with a *Retired* note and the reason.
- Tests point up to the invariant they assert; requirements do not list tests.
- `traceability.md` is a discovery aid with one row per use case. It is not a coverage claim; its header says so.
- Every failure path ends in an invariant. A failure path with no invariant is either untested or undescribed; say which in the document.
- Invariants with no verifying test are listed under **Not verified** below, with the reason.

### Read-only validation

```bash
rg -o '^\| UC-[0-9]+ \|' requirements.md | sort -u   # use cases in the table
ls sequences/                                    # one sequence document per use case
rg -n '^[0-9]+\. ' sequences/ --glob '!*template*' | rg -v '\((FR|NFR|OPR)-[0-9.]+'   # invariants citing no requirement: expect no output
rg -n 'UC-[0-9]+' <e2e-workflows-dir>/            # every workflow spec cites its use case
```

## Not verified

- <`UC-N invariant M` — manual walkthrough only | no test yet>

## Demos

<Hosting choice and link.> Recordings are evidence, not source: they are recorded from the same workflow spec that tests the use case (its steps become the chapters), hosted outside the repository, and refreshed <on demand and on a schedule, only when application or end-to-end sources changed>. Recording modes stay out of pull-request CI. Demos use synthetic fixtures only.
