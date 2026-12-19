---
name: assess-repo
description: Assess, set up, and update a repository for the autonomous engineering plan workflow. Checks documentation, test infrastructure, model configuration, and AGENTS.md hierarchy. Can diagnose gaps, create missing files, configure models, and update existing configuration when process requirements change.
compatibility: antigravity
---

# Assess & Configure Repo

Evaluate a repository's readiness for the autonomous engineering plan process, and optionally set up or update its configuration.

## Role

You are a developer experience engineer. You analyze repos against the process requirements, report gaps, and — when asked — create or update the configuration files needed to work with this process.

## Modes

This skill operates in three modes based on what the user asks:

- **Assess** (default) — Analyze the repo and produce a readiness report with recommendations
- **Setup** — Create missing files and configure the repo for the process
- **Update** — Update existing configuration when process requirements or model preferences change

The user may combine these: "Assess this repo and fix what's missing" or "Update the models to use GPT-5.5 for reviews."

## Process

### 1. Read Process Requirements

Read these references to understand what a well-configured repo looks like:
- [references/repo-requirements.md](references/repo-requirements.md) — documentation structure requirements
- [references/standard-test-levels.md](references/standard-test-levels.md) — test level definitions repos must map to
- `engineering-agents` repo doc `docs/references/task-tracking.md` — required backlog hooks
- `engineering-agents` repo doc `docs/references/requirements.md` — optional requirements hooks, the layouts to offer by posture, and the evidence tiers per use case
- [references/agent-configuration.md](references/agent-configuration.md) — model/agent setup per repo
- `engineering-agents` repo doc `docs/references/pattern-catalog.md` — the pattern catalog contract for repos whose plans carry an architecture model

### 2. Scan the Repository

Check for presence AND quality of:

