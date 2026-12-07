# Pattern catalog

The catalog names the shapes this repository reuses, so a plan can draw them
and a build can tag its code with them. Every entry is a **draft**: its card
says so and the profile carries `"status": "proposed"`. Approval adds the date
to the card and removes the line from the profile.

- Path file: [`path.json`](path.json), named in the root `AGENTS.md`.
  `tools/model-check.mjs` reads it together with the profile.
- Profile: [`profile.docent.json`](profile.docent.json), the machine-readable
  index. A plan model passes it as `--profile`.
- Entry diagrams: [`diagrams/`](diagrams/), one small model per entry, each
  rendered to an SVG that the entry shows inline. The golden example is drawn
  as new, as a plan that follows the pattern adds it; the shared code around
  it is reused. The `.docent.json` is the source; regenerate the SVG beside it
  with `docent render`.
- The contract every entry follows: `docs/references/pattern-catalog.md`.
- What was found about existing code (the twins, the partial fits, what was
  left out and why): `docs/investigations/2026-12-03_catalog_onboarding/findings.md`.
  It lives outside the catalog because an entry states a rule, not the state
  of the code.

## Choose by what the code is

| The code is | Area | Pattern |
|---|---|---|
| a Node helper that Nix or a shell script calls, whose stdout a program reads | [tooling](tooling.md) | `tooling/contract-helper` |
| a managed package fetched from git | [packaging](packaging.md) | `packaging/managed-package-pin` |
| a function of `lib` and `pkgs` that more than one module needs | [packaging](packaging.md) | `packaging/pure-config-helper` |
| a `tests/specs/*.sh` that checks one contract | [verification](verification.md) | `verification/shell-spec` |
| a `tests/scripts/test_*.py` for one `scripts/*.py` | [verification](verification.md) | `verification/script-unit-test` |
| a script that runs `gh` | [automation](automation.md) | `automation/gh-wrapper` |
| a script that changes a tracker field | [automation](automation.md) | `automation/guarded-move` |

## Entries

| Id | Status | Entry | Golden example | Diagram |
|---|---|---|---|---|
| `tooling/contract-helper` | draft | [tooling.md](tooling.md#toolingcontract-helper) | `nix/modules/pi/build-managed-package-install-state.mjs` | [diagram](diagrams/tooling--contract-helper.docent.json) |
| `packaging/managed-package-pin` | draft | [packaging.md](packaging.md#packagingmanaged-package-pin) | `nix/modules/pi/config.nix` | [diagram](diagrams/packaging--managed-package-pin.docent.json) |
| `packaging/pure-config-helper` | draft | [packaging.md](packaging.md#packagingpure-config-helper) | `nix/modules/pi/model-sets.nix` | [diagram](diagrams/packaging--pure-config-helper.docent.json) |
| `verification/shell-spec` | draft | [verification.md](verification.md#verificationshell-spec) | `tests/specs/model-check-spec.sh` | [diagram](diagrams/verification--shell-spec.docent.json) |
| `verification/script-unit-test` | draft | [verification.md](verification.md#verificationscript-unit-test) | `tests/scripts/test_gh_project.py` | [diagram](diagrams/verification--script-unit-test.docent.json) |
| `automation/gh-wrapper` | draft | [automation.md](automation.md#automationgh-wrapper) | `scripts/gh-project.py` | [diagram](diagrams/automation--gh-wrapper.docent.json) |
| `automation/guarded-move` | draft | [automation.md](automation.md#automationguarded-move) | `scripts/board-sync.py` | [diagram](diagrams/automation--guarded-move.docent.json) |

What is not yet an entry, and why: [skill.md](skill.md).

## Check the catalog

```bash
docent validate docs/patterns/diagrams/<entry>.docent.json --profile docs/patterns/profile.docent.json --strict
docent code docs/patterns/profile.docent.json --root .
docent profile docs/patterns/profile.docent.json
docent render docs/patterns/diagrams/<entry>.docent.json --profile docs/patterns/profile.docent.json --out docs/patterns/diagrams/<entry>.svg
```

To change an entry, edit the area doc and the profile together: the docs and
the profile name the same ids and the same golden example. Re-run the commands
above, and keep what is found about existing code outside `docs/patterns/`.
No conformance rule is written yet; `rules` in the path file names a path that
matches nothing.
