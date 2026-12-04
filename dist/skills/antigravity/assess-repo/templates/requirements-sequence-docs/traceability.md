# Requirements Traceability

An index of where to look for each use case: its sequence document with the invariants, the end-to-end workflow spec that walks it, and the contract tests that pin its logic. **This is a discovery aid, not a claim of complete coverage.** Tests point up to the invariants they assert; this table does not record every assertion. Invariants with no verifying test are listed in `README.md` under Not verified.

| Use case | Sequence document | Invariants | E2E workflow spec | Contract tests |
|----------|-------------------|------------|-------------------|----------------|
| UC-<n> | `sequences/UC-<nn>_<slug>.md` | <count, or "1–6"> | `<e2e/workflows/uc<nn>-<slug>.spec.ts>` | `<test files or directories>` |

## Coverage report

<Optional: link to the generated report, for example which exported operations the end-to-end suite exercises, and when it is refreshed. Leave the section out when the repo has no such tooling.>