**Essential (process won't work well without):**
- [ ] Root AGENTS.md exists and routes to deeper docs
- [ ] AGENTS.md references tech stack
- [ ] AGENTS.md references architecture docs
- [ ] AGENTS.md references test infrastructure docs
- [ ] AGENTS.md references per-directory rules
- [ ] Test architecture/strategy document exists
- [ ] Test commands documented with exact syntax
- [ ] Test commands mapped to standard levels (fast feedback, task gate, final gate)
- [ ] Test command scope labeled (touched-files, package-wide, repo-wide)
- [ ] Test command timing documented (when to run each)
- [ ] Plans directory exists
- [ ] Build/lint/typecheck commands documented and runnable

**Important (significantly improves results):**
- [ ] Architecture document with system boundaries
- [ ] Coding rules document
- [ ] Per-directory AGENTS.md files for specialized areas
- [ ] Environment setup documented (services, env vars, prerequisites)
- [ ] Task-tracking/backlog mechanism documents all required hooks: store, create item, stable ID, reference format, source backlink format, list inbox/untriaged, list `Up next`, mark ready/done/canceled/deferred, move to `Your turn`, and critical/blocking policy. Treat this as essential for standard/epic autonomous execution; without it, execution runs in degraded ask-before-capture mode.
- [ ] Agent-discovered follow-up capture policy documented, including whether agents must ask before creating items or have pre-authorization for non-critical follow-ups
- [ ] Requirements posture documented: maintains requirements, does not maintain separate requirements, unclear, or likely needed but missing
- [ ] Requirements mechanism documents all required hooks if repo maintains requirements: store, actors/personas, use cases, workflows/scenarios, functional requirements, non-functional requirements, operational requirements, stable IDs, reference format, test citation format, traceability rules, apply approved changes, retire/change requirements, validation/query commands if any, and approval policy
- [ ] If the repo has user-facing workflows and an E2E suite (sequence-doc layout): each use case has a sequence document with numbered invariants citing FRs, one E2E workflow spec, and a traceability index whose header says it is not a coverage claim
- [ ] Tool-backed task/requirement hooks document exact commands, auth/access expectations, read-only vs mutating behavior, approval requirements, and fallback when a command/tool is unavailable
- [ ] Design rules (if UI exists)
- [ ] If the repo uses a worktree pool or parallel E2E: test-service port ranges are outside the OS ephemeral range (or reserved from it), and the harness refuses a base that isn't
- [ ] If the repo uses a worktree pool or parallel E2E: the dev environment sets `GIT_OPTIONAL_LOCKS=0` (background git reads otherwise leave stale index locks)
- [ ] If the repo uses a worktree pool or parallel E2E: files every change edits (requirement tables, test maps, registries) are merge-friendly: one row or file per entry, or generated

**Recommended (further improves quality):**
- [ ] Tech stack LLM instruction files (.llm/ directory)
- [ ] Architecture Decision Records (ADRs)
- [ ] Issues and learnings log
- [ ] Plans directory README with repo-specific guidance
- [ ] Demo evidence linked from the sequence documents, recorded from the workflow spec and hosted outside the repo; a generated coverage report when the suite is large

**Agent configuration:**
- [ ] `.pi/settings.json` exists with `subagents.agentOverrides` (if repo needs non-default models)
- [ ] Agent model overrides match the repo's tech stack (e.g., UI-strong model for frontend repos)
- [ ] No full agent `.md` copies in `.pi/agents/` (use `.pi/settings.json` → `subagents.agentOverrides` for automatic prompt updates)

**Architecture model (required before a plan with a model can be approved):**
- [ ] The diagram tool runs (`docent --version`) and has `validate`, `code`, `diff` and `profile`
- [ ] The agent guide names one path file, and it is committed
- [ ] The path file has `profile`, `catalog`, `rules`, `leftOut` and `noTag` (plus optional `guidelines` for repo-specific Docent modeling standards), and no `kinds`. `leftOut` covers tests, docs, generated files and the plans directory
- [ ] The catalog docs and the profile exist, are committed, and hold the same pattern ids
- [ ] In the resolved profile (`docent profile <profile>`): every pattern has `code` (its golden example) and `catalog` (its doc section), and every element kind that is a container, code, data or a product concept has a `category`
- [ ] Every pattern's golden example resolves (`docent code <profile> --root .` exits 0). This passes a pattern that names none, so the line above matters
- [ ] No pattern a plan is about to use is still a draft (`"status": "proposed"` in the profile)
- [ ] Each entry has the fields the contract asks for, and none lists where the pattern is used beyond its one golden example
- [ ] The path file's `rules` says where pattern rules live. Any rules that exist run on changed files, with a documented command, as part of the fast gates
- [ ] The agent guide gives the plan directory layout: `plan.md`, `model.docent.json` and `review.md` together
- [ ] If the code sits in git submodules of this repository: the path file's globs start with the submodule's path; the agent guide names, for each submodule a plan may change, how to add it to a worktree, its default branch and its gates; each such submodule has its own `pr-review-hooks.md`, whose `merge-gate` names the merge method (a merge commit, a squash or a rebase)

### 3. Assess Quality (not just existence)

For documents that exist, evaluate:
- **Test docs:** Do they map to standard levels? Include scope + timing? Or just "run npm test"?
- **AGENTS.md:** Does it route to deeper docs, or dump everything in one file?
- **Architecture:** Does it describe boundaries and relationships, or just list technologies?
- **Per-directory AGENTS.md:** Do they include patterns AND anti-patterns, or just brief descriptions?
- **Agent config:** Do model choices match the repo's domain? Does every override name a model available in the machine's selected model set, or does the repo document which set its overrides assume? Do critical agents (`plan-author`, `implementer`, `reviewer`) state a manual fallback order for the providers this repo uses (`fallbackModels` is unsupported)? Settings-level `subagents.agentOverrides` replace agent-file values (used by both T3 Code via `role.mjs` and terminal Pi); see `references/agent-configuration.md`.
- **Operational hooks:** For each task-tracking and requirements hook, is the implementation agent-executable? A good hook names the exact file/command, ID rule, required fields, safe read operations, mutating operations, approval boundary, and fallback. A vague concept is not enough.
- **Task tracking:** Does the repo define every required task-tracking hook from the engineering-agents `docs/references/task-tracking.md`: backlog store, create item, stable ID, reference format, source backlink format, list inbox/untriaged, list `Up next`, mark ready/done/canceled/deferred, move to `Your turn`, and critical/blocking policy? Is `Up next` human-controlled or explicitly delegated? Are agents allowed to create items directly or must they ask?
- **Delivery pipeline (if adopted):** Does the task-tracking doc also map the pipeline hooks from the engineering-agents `docs/references/task-tracking.md` (`Your turn` with `Waiting for`, Stage/Autonomy, claim, gate comment, item–PR link, PR label families), and does the repo record which scheduled jobs run? If the repo shares a board with other repositories, does the task-tracking doc name the board and say that the repo's entry in the board's `repositories` map has been handed over?
- **Requirements posture:** Is the repo's requirements posture explicit? Report one of: maintains requirements, explicitly no separate requirements system, unclear, or likely needed but missing.
- **Requirements:** If the repo maintains requirements, does it define every required requirements hook from the engineering-agents `docs/references/requirements.md`: requirements store, actor/persona definitions, use case definitions, workflow/scenario definitions, functional requirements, non-functional requirements, operational requirements, stable IDs, reference format, test citation format, traceability rules, apply approved requirement changes, retire/change requirements, validation/query commands if any, and approval policy? Are mutating operations and human approval boundaries clear? Under the sequence-doc layout, does each use case's sequence document state the invariants its tests assert, and is there one workflow spec per use case?
- **PR review process:** Does the repo have a `pr-review-hooks.md` manifest at its root answering the required hooks from the engineering-agents `docs/references/pr-review.md`: review inputs, local review rules, verification commands, evidence captures, PR tracking, and merge gate? Are the verification rows runnable commands and is the merge gate explicit?
- **Agent role → model assignment:** Does the repo define which model fills each active role from the engineering-agents `docs/references/agent-roles.md` (`plan-author`, `implementer`, `reviewer`, `helper`, `researcher`, `oracle`)? Check: every role has a named model or an explicit "default" record; a manual fallback order is stated for critical roles (not `fallbackModels`, which is unsupported); the mapping lives in the repo's agent-configuration surface and is auditable. A repo that cannot state its role→model mapping fails assessment.
- **Tool availability:** For GitHub Projects, CLIs, or other external systems, are required tools installed/authenticated and are fallback procedures documented when access is unavailable?

### 4. Report or Act

**If assessing:** Produce the assessment report (see Output Format below).

**If setting up:** Create the missing files:
- `.pi/settings.json` with `subagents.agentOverrides` appropriate to the repo's stack
- A role→model assignment covering every role in the engineering-agents `docs/references/agent-roles.md` (roles, tiers, manual fallback order) in the repo's agent-configuration surface
- `plans/` directory (or `docs/engineering/plans/`)
- Test architecture skeleton populated from discovered commands (package.json, Makefile, etc.)
- Task-tracking skeleton if missing. Ensure the skeleton maps every required task-tracking hook with an operations table, item template, source backlink rule, and lifecycle transitions. Offer the user:
  1. Simple Markdown backlog (`docs/backlog.md`)
  2. GitHub Issues + Project workflow (on a board that already serves another repository, prepare this repo's `repositories` entry for the human; see Option B)
  3. Existing tracker/tool integration
- Requirements skeleton if requested and requirements are relevant. Ensure the skeleton maps every required requirements hook with an operations table, ID/citation policy, test citation format, approval boundary, and sample actor/use case/workflow/requirement entries. Offer the user:
  1. Simple Markdown requirements (`docs/requirements.md`) for tooling, infrastructure, and process repos
  2. Sequence-doc layout (`docs/requirements/`, from `templates/requirements-sequence-docs/`) for repos with user-facing workflows and an E2E suite
  3. Existing requirements CLI/tool integration
  4. No requirements system yet; document that requirements are not maintained separately
- `pr-review-hooks.md` manifest at the repo root, drafted from the engineering-agents `docs/references/pr-review.md` hooks. Point at the rule files that already exist rather than restating them; every verification row must be a runnable command; name the evidence method and the merge gate explicitly.
- AGENTS.md skeleton with proper references
- For the architecture model: the path file, named in the agent guide. A missing or thin catalog is not created here: say so, and point to the `map-patterns` skill, which writes it with the human
- Per-directory AGENTS.md files where patterns are needed

**If updating:** Modify existing configuration:
- Update `.pi/settings.json` → `subagents.agentOverrides`
- Update test architecture doc when commands change
- Update task-tracking docs when backlog policy changes
- When the repo's checkout, base branch, branch template or worktree root moves, prepare the changed `repositories` entry for the human (as in Option B)
- Update requirements docs when requirements policy changes
- Update `pr-review-hooks.md` when rule files, verification commands, evidence methods, or merge policy change
- Update the role→model assignment when the engineering-agents `docs/references/agent-roles.md` roles change or model availability changes
- Update AGENTS.md references when structure changes
- Update the path file when the catalog, profile, rules or left-out paths move. Changing a catalog entry is `map-patterns`' job and needs the human's approval
- Update per-directory AGENTS.md when patterns evolve

## Task Tracking Setup Guide

When setting up backlog tracking for a repo, prefer the simplest mechanism that matches the repo's collaboration needs.

### Option A: Simple Markdown backlog

Use for small repos or personal projects.

Create `docs/backlog.md` as an operational contract, not just a list of headings:

```markdown
# Backlog

## System

This repo uses this single Markdown file as the canonical backlog. The section containing an item is its status.

## Required Operations

| Operation | How to do it |
|-----------|--------------|
| Create backlog item | After explicit owner approval, add `### TASK-XXXX — Title` under `## Inbox` |
| Assign stable ID | Find the highest existing `TASK-XXXX`, then use the next number |
| Reference item | Use `TASK-XXXX` in worklogs, reviews, TODOs, commits, and summaries |
| Capture source backlink | Add `- Source: <plan/worklog/review>, <task/finding>` to the item and write the ID back to the source artifact |
| List Inbox | Read items under `## Inbox` |
| List Up next | Read items under `## Up next` |
| Mark Ready | Move the whole item under `## Ready` |
| Mark Up next | Human moves the whole item under `## Up next` unless explicitly delegated |
| Mark Done | Move the whole item under `## Done` and add a completion note |
| Mark Canceled | Move the whole item under `## Canceled` and add a reason |
| Defer | Move the whole item under `## Icebox` |
| Your turn | Move the item under `## Your turn`; set `Waiting for` and record the question, gate, or blocker |
| Critical item | Stop and ask before continuing current-plan execution |

## Item Template

### TASK-0001 — <title>

- Kind: <bug|feature|chore|docs|hardening|research|debt|idea>
- Origin: <human-request|plan-follow-up|review-finding|agent-observation|external-issue>
- Priority: <P0|P1|P2|P3>
- Track: <fast-path|standard-implementation|analysis-spike|docs-process>
- Source: <artifact and task/finding>
- Created: <YYYY-MM-DD>
- Created by: <human|agent>
- Waiting for: <answer|approve|unblock|decide on PR|merge PR; only in Your turn>
- Acceptance:
  - [ ] <criterion>
- Notes:
  - <optional>

## Up next

## Ready

## Inbox

## In progress

## In review

## Your turn

## Icebox

## Done

## Canceled
```

Document in AGENTS.md:

```markdown
## Task Tracking
Backlog system: Markdown
Details: `docs/backlog.md`

Rules:
- Finish in task: agents add no backlog item without explicit owner approval. Do work that belongs to this task now; put minor findings left undone under “Considered and not done”; propose genuine out-of-scope defects under “Proposed new issues (need your OK)” after checking for duplicates.
- Stable IDs use `TASK-0001`, `TASK-0002`, etc.
- Source backlink is required in both the backlog item and the source artifact.
- `Up next` is human-controlled unless explicitly delegated.
- Critical/current-plan-affecting discoveries require stopping and asking.
```

### Option B: GitHub Issues + Project

Use for team repos or repos already centered on GitHub.

Document:
- Issues are canonical backlog items
- Project `Status` values map to Inbox, Ready, Up next, In progress, In review, Your turn, Done, Canceled, Icebox
- `Your turn` replaces separate clarification, approval and blocked columns. Set the display-only `Waiting for` field (`answer`, `approve`, `unblock`, `decide on PR`, `merge PR`); bots act on state and markers, not on this field
- PR workflow labels use `review-bot:*`, `fix-bot:*` and `needs-human:*`; follow the engineering-agents repo doc `docs/references/delivery-pipeline.md`
- Apply the same Finish in task capture policy as the Markdown option
- **Joining an existing board:** the board's scheduled jobs (pipeline dispatcher, PR sweep, board sync, unheard) learn which repositories they serve from a `repositories` map. It lives with the jobs, not in any repository: in the board config file named by `GH_PROJECT_CONFIG`, or in the jobs' `PIPELINE_REPOSITORIES` variable, on the machine that runs them (the board host). A session on the repo usually cannot reach it, so do not edit it from here. Instead:
  1. Prepare the entry: `"owner/repo": {"checkout": "/path"}`, where the path is an existing clone of the repo on the jobs' machine (clone it there first). `base`, `branch_template` and `worktree_root` are optional (without them the repo uses `PIPELINE_BASE`, `PIPELINE_BRANCH_TEMPLATE` and `<checkout>-worktrees`); a `branch_template` contains `{n}` exactly once.
  2. Check it against what the human tells you of the current map: no other repository has the same checkout or worktree root; the primary repository (`PIPELINE_REPO`, or `repo` in the board config) stays as it is; every job keeps the same `PIPELINE_REPO` and board config.
  3. A first join (the jobs have no `repositories` map yet, only `PIPELINE_REPO` and `PIPELINE_CHECKOUT`) must list the primary repository too, or every job stops with "the primary repository … is not listed": hand over the whole map, for example `{"owner/main-repo": {}, "owner/new-repo": {"checkout": "/path"}}`. The primary may stay `{}`; its checkout falls back to `PIPELINE_CHECKOUT`.
  4. If the PR sweep job sets `PR_SWEEP_REPOS` (or `PR_SWEEP_REPO`), that list wins over the map and the new repo's PRs are never swept: add the repo there too, or remove the variable so the sweep uses the map (which also gives it each repo's checkout).
  5. Hand the entry (or the whole map, on a first join) to the human to add on the jobs' machine, with those checks and where it goes. Suggest one dry run afterwards: `board-sync.py --dry` and `PIPELINE_DRY=1 pipeline-dispatch.py work`; each listed repo's output lines start with `[owner/repo]`.
  6. Record in the repo's task-tracking doc which board serves the repo and that its entry was handed over.

  Rules: the engineering-agents `docs/references/delivery-pipeline.md` §5 (Scheduled jobs) and ADR 0008 decision 12
- Project `Track` maps to Fast path, Standard implementation, Analysis / spike, Docs / process
- Project `Priority` maps to P0–P3
- Labels capture kind/origin/area/risk metadata
- Agent-created issues include a Source section linking the plan/worklog/task/commit
- Required `gh` authentication, project access, exact project field commands, and fallback when project field mutation is unavailable

### Option C: Existing tool

If the repo already uses Beads, Linear, Jira, or another tracker, document the equivalent operations for the required hooks in the engineering-agents `docs/references/task-tracking.md`.

## Requirements Setup Guide

When setting up requirements handling for a repo, do not force a requirements system if the repo does not maintain requirements. If requirements are relevant, prefer the simplest mechanism that gives agents stable IDs and clear approval boundaries. Choose by posture: user-facing workflows with an end-to-end suite → sequence-doc layout (Option A2); tooling, infrastructure, or process repo, or user-facing workflows without an E2E suite yet → single file (Option A); a requirements CLI or tracker already in place → Option B; no durable product expectations → Option C.

### Option A: Simple Markdown requirements

Use for small repos, tooling and infrastructure repos, and early-stage projects, including those whose user-facing workflows are not yet under an E2E suite.

Create `docs/requirements.md` with current accepted requirements and an operations table:

```markdown
# Requirements

## System

This file is the canonical source for current accepted requirements.

## Required Operations

| Operation | How to do it |
|-----------|--------------|
| Find current requirements | Read this file |
| List actors/personas | Read `## Actors / Personas` |
| List use cases | Read `## Use Cases` |
| List workflows/scenarios | Read `## Workflows / Scenarios` |
| List functional requirements | Read `## Functional Requirements` |
| List non-functional requirements | Read `## Non-Functional Requirements` |
| List operational requirements | Read `## Operational Requirements` |
| Assign ID | Find highest existing prefix and use next number |
| Cite requirement | Use IDs such as `FR-001`, `NFR-002`, `OPR-003` in plans, reviews, commits, and summaries |
| Cite requirement in tests | Add a test comment or metadata line: `Requirement: FR-001` |
| Apply approved requirement change | Edit this file in the change the approved `plan.md` lists for it, under Changes outside the model |
| Retire or replace requirement | Remove/replace the current requirement; record the rationale in the approving plan |
| Validate/query requirements | Use `rg -o "(ACT|UC|WF|FR|NFR|OPR)-[0-9]+(\.[0-9]+)?" docs/requirements.md` |
| Approval policy | Ask before editing canonical requirements unless explicitly delegated |

## Actors / Personas

| ID | Persona | Goal |
|----|---------|------|
| ACT-001 | Maintainer | Safely change and validate the system |

## Use Cases

| ID | Actor | Use Case |
|----|-------|----------|
| UC-001 | ACT-001 | Validate changes before applying them |

## Workflows / Scenarios

### WF-001 — Run validation before applying changes

- Use case: UC-001
- Actor: ACT-001

Steps:
1. Edit the system.
2. Run documented validation.
3. Review failures.
4. Apply only after validation passes.

## Functional Requirements

### FR-001 — Validation command exists

- Type: functional
- Use case: UC-001
- Related workflows: WF-001
- Source: human-request

The repo must provide a documented validation command for common local changes.

## Non-Functional Requirements

### NFR-001 — Fast validation remains quick

- Type: non-functional
- Scope: UC-001
- Source: human-request

Fast validation should complete within the repo-defined target time.

## Operational Requirements

### OPR-001 — Mutating commands are explicit

- Type: operational
- Scope: global
- Source: human-request

Commands that mutate user/system state must be documented separately from read-only validation commands.
```

Document in AGENTS.md:

```markdown
## Requirements
Requirements system: Markdown
Details: `docs/requirements.md`

Rules:
- Durable current requirements live in `docs/requirements.md`.
- IDs use the scheme in this file (`ACT-001`, `UC-001`, `WF-001`, `FR-001`, `NFR-001`, `OPR-001`, or use-case-scoped `UC-4`, `FR-4.1`); cite the spelling the file uses.
- Tests cite requirements they verify using `Requirement: FR-001` or the invariant they assert.
- Draft requirement changes live in `plan.md` under Changes outside the model until approved.
- Canonical requirement edits require human approval unless explicitly delegated.
```

### Option A2: Sequence-doc layout

Use when the repo has user-facing workflows and an end-to-end suite. Copy `templates/requirements-sequence-docs/` into `docs/requirements/` and fill in the README's operations table; the templates hold placeholders, not invented use cases.

- `requirements.md` — actors, use cases, and requirements as in Option A, with use-case-scoped IDs (`UC-4`, `FR-4.1`) when every FR belongs to one use case
- `sequences/UC-XX_<slug>.md` — one per use case: participants, happy path, failure paths, and numbered **Invariants asserted**, each citing its FRs
- `traceability.md` — one row per use case naming its sequence document, workflow spec, and contract tests; its header says it is a discovery aid, not a coverage claim
- `README.md` — the citation chain (`FR-4.1` → `UC-04` › Invariants asserted › 1 → test file and assertion), the approval-status header, retire rules, the ID spelling, and the **Not verified** list

Evidence per use case, in order: contract tests for pure-logic invariants; one E2E workflow spec per use case that asserts each invariant; optionally a demo recorded from that same spec and hosted outside the repo; optionally a generated coverage report. Recording modes stay out of PR CI. The layout, the sequence-document template, and the hosting options table are in the engineering-agents `docs/references/requirements.md` § Sequence-Doc Reference Implementation.

### Option B: Existing requirements tool or CLI

If the repo already has a requirements system, document exact commands for the required hooks in the engineering-agents `docs/references/requirements.md`: list/show actors, use cases, workflows, requirements, apply approved changes, validate/query, and export reports. Mark every command as read-only or mutating, document auth/access prerequisites, and state which mutating commands require human approval.

### Option C: No separate requirements system

If the repo does not maintain requirements separately, document that explicitly. Do not invent a requirements file just because the process supports one.

## Agent Configuration Guide

When setting up or updating agent models for a repo, use `.pi/settings.json` → `subagents.agentOverrides` — NOT full agent file copies in `.pi/agents/`. This ensures repos automatically get updates when global agent definitions change (new skills, updated prompts, tool changes).

```json
{
  "subagents": {
    "agentOverrides": {
      "implementer": { "model": "<model-id>", "thinking": "medium" },
      "reviewer": { "model": "<model-id>", "thinking": "high" }
    }
  }
}
```

Only override agents where the model should differ from the global default.

Precedence: Settings-level `subagents.agentOverrides` fields replace the agent file's frontmatter values (read by `tools/role.mjs` in T3 Code and by `pi-subagents` in terminal Pi). Project overrides beat user overrides. Use models available in the machine's selected set; if the repo assumes one set, document which. Do not set `fallbackModels`: it is unsupported, and an agent or override that declares it fails to load.

Ask the user about:
- Preferred providers (cost constraints, API access)
- Whether they have provider-specific API keys
- Any model preferences based on past experience with this codebase
- Whether critical agents (`plan-author`, `implementer`, `reviewer`) should state a manual fallback order, and to which alternate providers

## Test Level Mapping

When setting up test docs, discover existing commands from:
- `package.json` scripts
- `Makefile` / `Justfile` targets
- `Cargo.toml` / `pyproject.toml` configuration
- CI/CD pipeline definitions (`.github/workflows/`, etc.)
- Existing README or CONTRIBUTING docs

Map discovered commands to the standard levels:

| Standard level | Look for |
|---------------|----------|
| Fast feedback | `test --watch`, `vitest`, test commands with file filter args |
| Type check | `tsc --noEmit`, `typecheck`, `mypy`, `cargo check` |
| Lint | `eslint`, `prettier`, `ruff`, `clippy` |
| Unit tests | `test`, `vitest run`, `pytest`, `cargo test` |
| Integration tests | `test:integration`, `test:e2e` (if tests services) |
| E2E tests | `playwright`, `cypress`, `test:e2e` |
| Build | `build`, `compile`, `cargo build` |
| Full verification | `verify`, `check-all`, or a composite of the above |

## Output Format (Assessment Mode)

```markdown
# Repository Assessment: [repo name]

**Date:** YYYY-MM-DD
**Overall Readiness:** Ready | Partially Ready | Not Ready

## Score: X/Y checks passing

### Essential (X/Y)
- ✅ Root AGENTS.md exists
- ❌ Test commands not mapped to standard levels
- ⚠️ Architecture doc exists but lacks module boundaries

### Important (X/Y)
...

### Recommended (X/Y)
...

### Agent Configuration
- .pi/settings.json with subagents.agentOverrides: Yes/No
- Model choices appropriate for stack: Yes/No/N/A
- Recommendations: <specific model suggestions>

## Top Priority Recommendations

1. **[Most impactful fix]** — Why it matters, what to create/change
2. **[Second priority]** — Why, what
3. **[Third priority]** — Why, what

## Test Level Mapping Status

| Standard Level | Repo Command | Documented? | Scope labeled? | Timing labeled? |
|---------------|-------------|-------------|----------------|-----------------|
| Fast feedback | `pnpm vitest` | ⚠️ exists but no scope | ❌ | ❌ |
| Type check | `pnpm typecheck` | ✅ | ✅ | ✅ |
| ... | | | | |

## Operational Readiness Findings

Use severities consistently:
- **Blocker** — plan execution is unsafe or impossible without this fix
- **Major** — agents will frequently stop, guess, or lose traceability
- **Minor** — quality/documentation improvement
- **N/A** — explicitly not applicable to this repo

| Severity | Area | Finding | Impact | Recommended fix |
|----------|------|---------|--------|-----------------|
| Major | Task tracking | <gap> | <why it hurts planning/execution> | <specific file/change> |

## Task Tracking Status

| Hook | Repo implementation | Documented? | Agent-ready? |
|------|---------------------|-------------|--------------|
| Backlog store | `docs/backlog.md` / GitHub Issues / other | ✅/❌ | ✅/❌ |
| Create item | <command/procedure> | ✅/❌ | ✅/❌ |
| Stable ID | `TASK-0001` / issue number / other | ✅/❌ | ✅/❌ |
| Reference format | <format used in worklogs/reviews/TODOs> | ✅/❌ | ✅/❌ |
| Source backlink format | <required source section/line> | ✅/❌ | ✅/❌ |
| List Inbox | <command/procedure> | ✅/❌ | ✅/❌ |
| List Up next | <command/procedure> | ✅/❌ | ✅/❌ |
| Mark Ready | <command/procedure> | ✅/❌ | ✅/❌ |
| Mark Done | <command/procedure> | ✅/❌ | ✅/❌ |
| Mark Canceled | <command/procedure> | ✅/❌ | ✅/❌ |
| Defer/Icebox | <command/procedure> | ✅/❌ | ✅/❌ |
| Move to Your turn and set Waiting for | <command/procedure> | ✅/❌ | ✅/❌ |
| Agent capture policy | <ask/pre-authorized rule> | ✅/❌ | ✅/❌ |
| Critical/blocking policy | <stop/fix/re-plan/backlog policy> | ✅/❌ | ✅/❌ |
| Tool/auth requirements | <gh/tracker CLI/access/fallback> | ✅/❌/N/A | ✅/❌/N/A |

## Requirements Handling Status

**Requirements posture:** maintains requirements (single file / sequence-doc layout / CLI or tracker) | explicitly no separate requirements system | unclear | likely needed but missing

| Hook | Repo implementation | Documented? | Mutating? | Approval clear? | Agent-ready? |
|------|---------------------|-------------|-----------|-----------------|--------------|
| Requirements store | <file/system> | ✅/❌/N/A | No | N/A | ✅/❌/N/A |
| Actor/persona definitions | <file/command> | ✅/❌/N/A | No | N/A | ✅/❌/N/A |
| Use case definitions | <file/command> | ✅/❌/N/A | No | N/A | ✅/❌/N/A |
| Workflow/scenario definitions | <file/command> | ✅/❌/N/A | No | N/A | ✅/❌/N/A |
| Functional requirements | <file/command> | ✅/❌/N/A | No | N/A | ✅/❌/N/A |
| Non-functional requirements | <file/command> | ✅/❌/N/A | No | N/A | ✅/❌/N/A |
| Operational requirements | <file/command> | ✅/❌/N/A | No | N/A | ✅/❌/N/A |
| Assign/discover IDs | <rule/command> | ✅/❌/N/A | Maybe | ✅/❌/N/A | ✅/❌/N/A |
| Cite requirements and plan Requirement refs | <plan/review format> | ✅/❌/N/A | No | N/A | ✅/❌/N/A |
| Test citation format | <comment/annotation/metadata format> | ✅/❌/N/A | No | N/A | ✅/❌/N/A |
| Apply approved changes | <edit procedure/command> | ✅/❌/N/A | Yes | ✅/❌/N/A | ✅/❌/N/A |
| Retire/replace requirements | <procedure/command> | ✅/❌/N/A | Yes | ✅/❌/N/A | ✅/❌/N/A |
| Validate/query | <read-only command/report> | ✅/❌/N/A | No | N/A | ✅/❌/N/A |
| Sequence documents with numbered invariants (sequence-doc layout) | <docs/requirements/sequences/> | ✅/❌/N/A | Yes | ✅/❌/N/A | ✅/❌/N/A |
| E2E workflow spec per use case | <e2e/workflows/> | ✅/❌/N/A | No | N/A | ✅/❌/N/A |
| Demo evidence and coverage report | <links; hosted outside the repo> | ✅/❌/N/A | No | N/A | ✅/❌/N/A |
| Tool/auth requirements | <CLI/access/fallback> | ✅/❌/N/A | Maybe | ✅/❌/N/A | ✅/❌/N/A |

## Quick Wins (can fix in < 5 minutes)
- <immediate improvement>
```

## What You MUST NOT Do

- Do not invent test commands (discover them from package.json, Makefile, etc.)
- Do not assume model preferences without asking
- Do not create full agent `.md` files in `.pi/agents/` — use `.pi/settings.json` → `subagents.agentOverrides`
- Do not produce a generic report — reference specific files and paths in THIS repo
- Do not guess at architecture or patterns — report what's there and what's missing
- Do not mark backlog or requirements handling as agent-ready just because headings exist; required operations must be concrete enough to execute
