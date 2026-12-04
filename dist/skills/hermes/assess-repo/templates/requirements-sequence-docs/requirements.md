# Requirements

This file is the canonical source for the repo's current accepted requirements. The rules for citing, approving, and retiring them are in `README.md`; each use case's flow and invariants live in `sequences/`.

## Actors / Personas

| ID | Persona | Goal |
|----|---------|------|
| ACT-<n> | <persona> | <what they need from the system> |

## Use Cases

| ID | Actor | Use case | Sequence document |
|----|-------|----------|-------------------|
| UC-<n> | ACT-<n> | <goal the actor needs to accomplish> | `sequences/UC-<nn>_<slug>.md` |

## Functional Requirements

### FR-<n> — <title>

- Type: functional
- Use case: UC-<n>
- Source: <human-request | decision | issue>

<The behavior or capability the system must provide. Scope the ID per use case (`FR-4.1`) when every FR belongs to one use case; otherwise keep it flat (`FR-001`).>

## Non-Functional Requirements

### NFR-<nnn> — <title>

- Type: non-functional
- Scope: <global | UC-<n>>
- Source: <source>

<The quality constraint.>

## Operational Requirements

### OPR-<nnn> — <title>

- Type: operational
- Scope: <global | UC-<n>>
- Source: <source>

<The deployment, observability, migration, or operating constraint.>
