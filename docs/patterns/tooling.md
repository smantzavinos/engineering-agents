# Tooling patterns

Shared by every pattern in this area: a helper is a contract, not a scratch
script (`nix/AGENTS.md`). Its CLI surface, exit codes, ordering and output
shape are stated in one place and pinned by a spec, and it writes only where
it was told to.

## Choose by what the code is

| The code is | Pattern |
|---|---|
| a Node helper that Nix or a shell script calls, whose stdout a program reads | [`tooling/contract-helper`](#toolingcontract-helper) |
| a shell script with flags (`scripts/pi-dev.sh`, `scripts/check-updates.sh`) | not covered yet |
| a one-off analysis tool (`tools/*-trace.mjs`, `tools/process-sim.mjs`) | not covered yet |

## tooling/contract-helper

**What it is:** one Node file with a small fixed skeleton that turns its inputs
into one JSON document.
**What it goes through:** `parseArgs`, `readJson`, `ExitError` and one
`main().catch`.
**What it protects against:** undocumented exit codes, output that differs
between runs, a half-written report, a failure a caller cannot read.
**Status:** draft.

### Shape

![tooling/contract-helper: golden example drawn as reused, with what calls it and what checks it](diagrams/tooling--contract-helper.svg)

*Rendered from [`diagrams/tooling--contract-helper.c4ish.json`](diagrams/tooling--contract-helper.c4ish.json) with `c4ish render`; the SVG is generated, not edited by hand.*
The golden example is drawn as reused; the diagram adds nothing.

```js
// @pattern tooling/contract-helper                      // whole-file tag: the first comment after the shebang
class ExitError extends Error { /* message, exitCode */ }
function usage() { return 'usage: build-managed-package-install-state.mjs --declarations <path> --generated-at <iso-8601>'; }   // R2
function parseArgs(argv) { /* … */ throw new ExitError(`…Unknown argument: ${arg}`, 2); }                                        // R2
async function readJson(filePath, { exitCode, label }) { /* … */ throw new ExitError(`${label} does not exist: ${filePath}`, exitCode); }   // R3
const sorted = [...declarations.packages].sort((left, right) => leftId.localeCompare(rightId));                                // R4
process.stdout.write(`${JSON.stringify(result, null, 2)}\n`);                                                                 // R1
main().catch((error) => {                                                                                                    // R1
  if (error instanceof ExitError) { process.stderr.write(`${error.message}\n`); process.exit(error.exitCode); }
  process.stderr.write(`internal install-state helper failure: …\n`); process.exit(3);
});
```

Wrong, and why:

```js
try { /* … */ } catch (error) { console.error(error); process.exit(1); }   // one code for every failure: a caller cannot tell a usage error from a bad contract
items.sort((left, right) => left.createdAt - right.createdAt);              // the order depends on the input: two runs differ
```

**Golden example:** `nix/modules/pi/build-managed-package-install-state.mjs`.

### Requirements

| # | Requirement | Checked by |
|---|---|---|
| R1 | Exit vocabulary: 0 on success, 2 for a usage error or a missing input, 3 for a malformed contract or an internal failure. One JSON document on stdout; messages on stderr. | `tests/specs/managed-package-install-state-spec.sh` (`assert_exit`) |
| R2 | One `parseArgs`: an unknown flag or a missing required flag exits 2 before any work; a `usage()` names every flag. | the same spec |
| R3 | Every file is read through one `readJson(path, { exitCode, label })`: a missing or invalid file exits with that code and names the file. | the same spec |
| R4 | Deterministic output: every array is sorted with `localeCompare` on a stable key; time comes only from an explicit flag. | the same spec (sorted `sources` and `packageIds`) |
| R5 | Nix calls it with explicit paths and redirects stdout to a file; the helper writes nothing itself. | `tests/specs/flake-eval-spec.sh` (builds the derivation); the reviewer |

### Conventions

- **C1** The CLI surface and exit codes are listed in the helper table of
  `nix/AGENTS.md`.
- **C2** ESM, Node builtins only, two-space indent; `schemaVersion` is the
  first key of the output.
- **C3** Exit through `ExitError` only; no `process.exitCode` and no bare
  `process.exit` inside the functions.

### Tests a new one needs

A spec in `tests/specs/`, wired into `tests/run-tests.sh`, that pins the
three exit codes (R1–R3) and the output shape, and is listed in
`tests/README.md` and `docs/testing-strategy.md`. `flake-eval-spec.sh` builds
the derivation that calls it.

### In a plan model

- **Kind:** `component`.
- **Relationships:** `calls` from the Nix function or shell script that runs
  it; `writes` the JSON it produces (enforcement `our-code`: the spec).
- **Contract clause:** the exit codes and the top-level keys of the output.
- **Comes with:** `packaging/pure-config-helper`, when the caller is a Nix
  function; `verification/shell-spec`, for its spec.

## What this area does not cover yet

- The duplicated skeleton itself: `ExitError`, `usage`, `parseArgs` and
  `readJson` are copied from helper to helper. A shared module is a decision
  for the owner, not a pattern yet.
- Shell scripts with flags. Their usage errors exit 1 in `check-updates.sh`,
  2 in `pi-dev.sh` and 64 in `tools/measure-gate-cost.sh`; there is no
  convention to catalogue.
- The trace and simulation tools under `tools/`. They have no spec, and their
  exit codes diverge.
