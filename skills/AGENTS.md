# Skills Directory Guide

Read this file before creating or materially editing anything under `skills/`.

## Skill Structure
- Each skill lives in `skills/<name>/` with a required `SKILL.md` entrypoint.
- `SKILL.md` files are **canonical, harness-neutral templates**. They are rendered per harness into `dist/skills/<harness>/` by `tools/render-skills.mjs`. See `docs/skill-rendering.md`.
- `SKILL.md` starts with YAML frontmatter. Keep `name` and `description` accurate. The `description` is the model's only loading trigger: say **when to load the skill**, not who uses it or how the repo organises its work (no "Used by the X role", no internal process names). Do **not** add a `compatibility:` line — the renderer injects it per harness. Add other metadata only when it has a durable consumer.
- Use the `harnesses: [..]` frontmatter key only to restrict a skill to specific harnesses
  (default: all). All Frontier Pipeline skills, `work-item`, and shared board/PR skills render for Pi, Hermes, and Antigravity (ADR 0012, ADR 0013); only harness-specific utilities restrict it (`configure-pi` is `[pi]`; `skill-sync` is `[hermes]`).
- Express harness-specific delegation with macros, never with hardcoded `subagent(...)` calls:
  - `{{delegate:ROLE skill=NAME}}prompt text{{/delegate}}` (the `skill=` part is optional)
  - `{{note:KEY}}` for harness-specific phrasing
  - New roles/notes must be added to `harnesses/pi.json` (the Hermes profile carries no role map); `harnesses/antigravity.json` carries no macro mappings, so the renderer fails on a macro rendered for Antigravity until the profile gets a `delegationStyle` and the role.
- Roles are launched by the shared recipe `docs/references/launching-a-role.md`, materialized into each launching skill as `references/launching-a-role.md` via `skill-resources.json`. Link it relatively; never describe a launcher inline.
- After editing any skill, run `node tools/render-skills.mjs --write` and commit the regenerated `dist/`. Never hand-edit `dist/`.
- Use `references/` for durable supporting artifacts such as templates, checklists, or example documents.
- Use a local `templates/` directory only when the skill truly ships starter files that must stay next to the skill.
- Keep the main skill file readable on its own; supporting files should reduce clutter, not hide the contract.

## Naming Rules
- The `name` in frontmatter must match the directory name.
- Directory names stay lowercase kebab-case.
- Keep `SKILL.md` spelled exactly in all caps so discovery remains compatible with the supported tooling.

## Process Constraints
- Skills define reusable process, stop criteria, and required artifacts; they should not become task-specific scratchpads.
- Prefer one focused skill per job over one large skill with many loosely related branches.
- When a skill requires verification, cite the canonical repo commands instead of inventing new top-level commands.
- If a skill needs extra context, point to repo docs or `references/` instead of duplicating large policy blocks inline.

## Anti-Patterns
- Do not move durable process rules into chat-only conventions.
- Do not add optional scaffolding directories unless a real skill uses them.
- Do not let a skill name drift from its directory or from how agents invoke it.
