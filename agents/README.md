# Agent & Preset Configuration

This directory contains the Pi agent definitions and presets. Pi runs the frontier pipeline (`docs/frontier-pipeline.md`, ADR 0007).

## Setup

### Presets (terminal Pi only)

Placed at `~/.pi/agent/preset.jsonc` (handled by Nix). A preset sets the session's model and tells it which skills to read first:
- **scope** — agree the scope with the human, get the plan and its model written and reviewed, record the approval
- **run-plan** — build one approved plan unattended
- **run-epic** — run an approved epic of several plans

### Roles (T3 Code and terminal Pi)

Nix installs the role definitions at `~/.pi/agent/agents/`. The selected
`engineering-agents.pi.modelSet` supplies every role's model and thinking level
and the presets' model. Checked-in frontmatter describes the `direct` set with
z.ai enabled. `direct` without z.ai uses Codex for the GLM roles, and `copilot`
uses Copilot for every role. T3 Code resolves roles via `skills/delegate/role.mjs`
and launches them with `delegate_task`; terminal Pi loads them via `pi-subagents`.
See [Launching a role](../skills/delegate/references/launching-a-role.md).

## Agent Set

### Frontier pipeline (primary)

Used by `scope`, `run-plan`, and `run-epic` in T3 Code and terminal Pi.

| Agent | Model Tier | Role |
|-------|-----------|------|
| `plan-author` | Frontier | Write and revise one plan and its model; resumed across review rounds |
| `implementer` | Frontier | Build a whole plan, tag the code, keep the model in line, pass gates and model checks, fix findings; resumed across review rounds |
| `reviewer` | Frontier | Fresh-context review (epic, plan, code, epic-diff); new session every pass |
| `helper` | Fast | Errands for frontier agents: scout, run and digest, verify, sweep |
| `researcher` | Execution | Web/external documentation research |
| `oracle` | Frontier (highest) | Read-only second opinion |

### General & visual utilities

| Agent | Model Tier | Role |
|-------|-----------|------|
| `worker` | Execution | General ad-hoc implementation outside the frontier pipeline (and `pi-tasks` bridge default) |
| `vision` | Visual | Screenshot, mockup, and visual analysis |

> Legacy sequential-pipeline Pi agents (`planner`, `plan-reviewer`, `code-reviewer`, `worker-high`, `worker-low`, `ui-worker`) have been removed (completing ADR 0007's transition).

## Files

- `preset.jsonc` — terminal-only `scope`, `run-plan`, and `run-epic` presets
- `<name>.md` — one file per agent above

## Usage

**In T3 Code (primary):** start directly with skills — no presets required:

```text
/skill:scope
/skill:run-plan
/skill:run-epic
```

**In terminal Pi:** switch modes with `/preset`:

```text
/preset scope
/preset run-plan
/preset run-epic
```

## Per-Repo Model Overrides

Repos should override role models or thinking levels in `.pi/settings.json` using `subagents.agentOverrides` rather than copying agent files into `.pi/agents/`. Both T3 Code (`skills/delegate/role.mjs`) and terminal Pi (`pi-subagents`) read this key — even though `pi-subagents` itself is not loaded in T3. That keeps the canonical checked-in agent prompts centralized while allowing repo-local tuning. See `skills/assess-repo/references/agent-configuration.md` for details.

### This repository's role → model assignment

`engineering-agents` ships the canonical `agents/*.md` and adds no `.pi/settings.json` of its own: `.pi/*` is ignored on purpose, because a project override would shadow the installed model set at `role.mjs` resolution time. The assignment is the `model:` line of each agent file, which `nix/modules/pi/model-sets.nix` keeps aligned with the installed model set. `tests/specs/flake-eval-spec.sh` asserts that every installed agent runs its model.

| role | `direct` (z.ai enabled) | `copilot` |
|---|---|---|
| `plan-author` | `openai-codex/gpt-5.6-sol`, high | `github-copilot/claude-opus-5.5`, high |
| `implementer` | `openai-codex/gpt-5.6-sol`, medium | `github-copilot/gpt-6.2-sol`, medium |
| `reviewer` | `zai-coding-plan/glm-5.3`, high | `github-copilot/claude-opus-5.5`, high |
| `helper` | `zai-coding-plan/glm-5.3-flash`, low | `github-copilot/claude-haiku-5.5`, low |

With z.ai disabled, `reviewer` and `helper` fall back to Codex models inside the `direct` set.

Manual fallback when a provider is unavailable on a machine, in this order:

1. Switch the model set (`pi.modelSet`), so every role moves together.
2. Override one role through `.pi/settings.json` `subagents.agentOverrides`, which T3 Code and Pi both resolve.
3. Never edit `agents/*.md` for one machine, and never run `reviewer` on the implementer's model: a review must come from a fresh context and another provider.
