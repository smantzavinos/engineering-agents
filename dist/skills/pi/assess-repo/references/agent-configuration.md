# Agent Configuration Per Repository

This document defines how to configure agent models for a specific repository using `.pi/settings.json` → `subagents.agentOverrides`.

## Why Per-Repo Configuration

Default agent definitions use general-purpose models. Repos benefit from overriding models when:
- The repo is primarily frontend (use UI-specialized models for workers)
- Cost constraints require cheaper models for implementation
- A specific provider works better for the repo's language/framework
- The team has preferences based on experience

## How It Works

Agent overrides live in `.pi/settings.json` at the project root under `subagents.agentOverrides`. **Both T3 Code (`tools/role.mjs` + `delegate_task`) and terminal Pi (`pi-subagents`) read this key** — even though `pi-subagents` itself is not loaded under T3 (`t3-profile.args`). `tools/role.mjs` is the role resolver installed with every skill that launches roles. Overrides modify specific fields of your user-level agents **without copying the full agent file**. This means:

- Agent system prompts, skills, and tools stay centralized in `~/.pi/agent/agents/`
- Updates to agent definitions automatically apply to all repos
- Repos only override what's different (typically just `model` and `thinking`)

Verify what T3 Code will pass to `delegate_task` for any role from the repo root:

```bash
node ~/.pi/agent/skills/assess-repo/tools/role.mjs implementer
```

The resolver ships with this skill (`tools/role.mjs` beside this file) and is installed with it under `$PI_CODING_AGENT_DIR` (default `~/.pi/agent`); nothing else needs to be on the machine.

## Configuration

### `.pi/settings.json` — Project-level overrides

Nix installs roles from the machine's `engineering-agents.pi.modelSet` (`direct` or
`copilot`). Every model override must be available in that set on the machines
that run the repo; document the assumed set if the override is set-specific.
For example, this repository-local override assumes `copilot`:

```json
{
  "subagents": {
    "agentOverrides": {
      "implementer": { "model": "github-copilot/claude-sonnet-5.5", "thinking": "high" }
    }
  }
}
```

### Supported override fields

| Field | Launcher support | What it does |
|-------|------------------|--------------|
| `model` | T3 + terminal | Override the `provider/model` for this role |
| `thinking` | T3 + terminal | Override thinking level (`low`, `medium`, `high`, `xhigh`) |
| `skills` | T3 + terminal | Override injected skills |
| `skillPath` | T3 + terminal | Explicit extra skill path(s) |
| `disabled` | T3 + terminal | Set `true` to disable a role for this project |
| `tools` | terminal only | Override tool allowlist in `pi-subagents` |
| `systemPrompt` | terminal only | Replace the system prompt entirely (avoid — use only if necessary) |
| `systemPromptMode` | terminal only | `replace` or `append` |
| `inheritProjectContext` | terminal only | Whether agent sees AGENTS.md/CLAUDE.md |
| `inheritSkills` | terminal only | Whether agent sees the skills catalog |

### Priority

Project overrides (`.pi/settings.json`) beat user overrides (`~/.pi/agent/settings.json` or `$PI_CODING_AGENT_DIR/settings.json`) field by field, then the installed role's frontmatter applies. The exact T3 `delegate_task` launch procedure (role body in the task, resolved skill paths, the IDs to record) is `references/launching-a-role.md`, installed beside `tools/role.mjs` in every skill that launches roles.

`fallbackModels` is unsupported: an agent file or override that sets it fails to load. Configure one model per agent.

## Standard Agent Set (Frontier Pipeline)

| Agent | Role | Default Model Tier | Override when... |
|-------|------|-------------------|------------------|
| `plan-author` | Write and revise `plan.md` and `model.docent.json` | Frontier | Different planning/architecture model preferred |
| `implementer` | Build a full approved plan, tag code, pass gates and model checks | Frontier | Repo needs higher thinking or a stack-specific coding model |
| `reviewer` | Fresh-context review of epic, plan + model, or code diff | Frontier | Different review model preferred |
| `helper` | Fast scouts, T1/full gate runs, model checks at close, sweeps | Fast | Faster/cheaper model needed for heavy sweeps |
| `researcher` | Web and external documentation research | Fast / Execution | Rarely needs override |
| `oracle` | Read-only second opinion and tie-breaking escalations | Frontier (highest) | Maximum reasoning depth needed |
| `worker` | General ad-hoc implementation / `pi-tasks` fallback | Execution | Ad-hoc terminal or general edits |
| `vision` | Screenshot, mockup, and visual analysis | Visual | Different multimodal model needed |

Both T3 Code (`tools/role.mjs` + `delegate_task`) and terminal Pi (`pi-subagents`) run this same Frontier role set (ADR 0012, `docs/adr/0012-frontier-pipeline-everywhere.md`). See `references/agent-roles.md` beside this file.

## Common Configurations

- **Budget-conscious, direct set:** override `implementer.model` to
  `openai-codex/gpt-5.6-luna`.
- **Portable thinking-only override:** omit `model` so the installed role
  definition still selects it. For example, set `implementer.thinking` to
  `high` if the repo needs more reasoning on either model set.

## Key Advantages of This Approach

1. **Automatic updates** — When you update agent definitions (system prompts, skills, tools) in `~/.pi/agent/agents/`, all repos automatically get the new behavior. No per-repo sync needed.
2. **Minimal configuration** — Repos only specify what's different (usually just model choices).
3. **No drift** — There's no copy of the agent prompt to go stale.
4. **Easy to audit** — One small JSON block shows exactly what's customized per repo.

## What Goes in `.pi/settings.json` vs `~/.pi/agent/settings.json`

| Location | Use for |
|----------|---------|
| `~/.pi/agent/settings.json` | Global defaults: `disableBuiltins`, default model preferences |
| `.pi/settings.json` (project) | Per-repo `subagents.agentOverrides`, disable unused agents for this repo |

## Disabling Agents Per-Repo

If a repo doesn't need certain agents (e.g., no visual analysis = no `vision`):

```json
{
  "subagents": {
    "agentOverrides": {
      "vision": { "disabled": true }
    }
  }
}
```
