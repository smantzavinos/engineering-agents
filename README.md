# Engineering Agents

A structured process for using AI coding agents to design and implement software features, bug fixes, and large initiatives with minimal human interaction. Includes process documentation, rendered skills, agent role definitions, board automation scripts, and a Nix Flake for installing and configuring [Pi](https://github.com/badlogic/pi-mono) — designed primarily for **T3 Code + Pi** (with terminal Pi supported too).

> **Harness status:** **Pi** (in T3 Code or terminal) runs the [Frontier Pipeline](docs/frontier-pipeline.md) ([ADR 0007](docs/adr/0007-frontier-pipeline-on-pi.md), [ADR 0009](docs/adr/0009-delegation-through-t3.md)). **Hermes** still runs the [sequential pipeline](docs/process.md) for unattended board `work-item` sessions until Pi gets a `work-item` bridge. **OpenCode** is retired ([ADR 0011](docs/adr/0011-retire-opencode.md)).

## How It Works

Three components work together to produce reliable autonomous delivery:

1. **Repository setup** — `AGENTS.md` routing, canonical docs, and a project [pattern catalog](docs/references/pattern-catalog.md) so agents discover local conventions at the right time.
2. **Skills** — Reusable process definitions rendered from canonical templates in `skills/` into `dist/skills/<harness>/` ([Skill Rendering](docs/skill-rendering.md)).
3. **Role delegation** — On **T3 Code + Pi**, orchestrator sessions (`scope`, `run-plan`, `run-epic`) resolve each role's model, thinking level, and skills through `skills/delegate/role.mjs` (reading installed `agents/*.md` + per-repo `.pi/settings.json` overrides) and delegate work via T3's `delegate_task` tool. Terminal Pi shares the same role definitions and falls back to `pi-subagents`.

```text
prototype ─► scope (with human) ──────────► run-plan (unattended) ──────────► pull-request
PROTOTYPE.md   plan.md + model + tour         implement + @pattern tags         PR review &
               ─► fresh review ─► approve     ─► model checks + code review     as-built tour
                                              ─► full gates ─► final checks
```

## Quick Start (T3 Code + Pi)

### 1. Add the flake input

```nix
# flake.nix
inputs = {
  engineering-agents.url = "github:<your-username>/engineering-agents";
};
```

### 2. Enable the Home Manager module

```nix
# In your home-manager config:
imports = [
  engineering-agents.homeManagerModules.pi
  # Or use engineering-agents.homeManagerModules.default for Pi + Claude Code
];

engineering-agents.pi = {
  enable = true;
  modelSet = "direct"; # default: OpenAI Codex + optional z.ai GLM (or "copilot")
};
```

### 3. Apply and authenticate

```bash
home-manager switch --flake .#<hostname>

# Authenticate Pi once per machine:
pi
/login
```

### 4. Run the Frontier Pipeline in T3 Code

When T3 Code launches Pi (`--mode rpc` with `T3_PI_MCP_EXTENSION_PATH`), the installed `pi` wrapper automatically selects `t3-profile.args`:

- **Loaded in T3 Code:** `pi-guardrails`, `pi-lens`, `pi-checkpoint`, `pi-tasks`, web tools (`pi-web-access`, `pi-mcp-adapter` when `zai.enable = true`), role definitions (`agents/`), and all rendered Pi skills.
- **Excluded in T3 Code (terminal-only):** footer extensions (`powerline`/`zentui`), `pi-preset`, `pi-subagents`, and terminal notification extensions. T3 handles delegation natively via `delegate_task` using the same installed role models and `.pi/settings.json` overrides ([ADR 0009](docs/adr/0009-delegation-through-t3.md)).

Start workflows in T3 Code with `/skill:<name>`:

```text
# Once per repository: map its pattern catalog and verify setup
/skill:map-patterns
/skill:assess-repo

# Build a quick throwaway prototype with the human (optional)
/skill:prototype

# Agree scope, produce plan.md + diagram model, review, and approve from the tour
/skill:scope

# Build the approved plan unattended (stops only if re-approval is needed)
/skill:run-plan

# Rare multi-plan initiatives (lanes, checkpoints, integration)
/skill:run-epic
```

In **terminal Pi**, you can also switch modes with `/preset scope`, `/preset run-plan`, or `/preset run-epic`. In both T3 Code and terminal Pi, `pi-checkpoint` provides `/self-compact-thresholds`, `/self-compact-thresholds-increase`, and `/self-compact-thresholds-decrease` to inspect or tune self-compaction thresholds for the active session.

### 5. Inspect managed package freshness

If Pi warns that managed packages/plugins need attention, run `check-updates --dry-run` to inspect what is stale, then apply your configuration with `home-manager switch --flake .#<hostname>`.

Direct cloned installs such as `agent-kit` and `visual-explainer` are outside this startup-warning scope.

### 6. Test Pi changes from this checkout

Use the repo-local development sandbox to test uncommitted Pi module, package, skill, and extension changes without pushing or switching your active Home Manager generation:

```bash
# Build/activate into .pi-dev/ and launch Pi.
./scripts/pi-dev.sh

# Copy existing Pi credentials into the sandbox, then launch.
./scripts/pi-dev.sh --copy-auth

# Activate the sandbox and run the live proof-set against it.
./scripts/pi-dev.sh --verify

# Delete the sandbox, including its copied credentials and sessions.
./scripts/pi-dev.sh --reset
```

The sandbox uses `.pi-dev/home` as `HOME` and never modifies `~/.pi`. `--copy-auth` copies `~/.pi/agent/auth.json`; it does not symlink or modify the source credential file. `.pi-dev/` is ignored by Git.

## Nix Configuration Options (`engineering-agents.pi`)

### Shared options (T3 Code and terminal Pi)

| Option | Default | Description |
|--------|---------|-------------|
| `enable` | `false` | Enable Pi with all engineering-agents skills, role agents, and T3/terminal profiles |
| `modelSet` | `"direct"` | `"direct"` uses OpenAI Codex and optional GLM via z.ai; `"copilot"` uses GitHub Copilot only |
| `zai.enable` | `true` | Install z.ai model definitions and `pi-mcp-adapter`; use Codex in GLM role slots when `false` |
| `defaultProvider` | Set-selected | `openai-codex` in `direct`, `github-copilot` in `copilot` |
| `defaultModel` | Set-selected | `gpt-5.6-sol` in `direct`, `claude-sonnet-5.5` in `copilot` |
| `defaultThinkingLevel` | `"medium"` | Default thinking level |
| `enabledModels` | Set-selected | Models exposed for cycling |
| `extraModels` | `{ }` | Extra Pi `models.json` entries grouped by provider ID |
| `enableAgentKit` | `true` | Install the pinned `agent-kit` direnv extension |
| `enableVisualExplainer` | `true` | Install the pinned, manual-only `visual-explainer` skill |

### Terminal-only options (ignored by T3 Code via `t3-profile.args`)

| Option | Default | Description |
|--------|---------|-------------|
| `theme` | `"catppuccin-mocha"` | Terminal Pi TUI theme |
| `footer` | `"powerline"` | Exclusive terminal footer/editor profile: `"powerline"` or `"zentui"` |
| `powerline.config` | *(module default)* | Declarative Powerline preset, editor, welcome, placement, and cost-display settings |
| `powerline.shortcuts` | `Ctrl+Alt+U` / `Ctrl+Alt+D` | Powerline fixed-editor chat scroll bindings |
| `powerline.nerdFonts` | `"force"` | Nerd Font detection: `"auto"`, `"force"`, or `"disable"` |
| `powerline.theme` | *(module default)* | Declarative Powerline `theme.json` color and icon override |

To add a model to an existing provider without changing its authentication or making it the default, use [Pi model definitions](https://docs.pi.dev/latest/models-configuration):

```nix
engineering-agents.pi.extraModels.openai = [
  { id = "example-model-id"; api = "openai-responses"; }
];
```

Use the provider's actual model ID and request format, and remove temporary entries once Pi's built-in catalog includes them. The NixOS service-user module (`engineering-agents.pi-for-user`) exposes `modelSet`, `zai.enable`, and `args.extraModels` with the same semantics; explicit session defaults still win over set defaults, and project `.pi/settings.json` overrides win at runtime.

## What's Included

### Documentation (`docs/`)

**Primary — Pi + T3 Frontier Pipeline**

| Document | Purpose |
|----------|---------|
| [Frontier Pipeline](docs/frontier-pipeline.md) | The process on Pi (`prototype` → `scope` → `run-plan` / `run-epic`), verification tiers, and example execution diagram |
| [Pattern Catalog Contract](docs/references/pattern-catalog.md) | Catalog structure, pattern states, `@pattern` tags, and `model-check.mjs` rules |
| [Repository Setup](docs/repo-setup.md) | What a repository needs (`AGENTS.md`, pattern catalog, `pr-review-hooks.md`, verification commands) |
| [Plan Directory Structure](docs/plan-directory-structure.md) | Plan artifacts, naming conventions, and directory layout (frontier and sequential) |
| [Agent Roles](docs/references/agent-roles.md) | Semantic role catalog across the frontier and sequential pipelines |
| [Skill Rendering](docs/skill-rendering.md) | Canonical `skills/` × `harnesses/*.json` → `dist/skills/` pipeline and visibility rules |

**Board Automation (T3 Code & Hermes)**

| Document | Purpose |
|----------|---------|
| [Delivery Pipeline](docs/references/delivery-pipeline.md) | Board-driven backlog lifecycle, `Your turn` / `Waiting for`, commands, and scheduled jobs ([ADR 0008](docs/adr/0008-board-pipeline-improvements.md)) |
| [Board Automation on T3](docs/t3/README.md) | Run board sync, unheard, triage, and PR sweep with systemd timers and a T3 Code server ([ADR 0010](docs/adr/0010-board-automation-on-t3.md)) |
| [Hermes Operations](docs/hermes/README.md) | Hermes runtime setup, skill reference map, and PR automation |

**Repo Operational Contracts**

- [Root Agent Guide](AGENTS.md)
- [Repository Architecture](docs/architecture.md)
- [Coding Rules](docs/coding-rules.md)
- [Development Environment](docs/development-environment.md)
- [Testing Strategy](docs/testing-strategy.md)
- [Backlog](docs/backlog.md)
- [Requirements](docs/requirements.md)
- [Plans Directory Guide](plans/README.md)
- [Issues and Learnings Log](docs/issues_learnings.md)
- [ADR Index](docs/adr/README.md)

**Sequential Pipeline (Hermes runtime)**

| Document | Purpose |
|----------|---------|
| [Process](docs/process.md) | Sequential lifecycle for Hermes (`brief` → `approach` → `plan` → `worklog` → task-by-task build → review) |
| [Plan Levels](docs/plan-levels.md) | Sequential simple, standard, and epic levels |
| [Orchestration](docs/orchestration.md) | Sequential modes, delegation tables, and model suggestions |
| [Agent Architecture](docs/agent_architecture_and_workflow.md) | Sequential workflow diagrams |
| [Extension Spec](docs/extension-spec.md) | Sequential `state.json` validation and continuation enforcement |

### Skills (`skills/`)

Rendered per harness via `harnesses/pi.json` and `harnesses/hermes.json` ([Skill Rendering](docs/skill-rendering.md)).

**Pi: Frontier Pipeline & Utilities (`[pi]`)**

| Skill | Used by | Purpose |
|-------|---------|---------|
| `prototype` | Human | Build a fast throwaway prototype that shows the behavior wanted |
| `scope` | Human | Agree scope, produce `plan.md` + diagram model, run fresh review, approve from the tour |
| `run-plan` | Human | Build one approved plan unattended; stop only for re-approval |
| `run-epic` | Human | Rare multi-plan coordination: lanes, checkpoints, integration |
| `map-patterns` | Human | Reverse-engineer and write the project's pattern catalog from existing code |
| `plan`, `implement`, `review` | `plan-author`, `implementer`, `reviewer` | Role instructions for planning, full-plan implementation, and fresh review |
| `architecture-model` | Every role | Shared rules for models, pattern tags, checks, deviations, approvals; ships `tools/model-check.mjs` |
| `delegate`, `test-quality` | Every role | T3/terminal role launcher (`role.mjs`) and offloading read-heavy work; test selection and review |
| `configure-pi` | Manual (`/skill:configure-pi`) | Create/update repo-local `.pi/settings.json` role overrides and `.pi/extensions/guardrails.json` |

**Shared across Pi and Hermes**

| Skill | Purpose |
|-------|---------|
| `assess-repo` | Assess and set up a repo for the workflow (docs, catalog, `.pi/settings.json`) |
| `pull-request` | Prepare or review a PR per the PR review process: body, evidence, rules, verdict |
| `babysit-pr` | Watch a PR, answer review threads, fix CI/review issues, and maintain claim heartbeats |
| `backlog`, `triage-backlog` | Tracker operations; triaging Inbox items |
| `create-skills` | Author valid `SKILL.md` skills (manual-only on Pi) |

**Hermes: Sequential Pipeline & Runtime (`[hermes]`)**

| Skill | Purpose |
|-------|---------|
| `software-development` | Single entry-point skill routing fresh Hermes sessions through the sequential pipeline |
| `discovery`, `design`, `prototype-first`, `research` | Sequential discovery, collaborative design, and codebase/external research |
| `discover-and-design`, `discover-and-design-simple` | Combined discovery + design shortcuts (standard and small changes) |
| `create-plan`, `review-plan`, `review-approach`, `review-epic` | Sequential planning and approach/plan/epic review |
| `create-worklog`, `execute-task`, `execution-orchestrator`, `review-code` | Sequential worklog, task execution, orchestration, and code review |
| `work-item` | Run one backlog item to its gate, block, or PR |
| `skill-sync` | Keep a Hermes agent's skill store synced with `dist/skills/hermes/` |

Retired parallel and team-mode skills are archived under `docs/investigations/2026-09-23-retired-parallel-execution/` ([ADR 0006](docs/adr/0006-retire-parallel-execution.md)).

### Agent Definitions (`agents/`)

Shared by T3 Code (`skills/delegate/role.mjs` + `delegate_task`) and terminal Pi (`pi-subagents`). The frontier pipeline uses the first six; the legacy sequential agents remain installed until Phase 2 cleanup (see [ADR 0007](docs/adr/0007-frontier-pipeline-on-pi.md)).

| Agent | Model Tier | Role |
|-------|-----------|------|
| `plan-author` | Frontier | Write and revise one plan and its diagram model |
| `implementer` | Frontier | Build a whole plan, tag code with `@pattern`, pass gates and model checks |
| `reviewer` | Frontier | Fresh-context review of an epic, a plan + model, or a diff against the approved model |
| `helper` | Fast | Scouting, gate runs, model checks at close, digests, sweeps |
| `researcher` | Execution | Web and external documentation research |
| `oracle` | Frontier (highest) | Read-only second opinion |
| `planner`, `plan-reviewer`, `code-reviewer` | Frontier | Legacy sequential roles (pending removal) |
| `worker`, `worker-high`, `worker-low`, `ui-worker` | Execution | General implementation |
| `vision` | Visual | Screenshot, mockup, and visual analysis |

Terminal Pi also installs `agents/preset.jsonc` defining three presets: **scope**, **run-plan**, and **run-epic**.

## Usage with Hermes

Hermes agents install the rendered Hermes tree (`dist/skills/hermes/*`) into their own skill directory once, then keep it synced via the `skill-sync` skill and `tools/sync-skills.mjs`. Entry point for any fresh Hermes session: `software-development` (see [docs/hermes/README.md](docs/hermes/README.md)).

## Usage without Nix

Canonical skills live in `skills/`; rendered per-harness trees live in `dist/skills/<harness>/` (`node tools/render-skills.mjs --write`). `agents/` and `docs/` are plain Markdown/JSON.

- **Pi (T3 Code or terminal):** copy `dist/skills/pi/*` to `~/.pi/agent/skills/` and `agents/*.md` to `~/.pi/agent/agents/`.
- **Hermes:** copy `dist/skills/hermes/*` into the agent's skill directory, then sync with `skill-sync`.
- **Claude Code:** reference rendered skill files from `.claude/` configuration.

## Core Principles

- **Skills define process, repos define specifics** — Skills know *what* to do; `AGENTS.md`, the pattern catalog, and `pr-review-hooks.md` define *how*.
- **Model-backed plans, approved from a tour** — The diagram model states what gets built and how it fits catalogued patterns; `plan.md` states why and what proves it; the human approves from a guided tour.
- **Code checked against the approved model** — Implementers tag code with `@pattern <id>` and run `model-check.mjs`; deviations are classified and re-approved when they cross the approval line.
- **Fresh-context review** — Reviewers always run in a fresh session with no shared author history.
- **Fast gates while building, full gates off the critical path** — T0/T1 checks run beside review; full gates verify the branch before handoff.
- **Everything in one directory** — One plan directory holds one unit of work (`plan.md`, model, `review.md`, `state.json`).

## License

MIT
