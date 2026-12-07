# Software Development Process for Hermes Agents

How a Hermes agent runs this repo's software development process on the repos
it owns. This is the mechanics-and-setup companion to the canonical pipeline.
Policy lives in the canonical docs and is never restated here:

- [Frontier Pipeline](../frontier-pipeline.md) — the pipeline across Pi and
  Hermes ([ADR 0012](../adr/0012-frontier-pipeline-everywhere.md)): prototype
  or documented scope → `scope` / `work-item` (`plan.md` + `model.docent.json`
  + fresh review) → `run-plan` / `run-epic` → [PR review](../references/pr-review.md).
- [Testing Strategy](../testing-strategy.md) — verification tiers and gate roles.
- [Coding Rules](../coding-rules.md) — verification rules every plan must
  follow.
- [Plans Directory Guide](../../plans/README.md) — artifact contract.

If this document and a canonical doc disagree, the canonical doc wins.

## Hermes agent setup checklist

1. **Verify the repo is onboarded.** Root `AGENTS.md` routes the process
   docs; `pr-review-hooks.md` exists at the root (see the PR review process).
   Missing pieces: report to the human, offer an assess-repo run.
2. **Locate the canonical docs at run time.** Read `docs/frontier-pipeline.md`
   and `docs/testing-strategy.md` from the repo checkout — fetch first. Never
   work from memory of a previous version.
3. **Confirm the stop boundaries** with the human once: plan review and code
   review end in human approval; the agent never merges PRs.
4. **Record the setup** (repo, cron schedule if any, trigger handle) so the
   human can audit it.

## Skill-sync checklist

Skills are installed from `dist/skills/hermes/` and kept aligned via the
`skill-sync` skill + `tools/sync-skills.mjs` (recorded upstream SHA,
hash-diff, per-skill dispositions). The table below is the content
checklist — what each installed skill must cover — used when judging a
`locally-modified` disposition or writing a `propose-upstream` PR.

| Agent-side skill | Must cover | Canonical source |
|------------------|------------|------------------|
| pattern catalog (`map-patterns`) | Catalog entries, golden examples, profile, and path file | `references/pattern-catalog.md` |
| prototyping (`prototype`) | Fast throwaway demo + `PROTOTYPE.md` | `frontier-pipeline.md` |
| scoping (`scope`) | Prototype or documented scope → `plan.md` + `model.docent.json` + fresh review + tour approval | `frontier-pipeline.md`, `skills/scope/SKILL.md` |
| plan / implement / review | Role rules, `@pattern` tags, `model-check.mjs`, fresh review, deviations | `skills/architecture-model/SKILL.md`, `skills/plan/SKILL.md`, `skills/implement/SKILL.md`, `skills/review/SKILL.md` |
| autonomous build (`run-plan` / `run-epic`) | Unattended build, T1 beside review, full gates, re-approval stops | `skills/run-plan/SKILL.md`, `skills/run-epic/SKILL.md` |
| PR preparation & review | Body contract, rules table, verdict + stamp; author links the item and starts babysitting | `references/pr-review.md` + the `pull-request` skill |
| backlog operations | Ask-before-capture, transitions by actor, claim/heartbeat, gate comment and reply grammar | `references/task-tracking.md`, `references/delivery-pipeline.md` + the `backlog` skill |
| triage | Definition of Ready, field filling, questions with recommended answers; never Up next/Icebox/Canceled | the `triage-backlog` skill |
| dispatched work | Frontier `work-item` Plan gate (and `Autonomy: auto` catalog-change stop), `run-plan`, fast-path/docs/spike tracks | the `work-item` skill |

## Refinements (conventions from practice, binding for our agents)

These tighten the canonical pipeline for Hermes agents running it autonomously.
They are additions, never overrides.

1. **Findings are a separate dispatched phase.** Research is delegated to a
   dedicated subagent (or run explicitly as its own step) that produces
   findings files with verified file:line anchors before any planning starts.
   A plan built on unverified recollection is a defect.
2. **Two-reviewer loop to zero Critical.** Plan and code reviews run as a
   loop across two distinct reviewer agents (different from each other and
   from the implementer). The loop ends when *both* report zero Critical
   findings — one clean pass is not a clean plan.
3. **STOP-class taxonomy.** The agent interrupts the human only for
   STOP-class items: contradictions in the spec/plan, contract-level open
   questions it cannot resolve from the repo, destructive or irreversible
   actions, money/legal/external commitments. Everything else is decided,
   logged in the worklog, and surfaced in the digest.

## Which vehicle runs the stages

Hermes can drive the pipeline three ways — Pi subprocesses (standard),
Hermes subagents, or a single Hermes session — with mode confirmed at
execution start and selection guidance per plan complexity. That is a
logistics concern, not a pipeline change; it is defined in
[Execution modes](execution-modes.md).

---

## Worked example

For a reference execution of this process — including a plan written in the
new format (verification classes, execution tiers, no break-it) — see
`plans/2026_09_23_sdp_simplify/` in the engineering-agents repo.

PR detection and automation for owned repos is defined separately in
[PR automation](pr-automation.md).
