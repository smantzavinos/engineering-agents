# Skill Rendering

This repository keeps **one canonical, harness-neutral source** for each skill and **generates** the final skill files for every supported harness (Pi and Hermes; OpenCode was retired by [ADR 0011](adr/0011-retire-opencode.md)). This removes the drift that came from hand-maintaining a separate adapted copy of each skill per harness.

## Why

Skills define reusable process. The *process* is identical across harnesses, but the *implementation details* differ:

- Delegation syntax: Pi's frontier skills name roles and link to `delegate` for the T3 and terminal launchers. Hermes renders `pi -p` subprocess invocations.
- Skill-file paths and a few harness-specific UI phrases.
- Frontmatter `compatibility` and per-harness discoverability (`disable-model-invocation`).

Hand-maintaining a copy per harness let these drift apart in prose and even semantics. The render pipeline makes the shared content the single source of truth and confines harness differences to declarative profiles.

## Components

| Path | Role |
|------|------|
| `skills/<name>/SKILL.md` | Canonical, harness-neutral skill template (the single source you edit) |
| `harnesses/<id>.json` | Per-harness profile: `compatibility`, `skillPathPrefix`, role→implementation map, and `notes` |
| `skill-resources.json` | Canonical source→installed target mappings for shared framework resources |
| `tools/render-skills.mjs` | Deterministic renderer: canonical skills × harness profiles + shared resources → `dist/` |
| `dist/skills/<id>/<name>/` | Generated per-harness skill trees (committed, drift-tested, never hand-edited) |

The Pi Nix modules link the generated tree from `dist/skills/pi/*`. Hermes agents are NOT nix-linked: they sync `dist/skills/hermes/*` into their own skill stores via the `skill-sync` skill (Hermes agents self-update their skills), so no Nix wiring is needed for Hermes.

## Canonical skill format

Canonical `SKILL.md` files are normal Markdown with YAML frontmatter, plus two rules:

1. **Do not include a `compatibility:` line.** The renderer injects the correct value per harness.
2. Use macros for anything harness-specific.

### Shared framework resources

Use `skill-resources.json` when multiple installed skills need the same framework-owned file.
Each entry maps a canonical repository `source` to a path inside the rendered skill tree. The
renderer materializes the file for every harness that receives that skill and rejects unknown
skills, missing or unsafe sources, duplicate targets, and collisions with local skill files.

Keep target-repository inputs out of this manifest. For example, the dynamic workflow packages
its execution reference and runtime modules, while each target repository still owns its testing
strategy and verification commands.

### Macros

**Delegation block** — expands to a harness-specific delegation call:

```
{{delegate:planReview skill=review-plan}}
Review the plan at [plan directory path]/plan.md for execution readiness.
{{/delegate}}
```

- `planReview` is a semantic **role**, mapped per harness in the profile.
- `skill=` is optional (omit it for roles like `fix` that load no skill).
- The text between the tags is the delegation prompt.

**Note** — expands to a harness-specific string:

```
- For standard work: "{{note:design-execute-standard}}"
```

### Optional frontmatter: `harnesses`

A skill may restrict itself to specific harnesses:

```yaml
harnesses: [pi]
```

Absent ⇒ the skill renders for every harness. The frontier-pipeline skills and `configure-pi` are
`[pi]`; the sequential-pipeline skills and Hermes-specific skills are `[hermes]` (ADR 0007, ADR 0011).

## Harness profiles

Each `harnesses/<id>.json` declares:

- `compatibility` — value stamped into rendered frontmatter (`pi` or `hermes`).
- `skillPathPrefix` — where skills live on that harness.
- `delegationStyle` — `pi-subagent` or `hermes-pi` (Hermes
  renders `pi -p --session-id <plan-slug>-<stage>[-review-<N>] --name "<role>"
  --model <model-for-ROLE> --skill <skills-dir>/<skill> "<prompt>"`; the
  orchestrator fills the model from the repo's role mapping and the skill path
  from its own store — Hermes agents drive pi subprocesses as their standard mode;
  reviews always get fresh session ids, never the author's. Hermes agents
  pick up skills by syncing `dist/skills/hermes/` into their own stores;
  see the `skill-sync` skill).
