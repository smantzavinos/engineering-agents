# Verification patterns

Shared by every pattern in this area: a test names what it verifies with
`Requirement: <ID>` only when a requirement covers its behaviour. It runs
offline. It is wired into `tests/run-tests.sh` and listed in `tests/README.md`
and `docs/testing-strategy.md`.

## Choose by what the code is

| The code is | Pattern |
|---|---|
| a `tests/specs/*.sh` that checks one contract | [`verification/shell-spec`](#verificationshell-spec) |
| a `tests/scripts/test_*.py` for one `scripts/*.py` | [`verification/script-unit-test`](#verificationscript-unit-test) |
| a `node:test` file for a tool (`tools/model-check.test.mjs`) | not covered yet |
| a test harness under `tests/scripts/` (`resource-snapshot.mjs`, `assert-contract.sh`) | not covered yet |
| an end-to-end workflow spec per use case | none exist: the use cases are contributor contracts |

## verification/shell-spec

**What it is:** a bash file under `tests/specs/` that checks one contract and
prints `PASS` and `FAIL` per assertion.
**What it goes through:** `tests/lib/common.sh` and the runner.
**What it protects against:** a silent skip, a swallowed failure, a test that
no mode runs.
**Status:** draft.

### Shape

![verification/shell-spec: golden example drawn as reused, with what calls it and what checks it](diagrams/verification--shell-spec.svg)

*Rendered from [`diagrams/verification--shell-spec.c4ish.json`](diagrams/verification--shell-spec.c4ish.json) with `c4ish render`; the SVG is generated, not edited by hand.*

```bash
#!/usr/bin/env bash
# @pattern verification/shell-spec                    # whole-file tag: the first comment after the shebang
set -euo pipefail                                      # R1
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"                  # R1
require_commands node >/dev/null                       # R2: exit 2 when a command is missing
REPO_ROOT="$(repo_root)"
node --test "$REPO_ROOT/tools/model-check.test.mjs"    # R3: one subject
printf 'PASS: model-check tests\n'                     # R3
```

Wrong, and why:

```bash
node --test tools/model-check.test.mjs || echo "warn"   # the failure is swallowed: the spec exits 0
```

**Golden example:** `tests/specs/model-check-spec.sh`.

### Requirements

| # | Requirement | Checked by |
|---|---|---|
| R1 | Starts with `set -euo pipefail`; sources `tests/lib/common.sh`; takes the repo root from `repo_root`. | the reviewer |
| R2 | Gates the environment with `require_commands` before any work. | the reviewer |
| R3 | One subject; prints `PASS` or `FAIL` per assertion; exits 1 on any failure and never swallows a non-zero status. | the reviewer |
| R4 | Listed in `tests/run-tests.sh`, `tests/README.md` and `docs/testing-strategy.md`. The runner fails a listed spec that is not executable. | the reviewer; the runner |
| R5 | Cites `Requirement: <ID>` for each requirement whose contract it asserts, and none when no requirement covers the subject. | `tests/specs/repo-readiness-docs-spec.sh` (every cited ID is defined) |

### Conventions

- **C1** `mktemp -d` with a `trap … EXIT` cleanup; nothing is written inside
  the repository.
- **C2** `assert_*` helpers print the file under test on failure.

### Tests a new one needs

Itself, in the three lists of R4.

### In a plan model

- **Kind:** `component`.
- **Relationships:** `calls` the code it verifies; the runner `calls` it.
- **Contract clause:** what the spec refuses, in one line.
- **Comes with:** any code pattern; every new definition adds its case here.

## verification/script-unit-test

**What it is:** a `unittest` file that loads one script from `scripts/` by
path and runs it against a fake.
**What it goes through:** `importlib`, `tests/scripts/fake_github.py` and a
temp directory.
**What it protects against:** the network in a test, state that leaks between
tests, a script that cannot run without its neighbours.
**Status:** draft.

### Shape

![verification/script-unit-test: golden example drawn as reused, with what calls it and what checks it](diagrams/verification--script-unit-test.svg)

*Rendered from [`diagrams/verification--script-unit-test.c4ish.json`](diagrams/verification--script-unit-test.c4ish.json) with `c4ish render`; the SVG is generated, not edited by hand.*

```python
# @pattern verification/script-unit-test              # whole-file tag: the first comment of the file
"""Unit tests for scripts/<name>.py; no network."""   # R1
import importlib.util, tempfile, unittest
from unittest import mock
SCRIPTS = pathlib.Path(__file__).resolve().parents[2] / "scripts"
def load(name, file):                                  # R2: by path, never `import scripts`
    spec = importlib.util.spec_from_file_location(name, SCRIPTS / file)
    return importlib.util.module_from_spec(spec)
class AdapterTests(unittest.TestCase):
    def setUp(self):                                   # R3: state in a temp dir
        self.tmp = tempfile.TemporaryDirectory(); self.addCleanup(self.tmp.cleanup)
    @mock.patch.object(gp, "gh", new=FakeBoard().gh)   # R4: every GitHub call replaced
    def test_field_write_guards(self): …
```

Wrong, and why:

```python
sys.path.insert(0, "/home/me/code/engineering-agents/scripts")   # an absolute path: it runs on one machine
subprocess.run(["gh", "issue", "list"])                           # the network inside a unit test
```

**Golden example:** `tests/scripts/test_gh_project.py`.

### Requirements

| # | Requirement | Checked by |
|---|---|---|
| R1 | One file per script, `tests/scripts/test_<script>.py`, `unittest` only. | the reviewer; the wrapper spec runs it |
| R2 | Loads the subject by path with `importlib.util.spec_from_file_location`; never by package import and never by an absolute path. | the reviewer |
| R3 | State lives in a `tempfile` directory cleaned up after each test; nothing is written to the repository or to `$HOME`. | the reviewer |
| R4 | No network: every `gh` and `graphql` call is replaced by `fake_github.FakeBoard` or a mock. | the reviewer |
| R5 | A wrapper spec runs it, and that spec is in `tests/run-tests.sh`. | the reviewer (a suite no spec runs is the defect this guards) |
| R6 | Cites `Requirement: <ID>` only where a requirement covers the behaviour. | `tests/specs/repo-readiness-docs-spec.sh` |

### Conventions

- **C1** A failing assertion prints the fake board's state.
- **C2** One test per behaviour, named for the behaviour
  (`test_up_next_needs_a_verified_reply`).

### Tests a new one needs

Itself, and a line for it in its script's wrapper spec.

### In a plan model

- **Kind:** `component`.
- **Relationships:** `calls` the script under test; names `fake_github.py`
  in `libraries`; the wrapper spec `calls` it.
- **Contract clause:** the behaviours listed by name.
- **Comes with:** `automation/gh-wrapper` and `automation/guarded-move`,
  which it exercises.

## What this area does not cover yet

- The `node:test` form: one tool has unit tests; a second would make it an
  entry.
- The harness scripts under `tests/scripts/`: each exists for one spec.
- One end-to-end workflow spec per use case, which the sequence-doc model
  offers for product flows. This repository's use cases are contributor
  contracts, so it has none (`docs/references/requirements.md`, the when
  rule).
