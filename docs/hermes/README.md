# Hermes Agent Operations

Operating manuals for Hermes agents (and similar coding agents) that run this
repo's process against the repos they own. This section explains **mechanics
and setup** — cron jobs, labels, triggers, notification routing. The
**process policy** — what a review must check, what a PR body must contain,
what escalates to a human, how plans and tasks are structured — lives in the
canonical docs and is never restated here:

- [Frontier Pipeline](../frontier-pipeline.md) — the software development pipeline across Pi and Hermes ([ADR 0012](../adr/0012-frontier-pipeline-everywhere.md)).
- [PR review process](../references/pr-review.md) — review contract, common
  rules, reviewer loop, Required Repo Hooks.

If this section and a canonical doc disagree, the canonical doc wins.

## Documents

| Document | Read when |
|----------|-----------|
| [Software development process](dev-process.md) | Setting up an agent to run the development pipeline on owned repos (skill sync, stop boundaries) |
| [Execution modes](execution-modes.md) | Deciding HOW Hermes drives the pipeline: Pi subprocesses vs Hermes subagents vs single session |
| [PR automation](pr-automation.md) | Setting up an agent to detect and review PRs automatically (no-agent cron sweep, labels, triggers, detached review sessions) |
| [Delivery pipeline](../references/delivery-pipeline.md) | Wiring triage, work dispatch and gate replies around the PR sweep (item state machine, WIP limit, human gates) |
| [Comment style](../references/comment-style.md) | Writing or checking any comment a bot posts (first line, sections, budgets, reply menus, board names) |

## How Hermes consumes this repo