- `roles` — maps each semantic role to a harness implementation (`{ "kind": "agent", "agent": "..." }` for `pi-subagent`, or `{ "role": "..." }` for `hermes-pi`).
- `notes` — harness-specific strings for `{{note:KEY}}`.

### Role → implementation mapping

| Role | Pi | Hermes (`pi -p`) |
|------|----|------------------|
| `planner` | `plan-author` | `planner` |
| `worklog`, `research` | `helper` | `worklog` / `researcher` |
| `executeTask`, `executeTaskHigh`, `fix` | `implementer` | `worker` / `worker-high` |
| `executeTaskLow` | `helper` | `worker-low` |
| `researchExternal` | `researcher` | `researcher` |
| `planReview`, `approachReview`, `epicReview`, `codeReview` | `reviewer` | `plan-reviewer` / `approach-reviewer` / `epic-reviewer` / `code-reviewer` |
| `oracle` | `oracle` | `oracle` |

No skill rendered for Pi uses a delegation macro today: the frontier-pipeline skills name their roles in prose and route through `delegate` (`role.mjs` + T3 `delegate_task` or terminal `subagent`), and the sequential pipeline is retired for Pi (ADR 0007). The Pi role map stays in `harnesses/pi.json` only for any future macro-based skill.

## Pi skill visibility

Visible skills are listed in the model's prompt. Manual-only skills are still
installed: use `/skill:name` or read their `SKILL.md` directly. Pi uses the
`disable-model-invocation: true` frontmatter flag for this, not a load filter.

- Process skills: keep the Pi renderer's `hiddenSkills` in `harnesses/pi.json`
  limited to `configure-pi` and `create-skills`.
- Managed packages: a declaration's `hiddenSkills` names the facade's manual-only
  skills. The compiler writes a facade-local `SKILL.md`, preserves sibling
  resources, rebases relative Markdown links, and never rewrites the vendored source.
- Both the Home Manager and NixOS Pi modules copy the pinned `visual-explainer`
  and mark it manual-only at build time. Turning off an extension with `-ne` does not by itself hide its
  package skills.

## Renderer commands

```bash
# Regenerate dist/ from canonical sources + harness profiles
node tools/render-skills.mjs --write

# Verify dist/ matches a fresh render (no writes); non-zero exit on drift
node tools/render-skills.mjs --check
```

The renderer fails hard on an unknown role, an unknown note, or any unexpanded `{{…}}` macro.

## Drift gate

`tests/specs/skill-render-spec.sh` (part of `./tests/run-tests.sh fast`) runs `--check`, asserts each harness tree (`pi` and `hermes`) uses the expected delegation syntax and skill visibility, and verifies `role.mjs` precedence. If `dist/` is stale the suite fails with the fix command.

## How to add or change a skill

1. Edit (or create) `skills/<name>/SKILL.md` as harness-neutral content. Use `{{delegate:…}}` / `{{note:…}}` for any harness-specific delegation or phrasing. Do not add `compatibility:`.
2. If a delegation introduces a new role, add it to `harnesses/pi.json` and `harnesses/hermes.json`. If it needs a new note, add it to both profiles' `notes`.
3. If the skill is harness-specific, add `harnesses: [..]` to its frontmatter.
4. If it needs a shared framework-owned file, add a source→target mapping in
   `skill-resources.json`; do not hand-copy a second canonical source into the skill.
5. Run `node tools/render-skills.mjs --write` and commit the updated `dist/`.
6. Nothing to wire: the Pi Nix modules install every skill rendered into `dist/skills/pi` (and Hermes syncs from `dist/skills/hermes`). To keep a skill off a harness, restrict it with `harnesses: [..]` (it is then not rendered there at all); to keep it installed but out of the system prompt, add it to that harness's `hiddenSkills`.
7. Run `./tests/run-tests.sh fast` (and `all` when a Nix host is available).

Never hand-edit anything under `dist/` — it is generated.
