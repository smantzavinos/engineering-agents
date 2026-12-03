---
name: create-skills
description: Create valid Pi / canonical SKILL.md skills (naming rules, frontmatter schema, discovery paths, templates).
compatibility: antigravity
disable-model-invocation: true
metadata:
  audience: maintainers
  domain: pi
---

## Goal
Create new Pi and canonical repo skills quickly and correctly.

## Where skills live
Pi discovers skills at:
- Project: `.pi/skills/<name>/SKILL.md`
- Global: `~/.pi/agent/skills/<name>/SKILL.md`
- (Claude-compatible) Project: `.claude/skills/<name>/SKILL.md`
- (Claude-compatible) Global: `~/.claude/skills/<name>/SKILL.md`

In `engineering-agents` itself, author canonical skills at `skills/<name>/SKILL.md` (without a `compatibility:` frontmatter line) and render them with `node tools/render-skills.mjs --write`.

## Naming rules (must follow)
- `name` must match directory name containing `SKILL.md`
- `SKILL.md` must be spelled in all caps
- `name` regex: `^[a-z0-9]+(-[a-z0-9]+)*$`

## Template (copy/paste)
For a repo-local Pi skill, create `.pi/skills/<name>/SKILL.md`:

```md
---
name: <name>
description: <when to use this skill and what it does>
---

## What I do
- 

## When to use me
Use this when...

## What I need
- Inputs, files, commands, constraints

## Non-goals
- What I explicitly will not do

## Examples
- Example prompt(s)
```

## Authoring checklist
- Description answers: “use this when …” (not just a label)
- Include concrete do/don’t constraints and any required tools
- Prefer small, composable skills over one mega-skill
- Put reusable checklists and templates in `references/` next to `SKILL.md`

## Discoverability (optional)
To keep a skill loadable manually (`/skill:<name>`) without adding it to the system prompt, add `disable-model-invocation: true` in frontmatter (or add it to `hiddenSkills` in `harnesses/pi.json` for canonical repo skills).

## Troubleshooting
- Skill not listed: verify path + `SKILL.md` caps + frontmatter includes `name` and `description`
- Skill loads but seems unused: make `description` more specific and add “When to use me” examples
