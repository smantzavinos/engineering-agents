# Automation patterns

Shared by every pattern in this area: scripts only, no LLM (each script's
docstring says so); one script, one job; state lives under the configured
state directory and is written atomically (a temp file, then `os.replace`);
a token is read in one place.

## Choose by what the code is

| The code is | Pattern |
|---|---|
| a script that runs `gh` | [`automation/gh-wrapper`](#automationgh-wrapper) |
| a script that changes a tracker field | [`automation/guarded-move`](#automationguarded-move) |
| a bot comment | not covered yet |
| the dispatch ledger (`dispatches.jsonl`) | not covered yet |
| `--dry` handling | not covered yet |

## automation/gh-wrapper

**What it is:** one function in a script through which every `gh` call goes.
**What it goes through:** the configured `gh` binary, with a timeout.
**What it protects against:** a second subprocess site, an unchecked exit,
JSON parsed in many places.
**Status:** draft.

### Shape

![automation/gh-wrapper: golden example drawn as reused, with what calls it and what checks it](diagrams/automation--gh-wrapper.svg)

*Rendered from [`diagrams/automation--gh-wrapper.c4ish.json`](diagrams/automation--gh-wrapper.c4ish.json) with `c4ish render`; the SVG is generated, not edited by hand.*

```python
#!/usr/bin/env python3
# @pattern automation/gh-wrapper                      # whole-file tag: the first comment after the shebang
def gh(config, *args):                                 # R1: the one wrapper
    proc = subprocess.run([config["gh_bin"], *args], capture_output=True, text=True, timeout=90)   # R2
    if proc.returncode != 0:
        raise RuntimeError(f"gh {' '.join(args)} failed: {proc.stderr.strip()}")
    return json.loads(proc.stdout) if "--json" in args else proc.stdout
def graphql(config, query, **variables):              # R4
    return json.loads(gh(config, "api", "graphql", "--slurp", …))
```

Wrong, and why:

```python
def comments_of(config, number):
    out = subprocess.run(["gh", "issue", "view", str(number)], capture_output=True, text=True).stdout   # a second gh site: no timeout, the exit is not checked
```

**Golden example:** `scripts/gh-project.py`.

### Requirements

| # | Requirement | Checked by |
|---|---|---|
| R1 | Exactly one wrapper; every `gh` call in the script goes through it, and nothing else in the script runs `gh`. | the reviewer (the `subprocess.run` sites in the diff); a rule is sketched in the findings |
| R2 | The wrapper uses a timeout, raises on a non-zero exit with stderr in the message, and parses the JSON once. | the reviewer |
| R3 | The binary comes from configuration (`GH_BIN`), resolved once. A token, when a script reads one, is read in one place. | the reviewer |
| R4 | GraphQL goes through one `graphql()` built on the wrapper. | the reviewer |

### Conventions

- **C1** The variables a script reads are listed in its docstring.
- **C2** A caller that needs JSON asks the wrapper for it; it never parses a
  second time.

### Tests a new one needs

The script's `tests/scripts/test_<script>.py` patches the wrapper
(`verification/script-unit-test`), so the error path of R2 is exercised
without a network.

### In a plan model

- **Kind:** `component`.
- **Relationships:** `calls` the `gh` CLI (an external element); the scripts
  that reach GitHub `use` it.
- **Contract clause:** the wrapper's signature and what it raises.
- **Comes with:** `automation/guarded-move`, for every write.

## automation/guarded-move

**What it is:** a tracker field change made only through the adapter's
`mutate_field` (its `move` and `set` subcommands).
**What it goes through:** the adapter's guards.
**What it protects against:** a lost update, an unacknowledged hand-off, a
change nobody can trace.
**Status:** draft.

### Shape

![automation/guarded-move: golden example drawn as reused, with what calls it and what checks it](diagrams/automation--guarded-move.svg)

*Rendered from [`diagrams/automation--guarded-move.c4ish.json`](diagrams/automation--guarded-move.c4ish.json) with `c4ish render`; the SVG is generated, not edited by hand.*

```python
#!/usr/bin/env python3
# @pattern automation/guarded-move                   # whole-file tag: the first comment after the shebang
def move(ctx, number, status, body):                  # R1: the only way a field changes
    gp.mutate_field(ctx.config, number, "Status", status, body)   # R2, R3, R4: expect, ack, audit, readback
```

The guard, in `scripts/gh-project.py#mutate_field`: `validate_change` refuses
`Autonomy`, `Later` and an unacknowledged `Up next` (R2); `--expect` is a
compare-and-set (R2); the audit comment is posted and read back before the
write (R3); the value is read back after it (R4).

Wrong, and why:

```python
ctx.gh(ctx.config, "project", "item-edit", "--id", item_id, "--field-id", field_id, "--single-select-option-id", option)   # past the guard: no compare-and-set, no audit comment, no readback
```

**Golden example:** `scripts/board-sync.py`.

### Requirements

| # | Requirement | Checked by |
|---|---|---|
| R1 | Every field write goes through `mutate_field` or the adapter's `move` and `set`; nothing else runs `gh project item-edit`. | the reviewer |
| R2 | A move carries `--expect` when the source status matters; `Up next` carries `--ack-reply` naming a human reply; a move the adapter refuses is not retried another way. | `tests/scripts/test_gh_project.py` |
| R3 | The audit comment is posted and read back before the write. | `tests/scripts/test_gh_project.py` |
| R4 | The value is read back after the write; an index lag is retried without repeating the write. | `tests/scripts/test_gh_project.py` |

### Conventions

- **C1** The body says why, in one paragraph, with links.
- **C2** Status names come from the adapter's constants; a script never
  spells a status in a write.

### Tests a new one needs

A case in the script's unit test asserting the move went through the adapter.

### In a plan model

- **Kind:** `component`.
- **Relationships:** the script `calls` `mutate_field`; `mutate_field`
  `writes` the board and the audit comment (enforcement `our-code`).
- **Contract clause:** which moves the script makes and with what body.
- **Comes with:** `automation/gh-wrapper`.

## What this area does not cover yet

- **Bot comments.** Every bot session posts through `scripts/post-comment.py`,
  which lints with `comment_style.py`; the scripts post through five other
  functions that do not. Two paths for one job is not a pattern; it is a
  decision for the owner.
- **The dispatch ledger.** Both dispatchers append to `dispatches.jsonl`
  with a copied `record()`, under the documented copy-one-file install model,
  and `pipeline_runtime.live_authors` reads it. It becomes an entry when the
  shared-module model reaches the dispatchers.
- **`--dry`.** Each script handles it its own way.
