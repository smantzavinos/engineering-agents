# Agent Roles

The harness-neutral inventory of agent roles in this repo's **Frontier Pipeline**
([ADR 0007](../adr/0007-frontier-pipeline-on-pi.md),
[ADR 0012](../adr/0012-frontier-pipeline-everywhere.md)): who does what across
planning, implementation, and review, and the independence rules between them.
Per-repo model assignments are a repo hook (see "Per-repo model assignment"
below).

## The roles

### Frontier pipeline roles (Pi + T3 Code — canonical)

Pi runs the [Frontier Pipeline](../frontier-pipeline.md) with these roles, under
T3 Code (`delegate_task` + `tools/role.mjs`) or in a terminal (`pi-subagents`);
[ADR 0009](../adr/0009-delegation-through-t3.md). The launch recipe,
`launching-a-role.md`, and the resolver, `tools/role.mjs`, are installed with
every skill that launches roles.

| Role | Responsibility | Session |
|---|---|---|
| Orchestrator (`scope`, `work-item`, `run-plan`, `run-epic`) | Sequences work, maintains `state.json`, shows the tour or posts gates, records approvals, decides; never plans, implements, or reviews. | Human-started or dispatched session |
| `plan-author` | Writes `plan.md` and `model.docent.json` against the pattern catalog; revises from review findings. | Owns plan until approved |
| `implementer` | Builds the full approved plan, tags code with `@pattern`, passes model checks and fast gates, fixes findings. | Owns code until approved |
| `reviewer` | Fresh-context review of an epic, plan + model, or diff against the approved model; owns the verdict on model checks. | Always fresh |
| `helper` | Read-heavy scouts, T1/full gate runs, close-out model checks, digests, sweeps. | Fresh, fast model |
| `researcher` | Web and external documentation research. | Fresh |
| `oracle` | Read-only second opinion and tie-breaking escalations. | Fresh, highest tier |

### Historical sequential pipeline roles *(Retired — ADR 0012)*

Kept only for reading older historical plans that predated ADR 0012:

| # | Role | Stage(s) | Responsibility | Tier |
|---|------|----------|----------------|------|
| 1 | Orchestrator | all | Led brief/approach, dispatched tasks, ran verification on host. | high |
| 2 | Researcher | research | Investigated codebase into findings files. | low |
| 3 | Planner / contract author | plan | Decomposed tasks and authored failing contract tests. | high |
| 4 | Reviewer | approach, plan, code, PR | Reviewed stage artifacts; never its own session lineage. | high |
| 5 | Fresh reviewer | final review | Full-diff review with no prior context. | high |
| 6 | Implementer, high tier | execute | Executed high-tier tasks. | high |
| 7 | Implementer, low tier | execute | Executed low-tier tasks. | low |
| 8 | Visual implementer *(optional)* | execute (UI) | UI-specialized implementation tasks. | high |

## Independence rules

- A reviewer must not review artifacts authored by its own session or
  lineage. Every `reviewer` pass runs in a **fresh session** with no prior
  author or implementer history.
- Verification runs on the host or a dedicated `helper` (never trusted from
  the implementer's report alone).

## Per-repo model assignment (required hook)

Every repo consuming this process **must document which model fills each
role**, because the right assignment is stack- and budget-specific. The
repo records this in its agent-configuration surface (`.pi/settings.json`
→ `subagents.agentOverrides`, read by T3 `tools/role.mjs` and terminal
`pi-subagents`), and `skills/assess-repo` checks for it during assessment:

- every active Frontier role (`plan-author`, `implementer`, `reviewer`,
  `helper`, `researcher`, `oracle`) has a named model (or an explicit
  "default" record);
- critical roles (`plan-author`, `implementer`, `reviewer`) state a manual
  fallback order (the next model to re-dispatch when the primary is
  unavailable). Do not configure `fallbackModels`: it is unsupported, and an
  agent file or override that declares it fails to load;
- the assignment is auditable — a reviewer can tell from repo config alone
  which model reviewed the code.

A repo that cannot state its role→model mapping fails assessment. The
mapping lives in the repo, not here: this document defines the roles; the
repo defines who plays them.
