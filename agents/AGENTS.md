# Agents Directory Guide

Read this file before adding, renaming, or materially editing files in `agents/`.

## Agent Frontmatter Conventions
- Keep one Markdown file per agent at `agents/<name>.md`.
- Start each agent file with YAML frontmatter that matches the runtime contract already used in this repo: `name`, `description`, `model`, and `thinking`; add `skill` or `defaultProgress` only when the agent actually needs them.
- Keep `name` aligned with the filename stem so routing, tests, and overrides stay obvious.
- Make `description` answer when to use the agent, not just restate the name.
- After frontmatter, keep the body focused on role, domain boundaries, required verification behavior, and any injected-skill contract.

## Role Boundaries
- Preserve the repo's role split: `plan-author` plans, `implementer` builds and fixes, `reviewer` reviews in fresh context, `helper` handles fast read/gate errands, `researcher` handles external research, and `oracle` stays read-only. (`worker` and `vision` remain for general ad-hoc and visual work.)
- Put reusable process steps in skills, not directly in every agent file.
- Keep directory-local guidance here and task-specific instructions in the agent body.
- When changing one agent's scope, check adjacent agent files so boundaries still line up.

## Override Guidance
- Keep checked-in role models and thinking aligned with the `direct` set with z.ai enabled. Nix applies the selected machine set at build time, including the presets' model.
- For repo-local model or thinking overrides, use `.pi/settings.json` → `subagents.agentOverrides` (read by both T3 Code via `skills/delegate/role.mjs` and terminal Pi). Choose models available in the machine's set or document the set the repo assumes.
- Do not create repo-local `.pi/agents/` copies just to tweak models or thinking levels; that duplicates canonical agent content and drifts quickly.
- Only edit the checked-in agent Markdown when the actual role, instructions, or durable contract should change for everyone.

## When to Read Each Agent File
- Read `plan-author.md`, `implementer.md`, or `reviewer.md` before touching frontier planning, implementation, or review contracts.
- Read `helper.md`, `researcher.md`, `oracle.md`, `worker.md`, or `vision.md` before changing errand, research, read-only escalation, ad-hoc worker, or visual-analysis behavior.
- Read `preset.jsonc` alongside agent files when a role change also affects terminal preset routing.

## Anti-Patterns
- Do not let two agents claim the same primary responsibility without an explicit handoff rule.
- Do not bury verification or commit rules in only one agent if the behavior belongs in a shared skill.
- Do not use agent files for ephemeral repo overrides that belong in `agentOverrides`.
