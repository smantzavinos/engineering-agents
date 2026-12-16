# Task Tracking and Backlog Capture

This reference defines the process-level contract for tracking work outside the currently active plan. It defines **what** repos must support; each repo defines **how** those operations are implemented.

The model mirrors test levels: the process defines common concepts and required hooks, while a repo maps them to Markdown, GitHub Issues, Beads, Jira, Linear, or another store.

---

## Core Boundary

### Current-plan tasks

Current-plan tasks live in the active plan artifacts:

- `plan.md` — planned implementation task graph
- `worklog.md` — current execution state and task-by-task evidence

Agents must not silently add new tasks to the current plan or worklog task list during execution.

### Backlog items

Backlog items are work outside the current plan. They may be discovered during discovery, design, implementation, review, or normal repo maintenance.

Examples:

- a non-blocking hardening idea discovered while implementing T3
- a future feature intentionally excluded from the current brief
- a review suggestion that is useful but not required for the current plan to pass
- an unrelated pre-existing failure found during baseline gate audit

Backlog items are stored using the repo's documented task-tracking mechanism.

---

## Required Repo Hooks

Every repo using this process should document the following hooks in `AGENTS.md`, a task-tracking doc, or equivalent repo guidance.

| Hook | Required question answered |
|------|----------------------------|
| Backlog store | Where do backlog items live? |
| Create item | How does an agent add a new backlog item? |
| Stable ID | How is a repo-unique item ID assigned or discovered? |
| Reference format | How should artifacts reference backlog items? |
| Source backlink format | How does a backlog item point back to the plan/worklog/review/commit that created it, and how does the source artifact record the created ID? |
| List inbox | How does an agent find untriaged captured work? |
| List up next | How does an agent find human-approved next work? |
| Mark ready/done/canceled/deferred/blocked | How are lifecycle transitions recorded? |
| Agent capture policy | Default: agents create no items without explicit owner approval ("Finish in task") |
| Critical/blocking policy | What should an agent do when the item may affect current-plan correctness or safety? |
| Tool/auth/fallback | What tool access is required, which operations mutate state, and what should agents do if the tool is unavailable? |

Repos that run the [Delivery Pipeline](delivery-pipeline.md) also document
that doc's [required repo hooks](delivery-pipeline.md#required-repo-hooks).
Agents perform every tracker operation through the `backlog` skill, which
reads the repo's mapping and holds the rules.

Repos may implement these hooks with files, issue trackers, CLIs, project boards, labels, or any other durable system.

---

## Minimum Item Contract

Every backlog item created by an agent must have, or be created in a system that assigns, these concepts:

| Concept | Purpose |
|---------|---------|
| Stable ID | Allows worklogs, reviews, commits, and search to reference the item |
| Title | Short actionable summary |
| Status or queue location | Indicates whether the item is inbox, ready, up next, blocked, done, etc. |
| Source backlink | Identifies where the item came from when agent-created from another artifact |

The stable ID must appear both in the backlog item and in the source artifact that created it.

Example worklog reference:

```md
Created backlog item TASK-0042: Add malformed config regression tests.
```

Example issue/work item source backlink:

```md
Source: `plans/config-validation/worklog.md`, T3
```

This makes the item traceable with normal repo search:

```bash
rg TASK-0042
```

---

## Recommended Vocabulary

Repos do not have to store these as literal fields, but they should map their tracking system to these concepts when possible.

### Status / queue state

![Backlog workflow](assets/backlog_process.svg)

