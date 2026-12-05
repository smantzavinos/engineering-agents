# Packaging patterns

Shared by every pattern in this area: everything is fetched at build time. A
source is pinned by content hash or by a 40-hex commit, never by a moving
reference. A helper function takes `lib` and `pkgs`, never `config`.

## Choose by what the code is

| The code is | Pattern |
|---|---|
| a managed package fetched from git | [`packaging/managed-package-pin`](#packagingmanaged-package-pin) |
| a function of `lib` and `pkgs` that more than one module needs | [`packaging/pure-config-helper`](#packagingpure-config-helper) |
| a Home Manager or NixOS module's options | not covered yet |
| a Pi extension (`nix/modules/pi/extensions/*/index.ts`) | not covered yet |
| a checked-in policy file (`guardrails.json`, `pi-lens-global.json`) | not covered yet |

## packaging/managed-package-pin

**What it is:** one 40-hex commit, named twice, for a managed package fetched
from git.
**What it goes through:** `managedPackages.<id>.spec` and
`gitSources.<name>.rev` with its tarball.
**What it protects against:** a moving ref, a silent upstream change, a
declaration and a fetch that drift apart.
**Status:** draft.

### Shape

![packaging/managed-package-pin: golden example drawn as reused, with what calls it and what checks it](diagrams/packaging--managed-package-pin.svg)

*Rendered from [`diagrams/packaging--managed-package-pin.c4ish.json`](diagrams/packaging--managed-package-pin.c4ish.json) with `c4ish render`; the SVG is generated, not edited by hand.*

```nix
# @pattern packaging/managed-package-pin          // whole-file tag: the file's first comment block
managedPackages = {
  pi-guardrails = {
    packageName = "pi-guardrails";
    spec = "github:smantzavinos/pi-guardrails#678bcb675e09acf8bad8f3b0b872eddcaf187f8b";            # R1, R2
    installSpec = "github:smantzavinos/pi-guardrails#678bcb675e09acf8bad8f3b0b872eddcaf187f8b";       # R3
  };
};
gitSources = {
  "pi-guardrails" = {
    rev = "678bcb675e09acf8bad8f3b0b872eddcaf187f8b";                                                 # R1
    tarball = pkgs.fetchzip {
      url = "https://github.com/smantzavinos/pi-guardrails/archive/678bcb675e09acf8bad8f3b0b872eddcaf187f8b.tar.gz";   # R1
      hash = "sha256-tdvJdXRXkP0kiAnTOQBbkZYwj1nuVWmrmcEtuB+ZK44=";                                   # R4
    };
  };
};
```

Wrong, and why:

```nix
spec = "github:smantzavinos/pi-guardrails";                 # a moving ref: the next build can fetch different code
rev = "678bcb675e09acf8bad8f3b0b872eddcaf187f8b";
tarball = pkgs.fetchzip { url = "…/archive/main.tar.gz"; };   # declaration and fetch out of step: the pin spec fails
```

**Golden example:** `nix/modules/pi/config.nix` (the `pi-guardrails` pair).

### Requirements

| # | Requirement | Checked by |
|---|---|---|
| R1 | The commit is the package's `spec`, the `rev` under `gitSources`, and the `/archive/<rev>.tar.gz` URL. | `tests/specs/pi-vendor-spec.sh` |
| R2 | The commit is a 40-hex hash, never a branch or a tag. | the same spec |
| R3 | `installSpec` equals `spec` after normalisation. | the same spec |
| R4 | The tarball carries a `sha256` hash, so Nix refuses a changed upstream. | the platform (the fetch) |
| R5 | `tests/fixtures/proof-set.json` names the package with its `sourceSpec`. | `tests/specs/proof-set-runtime-spec.sh` through `tests/scripts/assert-contract.sh` |

### Conventions

- **C1** `installSpec` sits directly under `spec`.
- **C2** Bump the pin, the proof set and the lockfile in one commit.
- **C3** Add a new source at the end of `gitSources`, so the diff stays one
  block.

### Tests a new one needs

`pi-vendor-spec.sh` picks the package up from its declaration; add it to
`tests/fixtures/proof-set.json` with its `sourceSpec`. `flake-eval-spec.sh`
builds it.

### In a plan model

- **Kind:** `component`.
- **Relationships:** `references` the upstream archive (enforcement
  `platform`: the hash); the pin spec `reads` it (enforcement `our-code`).
- **Contract clause:** the commit in all three places is the same 40-hex
  hash.
- **Comes with:** `packaging/pure-config-helper`, when the package needs a
  facade built at build time.

## packaging/pure-config-helper

**What it is:** a function of `lib` and `pkgs`, with no `config`, that returns
a plain value the modules and the flake all need.
**What it goes through:** its arguments only.
**What it protects against:** a second copy of the same table in the Home
Manager and the NixOS module; a value that depends on module state.
**Status:** draft.

### Shape

![packaging/pure-config-helper: golden example drawn as reused, with what calls it and what checks it](diagrams/packaging--pure-config-helper.svg)

*Rendered from [`diagrams/packaging--pure-config-helper.c4ish.json`](diagrams/packaging--pure-config-helper.c4ish.json) with `c4ish render`; the SVG is generated, not edited by hand.*

```nix
# @pattern packaging/pure-config-helper           // whole-file tag: the file's first comment block
{ lib }:                                          # R1: no config
{ modelSet ? "direct", zaiEnabled ? true }:       # R2: every argument has a default
let
  role = model: thinking: { inherit model thinking; };
in {
  defaultProvider = …;                            # R3: a plain attribute set
  enabledModels = …;
}
```

Wrong, and why:

```nix
{ config, lib, pkgs }:
let provider = config.pi.defaultProvider;         # reads module state: only a module that sets it can call it
```

**Golden example:** `nix/modules/pi/model-sets.nix`.

### Requirements

| # | Requirement | Checked by |
|---|---|---|
| R1 | Takes `{ lib }` (plus `pkgs` when it builds) and never `config`. | the reviewer |
| R2 | Every argument has a default; callers pass named arguments only. | the reviewer |
| R3 | Returns a plain value: no activation script, no file written outside a derivation. | the reviewer |
| R4 | The Home Manager module and the NixOS module both call it (`default.nix`, `nixos-user.nix`, directly or through `makePiConfig`). | the reviewer |
| R5 | The built settings carry its defaults. | `tests/specs/flake-eval-spec.sh` (the built `enabledModels` and each installed agent's model line) |

### Conventions

- **C1** The file opens with a one-line comment that says what the table is
  for.
- **C2** Role entries are built with one local helper (`role`), not repeated
  attribute sets.

### Tests a new one needs

A consumer built by `flake-eval-spec.sh`, and an assertion there on the
value the helper supplies.

### In a plan model

- **Kind:** `component`.
- **Relationships:** each module `uses` it; it `provides` the settings it
  feeds.
- **Contract clause:** the argument names and the keys of the returned set.
- **Comes with:** `packaging/managed-package-pin`, when the helper names
  packages.

## What this area does not cover yet

- Module option surfaces: each module declares its own; nothing is shared to
  catalogue.
- The Pi extensions: three files with three shapes (an ESM default export, a
  CommonJS export with `.default` and `.hooks`), each tested its own way.
- The policy JSON files: each is one of a kind, validated by a spec written
  for it.
