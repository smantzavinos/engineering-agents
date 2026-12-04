# Skill patterns

## Choose by what the code is

| The code is | Pattern |
|---|---|
| a canonical skill (`skills/<name>/SKILL.md`) | not covered yet |
| a rendered resource (`skill-resources.json`) | not covered yet |
| a harness profile (`harnesses/<name>.json`) | not covered yet |

## What this area does not cover yet

**A canonical skill.** The shape is settled and enforced: `SKILL.md` opens
with frontmatter that names the skill and says what it is for; the skill's
`name` equals its directory; an optional `skill-resources.json` lists the
files the renderer copies into each harness tree; `tools/render-skills.mjs`
renders it and `tests/specs/skill-render-spec.sh` checks the result. Every
canonical skill follows it.

It is not an entry because no golden example can carry its tag. A `SKILL.md`
must open with the `---` of its frontmatter, and `tools/model-check.mjs`
reads that line as a comment marker, so the file's first comment is `---`
alone. The catalog contract requires the tag on the golden example. Until
the tool can read a whole-file tag from the frontmatter, the path file lists
`skills/**/SKILL.md` under `noTag` and the shape stays documented in
`skills/AGENTS.md`.

**A rendered resource.** `skill-resources.json` is JSON and cannot carry a
comment; the renderer validates each entry (`tools/render-skills.mjs`,
`loadSkillResources`). One shape, no taggable example.

**A harness profile.** Same: `harnesses/*.json` is JSON.

The remedy is one tool change, for the owner to approve: let `firstComment`
read a `@pattern` tag from a frontmatter key. With it, this area gets its
first entry from any canonical skill.