| Status | Meaning |
|--------|---------|
| `Inbox` | Open intake — anyone can file here; defaults to `Driver = Human`; no bot acts on it until a lead accepts it into `Backlog` |
| `Backlog` | Lead-accepted work waiting to be shaped. `Driver = Bot` leaf issues here are triaged automatically; `Driver = Human` items are refined by developers |
| `Ready` | **Shaped & actionable pool** — meets the Definition of Ready (clear problem, scope, acceptance criteria). Not yet committed to active work; bots stop here and never pull directly from `Ready` |
| `Up next` | **Committed / prioritized short queue** — team lead or owner selects from `Ready`. Pull-next queue for `Driver = Human`; explicit "go" switch for `Driver = Bot` |
| `In progress` | Actively being worked. `Driver = Human` cards are tracked for visibility only (never consume bot WIP slots or trigger bot orphan detection); `Driver = Bot` cards run under the dispatcher's WIP limit |
| `In review` | PR is open for review. For `Driver = Human` leaf items, `board-sync` auto-moves `In progress → In review` when a linked non-draft PR opens (draft PRs stay `In progress`) |
| `Your turn` | **Bot pause bucket** — a bot needs a person to answer questions, approve a gate (plan, findings, escalation; see [Delivery Pipeline](delivery-pipeline.md#3-gate-protocol)), unblock a bot, decide on a PR, or merge it. The display-only `Waiting for` field says which (`💬 answer`, `👍 approve`, `🛠️ unblock`, `⚖️ decide on PR`, `🔀 merge PR`; `⏳ Bot's turn` once a valid reply waits for the dispatcher); bots never read it. Human-driven blocked items stay in `In progress` with the `blocked` label instead |
| `Later` (`Icebox` internally) | Intentionally deferred; inactive for both humans and bots |
| `Done` | Completed |
| `Canceled` | Explicitly closed without implementation |

`Ready` and `Up next` are intentionally distinct:

- **`Ready`** answers *"Is this clear enough to work on?"* — developers and the triage bot move shaped items here and stop.
- **`Up next`** answers *"Are we committing to build this next?"* — only the team lead or owner moves items from `Ready` to `Up next`.

### Driver (dual-mode execution)

`Driver` is an orthogonal single-select field on the board that separates **who drives the card** from **where it sits in the lifecycle**:

| Driver | Meaning |
|--------|---------|
| `Human` (default) | Driven by a developer (including with interactive AI tools). Unattended pipeline bots never triage, pick up, count toward bot WIP, or flag `In progress` cards as orphans. Developers can still opt any PR into bot review/fix via labels (`review-bot:queued`, `fix-bot:queued`) or comments (`/devbot review`, `/devbot fix`) |
| `Bot` | Driven by unattended pipeline bots (`triage`, `work`, `pr-sweep`). Only owner-controlled transitions set `Driver = Bot`, and only on leaf issues (never containers/Epics) |

### Epics and Sub-issues

Use native **GitHub Sub-issues** (`Epic → optional Story/Feature → leaf Sub-issue`; 2 levels default, 3 levels max) instead of epic labels or single-select fields. Native Sub-issues work across repositories inside the same GitHub organization and provide built-in rollups and completion percentages.

- **Epic marker:** Organization Issue Type `Epic` (always `Driver = Human`).
- **Container rule:** Any issue with `Type: Epic` or one or more open sub-issues is a **container**. Unattended bots never execute containers, never set `Driver = Bot` on them, and never auto-close them from child PRs.
- **PR linking (repository-aware):** Child PRs write `Closes #<leaf>` when the leaf issue lives in the PR's own repository, or `Closes <owner>/<repo>#<leaf>` when the leaf lives in another repository (e.g. a root PR closing a submodule issue). Add `Part of #<epic>` (qualified as `Part of <owner>/<repo>#<epic>` if the Epic lives in another repo) — never `Closes #<epic>`.
- **Parent context:** Agents triaging or planning a sub-issue read its parent Epic and sibling titles first.
- **Splitting an oversized item:** Keep or promote the parent issue as a `Type: Epic` (`Driver = Human`) container (owner operation), create only the approved leaf child issues, and link them under the parent via `scripts/gh-project.py link-subissue <parent> <child>`.

How items move between these states, and which transitions a human, an agent, or a scheduled job makes, is defined in [Delivery Pipeline](delivery-pipeline.md).

### Kind / type

Kind describes what the work is:

- `bug`
- `feature`
- `chore`
- `docs`
- `hardening`
- `research`
- `debt`
- `idea`

Do not use `task` as a kind; every backlog item is already a task/work item.

### Origin

Origin describes where the work came from:

- `human-request`
- `plan-follow-up`
- `review-finding`
- `agent-observation`
- `external-issue`

Use `origin: plan-follow-up` for future work discovered while executing a current plan.

### Track

Track describes the expected process depth:

- `fast-path` — small, localized, low-risk change
- `standard-implementation` — full brief/approach/plan/worklog process
- `analysis-spike` — investigate before implementation is approved
- `docs-process` — documentation or process work

### Priority

Recommended priority values:

- `P0` — urgent/critical; may affect safety, correctness, or current-plan validity
- `P1` — important near-term work
- `P2` — normal planned work
- `P3` — low-priority or someday work

Priority is not queue state. `Up next` is a status/queue decision, not a priority.

---

## Backlog Items Becoming Plans

Backlog items are intake records, not substitutes for plan artifacts. When a backlog item is selected for work, it feeds the normal process:

```text
backlog item → brief → approach → plan → worklog → execution
```

Moving an item to `Up next` means it is approved to begin that process. It does not mean the issue/backlog text already contains enough implementation detail to skip `brief.md`, `approach.md`, `plan.md`, or `worklog.md` when those artifacts are required by the plan level.

### Definition of Ready

A backlog item is `Ready` when an agent can begin Discovery, Design, or Execution without asking foundational scoping questions.

A ready item should have:
- An understandable problem or request
- A concrete desired outcome
- Enough scope boundary to avoid accidental expansion
- Known constraints or non-goals, if relevant
- Verification intent or success criteria
- Unresolved decisions called out explicitly

`Ready` does not require a full implementation plan. It means there is enough signal for the normal planning process to start safely.

---

## Agent Capture Behavior

Owner policy (`owner-policy.md`, "Finish in task" and "Decide, don't
ask"): the backlog should shrink. Agents create **no** items without the
owner's explicit approval.

### Classify every discovery

1. **Part of the current item's problem** — do it in this item (a fix pass
   or an extra plan task) and record it under Decisions made. Do not ask;
   do not file.
2. **A genuine defect outside the item** that cannot be fixed here without
   changing an unrelated module — search open issues for a duplicate, then
   *propose* it on the gate or in the PR body under
   `Proposed new issues (need your OK)`. File it only after the owner
   approves.
3. **Nice-to-have, polish, review Minor not fixed now** — one line under
   `Considered and not done` in the PR body. Never filed.
4. **Owner-list item** (contradiction, irreversible/external, spend,
   security, FROZEN change, safety) — stop and ask (unattended: Escalation
   gate).

### TODO comments are not backlog tracking

TODO comments may exist as local code markers, but they are not a backlog
system. Do not add new TODOs for future work; finish it or list it under
"Considered and not done". An existing TODO that represents real work must
reference a backlog ID:

```ts
// TODO(TASK-0042): Add malformed config regression tests.
```

### Proposal format (PR body or gate)

```text
Proposed new issues (need your OK):
1. <title> — <one line: the defect, where, why it cannot be fixed here>.
   Duplicate check: <searched terms>; none found / extends #<n>.
```

### If the owner approves

1. Create the item using the repo's documented mechanism, with
   `origin: plan-follow-up`.
2. Capture the stable ID and add it to the source artifact.
3. Include the created ID in the final summary.

---

## Repo Task-Tracking Documentation Pattern

Repos should keep root `AGENTS.md` concise and route agents to a detailed task-tracking document.

### Root AGENTS.md blurb

```md
## Task Tracking

Backlog system: <Markdown backlog | GitHub Issues + Project | Beads | Jira | other>
Details: `<path/to/task-tracking-doc.md>`

Rules:
- Agents file no new items without explicit owner approval; approved ones start in `<Inbox equivalent>`.
- Stable IDs are `<TASK-0001 | #123 | BD-123 | other>`.
- `Up next` is human-controlled unless explicitly delegated.
- Only owner-list discoveries (contradiction, irreversible/external, spend, security, FROZEN change, safety) require stopping and asking.
```

### Detailed repo doc skeleton

Use a dedicated repo doc such as `docs/task-tracking.md`, `docs/backlog.md`, or `docs/engineering/task_tracking.md` for operational detail.

```md
# Task Tracking

## System

This repo uses <system> as the canonical backlog.

## Concepts

| Process concept | Repo implementation |
|-----------------|---------------------|
| Backlog item | <Markdown heading / GitHub issue / tracker item> |
| Stable ID | <ID format or assigned ID source> |
| Status | <sections / project field / tracker status> |
| Kind/type | <metadata field / labels / text line> |
| Origin | <metadata field / labels / source section> |
| Priority | <metadata field / project field / labels> |
| Track | <metadata field / project field / labels> |

## Required Operations

| Operation | How to do it |
|-----------|--------------|
| Create backlog item | <exact command or edit procedure> |
| Assign/discover stable ID | <how to choose/read the ID> |
| Add to Inbox | <command/procedure> |
| List Inbox | <command/procedure> |
| List Up next | <command/procedure> |
| Mark Ready | <command/procedure> |
| Mark Done | <command/procedure> |
| Mark Canceled | <command/procedure> |
| Move to Icebox/defer | <command/procedure> |
| Capture source backlink | <required format> |
| Handle critical item | <stop/fix/re-plan/backlog policy> |

## Agent Capture Policy

- Create no backlog items without explicit owner approval ("Finish in task").
- Owner-approved items start in <status> with <metadata>.
- Record the created ID back in the source artifact.
```

The operations table is the most important part: it gives agents a stable contract regardless of the backing system.

---

## Simple Markdown Reference Implementation

For small repos, the recommended lightweight implementation is a single file:

```text
docs/backlog.md
```

The file uses headings as canonical status. This avoids keeping an index and separate item files in sync.

### Root AGENTS.md blurb

```md
## Task Tracking

Backlog system: Markdown
Details: `docs/backlog.md`

Rules:
- Owner-approved agent proposals go under `## Inbox`.
- Stable IDs use `TASK-0001`, `TASK-0002`, etc.
- `Up next` is human-controlled by moving items under `## Up next`.
- Only owner-list discoveries (contradiction, irreversible/external, spend, security, FROZEN change, safety) require stopping and asking.
```

### `docs/backlog.md` structure

```md
# Backlog

## System

This repo uses this single Markdown file as the canonical backlog. The section containing an item is its status.

## Required Operations

| Operation | How to do it |
|-----------|--------------|
| Create backlog item | Add `### TASK-XXXX — Title` under `## Inbox` |
| Assign stable ID | Find the highest existing `TASK-XXXX`, then use the next number |
| List Inbox | Read items under `## Inbox` |
| List Up next | Read items under `## Up next` |
| Mark Ready | Move the whole item under `## Ready` |
| Mark Up next | Human moves the whole item under `## Up next` |
| Mark Done | Move the whole item under `## Done` and add a completion note |
| Mark Canceled | Move the whole item under `## Canceled` and add a reason |
| Move to Icebox | Move the whole item under `## Icebox` |
| Reference item | Use `TASK-XXXX` in worklogs, reviews, and summaries |
| Critical item | Stop and ask before continuing current-plan execution |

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

### ID assignment

Use normal repo search to find existing IDs:

```bash
rg "TASK-[0-9]{4}" docs/backlog.md
```

Then choose the next unused number. If there is any ambiguity or concurrent editing risk, ask before assigning an ID.

### Item template

```md
### TASK-0004 — Add malformed config regression tests

- Kind: hardening
- Origin: plan-follow-up
- Priority: P2
- Track: standard-implementation
- Source: `plans/config-validation/worklog.md`, T3
- Created: 2026-05-07
- Created by: agent
- Acceptance:
  - [ ] Add malformed config regression tests.
  - [ ] Run the repo's relevant validation command.
- Notes:
  - Captured during T3 while validating malformed config handling.
```

### Example backlog file

```md
# Backlog

## System

This repo uses this single Markdown file as the canonical backlog. The section containing an item is its status.

## Required Operations

| Operation | How to do it |
|-----------|--------------|
| Create backlog item | Add `### TASK-XXXX — Title` under `## Inbox` |
| Assign stable ID | Find the highest existing `TASK-XXXX`, then use the next number |
| List Inbox | Read items under `## Inbox` |
| List Up next | Read items under `## Up next` |
| Reference item | Use `TASK-XXXX` in worklogs/reviews |

## Up next

### TASK-0003 — Add malformed config regression tests

- Kind: hardening
- Origin: plan-follow-up
- Priority: P2
- Track: standard-implementation
- Source: `plans/config-validation/worklog.md`, T3
- Created: 2026-05-07
- Acceptance:
  - [ ] Add malformed config regression tests.
  - [ ] Run the repo's relevant validation command.

## Ready

## Inbox

### TASK-0004 — Investigate GitHub issue sync workflow

- Kind: research
- Origin: agent-observation
- Priority: P3
- Track: analysis-spike
- Source: `plans/task-tracking/worklog.md`, T2
- Created: 2026-05-07
- Notes:
  - Captured during task tracking process design.

## In progress

## In review

## Your turn

## Icebox

## Done

## Canceled
```

### Markdown rules

- The section containing the item is the canonical status.
- Do not duplicate status inside the item unless the repo has automation to keep it synchronized.
- Owner-approved agent proposals default to `Inbox`.
- Stable IDs use a documented format such as `TASK-0001`.
- Moving an item between sections changes its lifecycle state.
- Worklogs and reviews reference the item ID after creation.
- Keep each item self-contained so it can be moved between sections without losing context.

---

## GitHub Issues Reference Implementation

For repos using GitHub as the work surface, GitHub Issues should be the canonical backlog items. GitHub issue numbers are the stable IDs, referenced as `#123`.

### Root AGENTS.md blurb

```md
## Task Tracking

Backlog system: GitHub Issues + Project
Details: `docs/engineering/task_tracking.md`

Rules:
- Issues are canonical backlog items.
- Stable IDs are GitHub issue numbers, referenced as `#123`.
- Owner-approved agent leaf proposals are created with `<!-- bot-created -->` and routed to `Backlog` (`Driver = Bot`); ordinary human issues start in `Inbox` (`Driver = Human`).
- `Up next` is human-controlled through the GitHub Project Status field (except guarded `--ack-reply` resumes of previously authorized work when bot WIP is full).
- Only owner-list discoveries (contradiction, irreversible/external, spend, security, FROZEN change, safety) require stopping and asking.
```

### Detailed GitHub task-tracking doc skeleton

```md
# Task Tracking

## System

This repo uses GitHub Issues as canonical backlog items and the `<Project Name>` GitHub Project for workflow state.

## Concepts

| Process concept | GitHub implementation |
|-----------------|-----------------------|
| Backlog item | GitHub issue |
| Stable ID | Issue number, e.g. `#123` |
| Status | Project field `Status` |
| Track | Project field `Track` |
| Priority | Project field `Priority` |
| Kind/type | Labels: `type:*` |
| Origin | Labels: `origin:*` and issue body `## Source` |
| Source backlink | Issue body `## Source`; source artifact references `#123` |

## Required Operations

| Operation | How to do it |
|-----------|--------------|
| Create backlog item | `gh issue create --title ... --body-file ... --label ...` |
| Assign/discover stable ID | Use the issue number returned by `gh issue create` |
| Add to Backlog/Inbox | Board sync adds `<!-- bot-created -->` leaf issues (authored by owner/bot) to `Backlog` (`Driver = Bot`), and all other issues & Epics to `Inbox` (`Driver = Human`) |
| List Backlog (`Driver = Bot`) | Query project items with `Status = Backlog` and `Driver = Bot` |
| List Up next | Query project items with `Status = Up next` |
| Mark Done | Close issue after merge/completion and set `Status = Done` |
| Mark Canceled | Comment with reason, close issue, set `Status = Canceled` |
| Move to Icebox | Set `Status = Icebox` |
| Capture source backlink | Add `## Source` section to issue body and write `#123` in worklog/review |
| Critical item | Stop and ask before continuing current-plan execution |
```

### Recommended project fields

| Field | Purpose |
|-------|---------|
| `Status` | Workflow state: `Inbox`, `Backlog`, `Ready`, `Up next`, `In progress`, `In review`, `Your turn`, `Later` (internal `Icebox`), `Done`, `Canceled` |
| `Driver` | Execution mode (owner-controlled): `Human` (default) or `Bot`. Separates human-driven cards from unattended bot automation and WIP limits |
| `Waiting for` | Display only, on cards in `Your turn`: `💬 answer`, `👍 approve`, `🛠️ unblock`, `⚖️ decide on PR`, `🔀 merge PR`, or `⏳ Bot's turn` once a valid reply waits for the dispatcher. Set best-effort when a card enters `Your turn`, cleared when it leaves, corrected by board sync. Never an input to any decision |
| `Stage` | Pipeline repos: `Plan`, `Execute`, `Research`, `PR` (legacy `Design` still read for historical markers; see [Delivery Pipeline](delivery-pipeline.md#item-fields)) |
| `Autonomy` | Optional (`Bot approvals` on board); `gated` (default) or `auto` (skip Plan gate unless pattern catalog changes or a STOP-class decision arises) |
| `Track` | Process depth (`Size` on board): `fast-path`, `standard-implementation`, `analysis-spike`, `docs-process` (use these exact values; routers match on them) |
| `Priority` | P0–P3 |
| `Fix version` / `Area` | Optional release-target or subsystem single-select fields for board views and rollups |

`scripts/gh-project.py fields` creates these fields (including `Driver`) and
reconciles the emoji-free `Status` options in place (preserving option IDs when
renaming legacy emoji-prefixed boards), `scripts/gh-project.py labels` creates
the workflow labels, `scripts/gh-project.py link-subissue <parent> <child>`
attaches native GitHub Sub-issues across repos in the org, and
`scripts/gh-project.py views` inspects existing views and integer field
`databaseId`s for CLI view management. Use the adapter's `move` and `set` for
every change so its guards apply (see [Delivery Pipeline](delivery-pipeline.md#5-scheduled-jobs)).

### Recommended labels

Use labels for orthogonal metadata, not duplicate workflow state:

```text
type:bug
type:feature
type:chore
type:docs
type:hardening
type:research
type:debt
type:idea

origin:human-request
origin:plan-follow-up
origin:review-finding
origin:agent-observation
origin:external-issue

risk:high
needs:info
needs:decision
blocked
```

### Issue body template

```md
## Summary

<One-paragraph summary of the work item.>

## Metadata

- Kind: hardening
- Origin: plan-follow-up
- Priority: P2
- Track: standard-implementation

## Source

- Source plan: `plans/config-validation/plan.md`
- Source worklog: `plans/config-validation/worklog.md`
- Source task: T3
- Source commit: abc1234

## Rationale

<Why this should be tracked.>

## Acceptance Criteria

- [ ] <criterion 1>
- [ ] <criterion 2>

## Notes

<Optional context.>
```

### Creating an issue with `gh`

Use a temporary body file so the issue is readable and structured:

```bash
cat > /tmp/backlog-issue.md <<'EOF'
## Summary

Add malformed config regression tests.

## Metadata

- Kind: hardening
- Origin: plan-follow-up
- Priority: P2
- Track: standard-implementation

## Source

- Source plan: `plans/config-validation/plan.md`
- Source worklog: `plans/config-validation/worklog.md`
- Source task: T3
- Source commit: abc1234

## Rationale

While implementing T3, malformed configs were identified as under-tested.

## Acceptance Criteria

- [ ] Add malformed config regression tests.
- [ ] Run the repo's relevant validation command.
EOF

gh issue create \
  --title "Add malformed config regression tests" \
  --label "type:hardening" \
  --label "origin:plan-follow-up" \
  --body-file /tmp/backlog-issue.md
```

Record the issue number returned by `gh issue create` in the source artifact:

```md
Created backlog item #123: Add malformed config regression tests.
```

### Listing issues with `gh`

Labels alone are not a complete substitute for project status, but they are useful for focused lists:

```bash
# Agent-created plan follow-ups
gh issue list --state open --label "origin:plan-follow-up"

# High-risk open items
gh issue list --state open --label "risk:high"

# Research/spike candidates, if represented by label
gh issue list --state open --label "type:research"
```

### Viewing and updating issues with `gh`

```bash
# View an issue with comments
gh issue view 123 --comments

# Add a source/update comment
gh issue comment 123 --body "Captured from \`plans/config-validation/worklog.md\`, T3."

# Add labels
gh issue edit 123 --add-label "type:hardening,origin:plan-follow-up"

# Remove labels
gh issue edit 123 --remove-label "needs:info"

# Close as completed
gh issue close 123 --comment "Completed by <PR-or-commit-reference>."

# Close as canceled / not planned
gh issue close 123 --reason "not planned" --comment "Canceled because <reason>."

# Reopen with context
gh issue reopen 123 --comment "Reopening because <reason>."
```

### GitHub Project field commands

Project v2 updates require repo-specific owner, project number, project item, field, and option IDs. If agents are expected to update Project fields, the repo task-tracking doc must include those IDs or a deterministic command to discover them (see Project ID Discovery below).

Document IDs in the repo like this:

```md
## GitHub Project IDs

| Object | ID |
|--------|----|
| Project owner | `<owner>` |
| Project number | `<project-number>` |
| Project ID | `<project-id>` |
| Status field | `<status-field-id>` |
| Driver field | `<driver-field-id>` |
| Track field | `<track-field-id>` |
| Priority field | `<priority-field-id>` |

## Status option IDs

| Status | Option ID |
|--------|-----------|
| Inbox | `<inbox-option-id>` |
| Backlog | `<backlog-option-id>` |
| Ready | `<ready-option-id>` |
| Up next | `<up-next-option-id>` |
| In progress | `<in-progress-option-id>` |
| In review | `<in-review-option-id>` |
| Your turn | `<your-turn-option-id>` |
| Done | `<done-option-id>` |
| Canceled | `<canceled-option-id>` |
| Icebox | `<icebox-option-id>` |
```

Command shapes for adding and listing project items:

```bash
# Add an issue to the project
gh project item-add "<project-number>" \
  --owner "<owner>" \
  --url "https://github.com/<owner>/<repo>/issues/123"

# List project items as JSON so the repo can filter by field values
gh project item-list "<project-number>" \
  --owner "<owner>" \
  --format json
```

Command shape for setting a single-select field:

```bash
gh project item-edit \
  --id "<project-item-id>" \
  --project-id "<project-id>" \
  --field-id "<status-field-id>" \
  --single-select-option-id "<inbox-option-id>"
```

Use the same command shape for lifecycle transitions by changing only the option ID:

```bash
# Mark Ready
gh project item-edit \
  --id "<project-item-id>" \
  --project-id "<project-id>" \
  --field-id "<status-field-id>" \
  --single-select-option-id "<ready-option-id>"

# Move to Up next (normally human-controlled)
gh project item-edit \
  --id "<project-item-id>" \
  --project-id "<project-id>" \
  --field-id "<status-field-id>" \
  --single-select-option-id "<up-next-option-id>"

# Mark Done
gh project item-edit \
  --id "<project-item-id>" \
  --project-id "<project-id>" \
  --field-id "<status-field-id>" \
  --single-select-option-id "<done-option-id>"
```

Because item IDs differ from issue numbers, repos should document how to find the project item for an issue. If this is not documented, agents should create/comment on the issue and ask before attempting Project field automation.

### Project ID Discovery

If project IDs, field IDs, and option IDs have not been pre-configured in the repo's task-tracking doc, an agent can discover them from scratch using the `gh` CLI. This turns the ID tables from a prerequisite into something an agent can bootstrap.

Repos should document the project name and GitHub owner so agents can match the right project.

Find the project:

```bash
gh project list --owner "<owner>" --format json
```

Match the project by name, note its number, then get the project ID and field IDs:

```bash
gh project view "<project-number>" --owner "<owner>" --json id,title,fields
```

The output includes the project-level `id` plus a `fields` array with `name` and `id` for each field.

Get the option IDs for each single-select field:

```bash
gh project field-list "<project-number>" --owner "<owner>" --format json
```

Each field will have an `options` array with `name` and `id` for every choice. Map these to the ID tables and populate the placeholders so future agents can skip re-discovery.

### Project v2 Fallback

If Project IDs, field IDs, option IDs, or item IDs are not configured and discovery fails, agents must not guess IDs.

Use this fallback sequence:

1. Use `gh issue` commands for issue creation, comments, labels, and close/reopen operations — these do not require Project IDs.
2. Add an issue comment stating the intended Project transition, for example:

   ```md
   Intended Project update: set `Status = Ready`, `Track = Standard implementation`, `Priority = P2`.
   I did not mutate Project fields because the required Project v2 IDs are not available.
   ```

3. Record the limitation in the final summary and ask the human or automation owner to update the Project item.

### Human approval boundary

Agents may triage issues and recommend readiness, but moving work into `Up next` should normally be a human decision unless the repo explicitly delegates that authority.

---

## Backlog Hygiene

Repos should periodically review backlog state so captured work remains useful:
- Accept real `Inbox` items into `Backlog` (and close/park non-work)
- Triage `Backlog` items into `Ready`, `Your turn`, `Later` (`Icebox`), or `Canceled`
- Keep `Up next` intentionally small and human-approved
- Move stale low-value items to `Icebox` or `Canceled`
- Close or update items completed by plans
- Ensure old follow-ups still have enough context to be actionable
- Ensure TODO comments that represent real follow-up work reference backlog IDs

### Configuring org-level projects: prefer raw GraphQL over `gh project` subcommands

`gh project field-create --single-select-options` and `gh project item-edit --single-select-option-id` are unreliable for org-owned projects (`gh: unknown owner type` and similar errors are common even with correct scopes) and `--single-select-options` wants a plain comma-separated option list, not JSON, so both editing an existing field's options and doing anything beyond trivial field creation should go through raw GraphQL mutations instead:

```bash
# Discover project id + existing field ids/options (single-select fields are the ones with `options`)
gh api graphql -f query='{organization(login:"<owner>"){projectV2(number:<n>){id fields(first:30){nodes{... on ProjectV2FieldCommon{name dataType} ... on ProjectV2SingleSelectField{id name options{id name}}}}}}}'
```

Then drive `updateProjectV2Field` (replace an existing single-select field's options — this is the only way to rename/add/remove Status options, since `field-create` only makes new fields), `createProjectV2Field` (new single-select fields), `addProjectV2ItemById`, `updateProjectV2ItemFieldValue`, and `linkProjectV2ToRepository` directly. Write the mutations to a `.py` file calling `gh api graphql --input -` with a JSON-encoded body (piped via stdin, not `-f`/heredoc flags — `-f` treats structured values as strings and fails with "Expected ... to be a key-value object"), then run that file with `terminal`, not `execute_code` — the `execute_code` sandbox does not inherit the shell's `gh` auth/token and every `gh` call there fails with "please run gh auth login" even when `gh auth status` succeeds in `terminal`.

Before wiring the real backlog migration into a live project, run one smoke-test cycle end to end: create a throwaway issue, add it to the project, set two fields, list items to confirm the value stuck, then remove the project item and close the issue (`--reason "not planned"`). Org repos often restrict `gh issue delete` to org owners even for an admin-permission viewer, so closing (not deleting) is the reliable cleanup step.

### Managing GitHub Projects v2 views via CLI

GitHub Projects v2 views can be inspected, created, updated, and deleted from the CLI by combining two complementary APIs:

1. **Discover existing views and field IDs** (both GraphQL node `id`s and REST integer `databaseId`s):

   ```bash
   python3 scripts/gh-project.py views
   ```

   This prints every view's `number`, `name`, `layout`, `filter`, and node `id`, plus every project field's `name`, GraphQL `id`, and integer `databaseId`.

2. **Create new views with full configuration** (`filter`, `visible_fields`, `group_by`, `vertical_group_by`, `sort_by`) using the Projects v2 REST API (requires the `2026-03-10` API version header and integer `databaseId`s from step 1):

   ```bash
   # Org-owned project (for user-owned projects, use /users/<user>/projectsV2/<n>/views)
   gh api --method POST "/orgs/<org>/projectsV2/<project-number>/views" \
     -H "Accept: application/vnd.github+json" \
     -H "X-GitHub-Api-Version: 2026-03-10" \
     --input - <<'EOF'
   {
     "name": "Human Board",
     "layout": "board",
     "filter": "driver:Human -type:Epic",
     "vertical_group_by": [<status-field-database-id>],
     "visible_fields": [<priority-db-id>, <track-db-id>, <fix-version-db-id>]
   }
   EOF
   ```

   **Known REST API quirks:**
   - `GET /orgs/<org>/projectsV2/<n>/views` returns `404` — always read views via GraphQL (`gh-project.py views`).
   - Built-in timestamp fields such as `Updated` return `400 unsupported_ids` when passed in `visible_fields` — omit them from REST calls.
   - `layout` takes lowercase `"table"`, `"board"`, or `"roadmap"`; `sort_by` entries are `[[<field-database-id>, "asc"|"desc"]]`.

3. **Update or delete existing views in place** using GraphQL mutations (`updateProjectV2View` and `deleteProjectV2View`, using the view's GraphQL `viewId` — neither input accepts `projectId`):

   ```bash
   gh api graphql --input - <<'EOF'
   {
     "query": "mutation($viewId:ID!,$name:String,$filter:String,$visible:[ID!]){updateProjectV2View(input:{viewId:$viewId,name:$name,filter:$filter,configuration:{visibleFieldIds:$visible}}){projectV2View{number name filter}}}",
     "variables": {
       "viewId": "<view-node-id>",
       "name": "Your turn",
       "filter": "status:\"Your turn\"",
       "visible": ["<field-node-id-1>", "<field-node-id-2>"]
     }
   }
   EOF
   ```

   Use `deleteProjectV2View(input:{viewId:$viewId})` to remove obsolete views.

4. **UI-only view settings (API limitations):**
   - **Hierarchy / nested sub-issues toggle** (`View → Show hierarchy` on a table view) is not exposed by either REST or GraphQL and must be flipped once in the GitHub UI.
   - `updateProjectV2View` updates `name`, `layout`, `filter`, and `visibleFieldIds` in place, but changing `group_by` / `vertical_group_by` / `sort_by` on an existing view requires recreating it via REST `POST` or toggling it in the UI.