Hermes agents install the **rendered Hermes tree** (`dist/skills/hermes/`)
into their own skill stores and self-manage it thereafter: the one-time
bootstrap is a manual copy (see [Usage with Hermes](../../README.md#usage-with-hermes)),
and every later alignment runs through the `skill-sync` skill +
`tools/sync-skills.mjs` — upstream `dist/skills/hermes/` is the source of
truth, local deltas are dispositions (`take-upstream` / `keep-local`
recorded / `propose-upstream` PR), never silent drift. The entry point for
any fresh session is the `software-development` skill (trigger: "follow
the dev process"), which routes into the pipeline stage skills below.

1. Read this README.
2. Run the `skill-sync` procedure (bootstrap if never synced).
3. Load `software-development` and locate your stage via its gate table.
4. For any job, read the canonical path from the map — never hunt.

## Skill reference map

Installed copies come from `dist/skills/hermes/` (kept aligned via
skill-sync); the canonical sources (`skills/<name>/SKILL.md`) are linked
here for direct reading.

| Job | Canonical path |
|-----|----------------|
| Onboard / audit a repo | `skills/assess-repo/SKILL.md` |
| Map / update pattern catalog | `skills/map-patterns/SKILL.md` |
| Build-to-learn throwaway demo | `skills/prototype/SKILL.md` |
| Scope & model-backed plan (prototype or documented scope) | `skills/scope/SKILL.md` |
| Build one approved plan to a PR | `skills/run-plan/SKILL.md` |
| Build an approved multi-plan epic | `skills/run-epic/SKILL.md` |
| Plan / implement / review role skills | `skills/plan/SKILL.md`, `skills/implement/SKILL.md`, `skills/review/SKILL.md` |
| Architecture model rules & `model-check.mjs` | `skills/architecture-model/SKILL.md` |
| Role delegation & test quality | `skills/delegate/SKILL.md`, `skills/test-quality/SKILL.md` |
| PR body + one verdict | `skills/pull-request/SKILL.md` |
| Live-PR review cycling (session-scoped) | `skills/babysit-pr/SKILL.md` |
| PR monitoring infrastructure | [PR automation](pr-automation.md) |
| Backlog operations (capture, move, gates, claims) | `skills/backlog/SKILL.md` |
| Inbox triage (dispatched) | `skills/triage-backlog/SKILL.md` |
| Item work from pickup to PR (dispatched, Frontier Pipeline) | `skills/work-item/SKILL.md` |
| Item pipeline infrastructure | [Delivery pipeline](../references/delivery-pipeline.md) |

## Agent self-setup checklist

An agent being handed ownership of one or more repos runs this once:

1. **Verify each repo is onboarded.** Check for `pr-review-hooks.md` at the
   repo root (see the Required Repo Hooks table in the PR review process) and
   that `AGENTS.md` routes the process docs. Missing pieces: report to the
   human and offer an assess-repo setup run. Do not start automated review
   for a repo without a manifest.
2. **Sync your skills** against the checklist in
   [Software development process](dev-process.md), then create the sweep cron
   from the template in [PR automation](pr-automation.md) — one job covering
   all owned repos. If the repo runs the
   [Delivery pipeline](../references/delivery-pipeline.md), also:
   - install `scripts/*.py` with the prompt directories into
     `$HERMES_HOME/scripts/`;
   - set up the board once: `python3 scripts/gh-project.py fields` (Status,
     Waiting for and the other fields, with their board names) and
     `python3 scripts/gh-project.py labels`; on a board that used the older
     columns, run `python3 scripts/gh-project.py migrate-your-turn --dry`, then
     without `--dry`;
   - create the triage (every 15m), work (every 3m) and hygiene (every 7d) jobs
     from `scripts/pipeline-dispatch.py`, with
     `PIPELINE_LIST_CMD="python3 <scripts>/gh-project.py list"` and
     `PIPELINE_MOVE_CMD="python3 <scripts>/gh-project.py move {number} {status}"`
     (install notes in its header; run each once with `PIPELINE_DRY=1` first);
   - create the board-sync job (every 5m) from `scripts/board-sync.py` (run
     once with `--dry` first), the owner digest (daily, `board-sync.py
     --digest`: everything waiting on a person, silent when nothing waits)
     and the unheard job (every 5m, `scripts/unheard.py`: one reply to
     comments no bot will act on; run once with `--dry` first);
   - several repositories on one board: list them in `repositories` in the
     board config (`GH_PROJECT_CONFIG`), e.g. `{"repo": "o/app",
     "repositories": {"o/app": {"checkout": "/srv/app"}, "o/lib":
     {"checkout": "/srv/lib", "base": "develop"}}}`, or in
     `PIPELINE_REPOSITORIES`; the same jobs then serve every listed
     repository, and the PR sweep needs no `PR_SWEEP_REPOS`. Adding a
     repository to the board means adding it there;
   - optional Jira links: set `JIRA_BASE_URL` and `JIRA_PROJECTS` for the
     board-sync job and store `JIRA_PAT` (a Jira Server or Data Center
     token) in the job's environment or `$HERMES_HOME/.env`; run
     `board-sync.py --jira-check` once;
   - agree the limits with the human: `PIPELINE_WIP` (author sessions at
     once, shared by work sessions and fix-bot rounds; set it on both
     dispatchers), `PIPELINE_WIP_CODING` (new items within it), and quiet
     hours (`PIPELINE_QUIET_HOURS=22:00-07:00`, `PIPELINE_QUIET_WEEKENDS=1`,
     `PIPELINE_QUIET_MODES`, default `work pr`; `PIPELINE_FORCE=1` for one
     run). A job whose every tick fails sends one alert, hourly at most, and
     one line when it runs again;
   - confirm the repo documents the pipeline hooks in its task-tracking doc.
3. **Register the trigger surface**: confirm the command handle
   (`PR_AGENT_HANDLE`, default `/devbot`; first line `<handle> <command>`)
   and the owner logins (`PIPELINE_OWNERS`, required by every job). Commands
   on a PR count from the owners, `PIPELINE_RESPONDERS`, the PR's assignees
   and the assignees of the issues it closes. With a `/` handle only, set
   `PIPELINE_BOT_LOGINS` to the account the bots post as (otherwise the
   dispatchers use the account `gh` is logged in as, and refuse to run when
   none resolves). When people and bots share one account, set
   `PIPELINE_SHARED_ACCOUNT=1`. Check the repo's
   `pr-tracking` manifest row documents them.
4. **Agree the execution mode** (Pi subprocesses / Hermes subagents / single
   session) with the human when a plan is approved for execution — see
   [Execution modes](execution-modes.md).
5. **Confirm the never-merge boundary** with the human once: the agent
   detects, reviews, labels, and notifies. Only the human merges.
6. **Report the completed setup** to the human with the repo list and cron
   schedule so it is auditable.
