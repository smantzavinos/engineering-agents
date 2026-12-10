---
name: pull-request
description: Prepare or review a PR per the PR review process — body, evidence, rules, verdict.
compatibility: antigravity
---

# Pull Request

Executor for the PR review process, in one of two roles. The canonical
contract — body sections, common rules R1–R6, evidence tiers, loop rules,
verdict definitions — lives in
[docs/references/pr-review.md](docs/references/pr-review.md) (packaged inside
this skill tree when installed via the engineering-agents harnesses; in the
engineering-agents repo itself, use the repo path). This file is only the
role procedure; never restate the contract from memory.

## Role selection

- **Author** — you implemented a change and are about to open its PR.
- **Reviewer** — a PR exists and you are judging it. You must be a different
  agent and a fresh session than the author; if you are the author's session,
  stop and say so.

## Checks and human handoff

The merge handoff (`needs-human:merge`) needs an independent READY at the
exact current head and every applicable check completed and passing there;
pending, absent or incomplete check evidence is not green. Checks only a
person can satisfy (the sweep's `PR_HUMAN_CHECKS`, for example a merge-label
check) are expected to be absent at handoff and are never a FIX. CI
maintenance is exempt from the two-FIX cap. Never weaken thresholds or
exclusions to turn a check green. The human merges.

## Common inputs (both roles)

1. Read the canonical contract (above).
2. Read the target repo's `pr-review-hooks.md` manifest at its root. No
   manifest: STOP, report the repo as not onboarded, offer assess-repo.
3. **Verify the code-review gate**: read `<plan-dir>/code_review.md`; its
   latest pass must be COMPLETE (zero open Blocker/Critical/Major). If not,
   stop and route to the code-review skill (`review-code`; on Pi, `review`) — do not author or review a PR past an
   open code review. Frontier-pipeline plan directories have `review.md`
   instead: its latest code or epic-diff pass must be approved (no open
   blocker or major); if not, route to the `review` skill.
4. Load every file the manifest's `review-inputs` section names.
5. Completion check: you can state the repo's verification commands, evidence
   method, and merge gate without re-reading.
6. **A change across several repositories** (code in git submodules pinned
   by a root repository): the PRs form one set. Follow the contract's section
   of that name for the set, the links, the merge order and the last pointer
   move. Do the steps below once per repository of the set, with that
   repository's manifest.

## Author procedure

1. **Build the body** per the contract's body-contract section, exactly.
   Leave out sections with no content (never write `None.`); diagrams per the contract's trigger rules.
   - **Plan Conformance Report** (when the work comes from an approved `model.docent.json` plan): embed the concise **Plan Conformance Report** near the top of the PR body (on the root PR for multi-submodule PR sets, with scoped conformance tables in each submodule PR):
     - Verdict (`CONFORMS TO APPROVED PLAN (<approved-sha>)` or `DEVIATIONS REQUIRE REVIEW`), model path, and `docent comments --fail-on-open` status (`0 open`).
     - **Architecture & Pattern Conformance:** `model-check code` and `model-check approved` results + deviations (or `none`).
     - **Requirements Traceability:** `requirementsValidateCommand` status (when configured) and table of durable requirement changes (`ID | Category | Change | Ancestor Trace | Canonical Target Updated`).
     - **Approved Tests vs. Shipped Tests:** unit/integration table (`Plan ID | Change | Traced Requirements | Shipped Spec & Test Name(s) | Result`) and E2E table (`Plan ID / TC | Change | Traced Requirements | Shipped Spec | Script Fidelity (Reviewer) | Result & Evidence`), plus any extra tests added beyond plan.
     - **Verification Gates (`HEAD^{tree}`):** `Gate | Command | Result`.
2. **Generate evidence** per the manifest's `evidence-captures` rows —
   before/after captures for UI diffs; durable URLs only. Tier 2 video only
   on explicit request.
   - Missing UI captures are a **BLOCKER**: always attempt the repo's capture
     command locally rather than assuming local env/keys are missing or
     deferring captures to CI.
   - Prefer embedding images over linking them: `gh pr create`/`gh pr edit`
     support `--attach PATH[#alt text]`, repeatable, combinable with
     `--body-file`. If the body already references the same local path in
     Markdown (`![alt](./before.png)`), `--attach` rewrites that reference in
     place to the uploaded `user-attachments` URL instead of appending a
     duplicate — write the Markdown with local paths first, then pass
     `--attach` for each referenced file so the posted PR renders the images
     inline rather than as clickable links.
   - When opening or editing a PR via an MCP/harness PR tool that lacks
     `--attach`, never omit screenshots: use the repo manifest's
     committed-asset fallback (for example Git LFS `captures/` linked in the
     PR body) or run `gh pr edit <n> --attach ...` after opening the PR.
   - **Work that started from a prototype** (`PROTOTYPE.md` in the plan
     directory): every accepted demo behavior is a scenario in the plan, and
     the ledger's deliverables map holds each one's evidence; for a UI
     scenario, the prototype's screenshot is the before capture. Behavior
     added beyond the demo goes under What changed. The prototype's own files
     stay out of the product diff: no root `PROTOTYPE.md`, no
     `prototype-evidence/`. The plan directory's `PROTOTYPE.md` is a plan
     artifact and is committed.
3. **Run verification**: every relevant `verification-commands` row; record
   exact command + outcome. Never write a line for a command you did not run.
4. **Self-review**: apply R1–R6 and every manifest `review-rules` row to your
   own diff with their detection methods; fill the review-rules table with
   real evidence links. Fix BLOCKERs, MAJORs and the small MINORs; list the
   rest under "Considered and not done"; declare ESCALATEs (owner-list items
   only) with the question for the human. Never file follow-up issues
   ("Finish in task" in `docs/references/owner-policy.md`).
5. **Open the PR**, set tracking state per `pr-tracking`. The body on GitHub
   must match the prepared body and describe the final SHA you push.
6. **Link and hand off.** When the work came from a backlog item, the body
   carries its closing reference (`Closes #N` on GitHub) and the item moves to
   `In review` (per the `backlog` skill). Label the PR `review-bot:queued`.
   Then start babysitting: add `fix-bot:owns-branch` and post the claim
   comment
   `🤖 fix-bot: owns this branch; session=babysit-pr-<item or PR>-<UTC ISO> last-active=<UTC ISO>`.
   The `babysit-pr` prefix makes it sweep-owned, so the PR sweep runs fix
   rounds on FIX verdicts and bot reviews without a watcher (see the delivery
   pipeline's dispatch contract). The PR is not handed off until it is labeled
   for review, linked, and claimed. From hand-off until merge, the author
   owns CI at the PR head: keep every required check green, fix it when it
   goes red — CI maintenance rounds do not consume the fix-loop bound.

## Reviewer procedure

1. **Scope**: check out the branch locally. First pass: full diff vs base.
   Re-review: delta since the latest `reviewed@<sha>` comment plus verifying
   prior findings are resolved. Do not re-review approved code.
2. **Apply rules**: R1–R6 in order, then the manifest rows, recording
   evidence anchors (file:line).
3. **Verify**: run every relevant manifest command; a claimed green without a
   run is a finding. Check the PR's checks at the exact head under review
   (`gh pr checks <n> -R <repo>`); a red required check (the manifest's
   `merge-gate` row names them) is a BLOCKED-class fact: post BLOCKED, never
   READY, naming the failing check.
   **Review threads:** list the PR's review threads; any unresolved thread is
   FIX (or an ESCALATE finding if it needs a human decision), never READY.
   Do not resolve threads yourself.
4. **Check body and evidence** against the contract; silently wrong rows in
   the author's table are a MAJOR finding.
5. **Post one comment**: confirmed rules table, severity-ordered findings
   with anchors and suggested fixes, verification outcomes, verdict
   (`READY` / `FIX` / `BLOCKED` per the contract), and on READY the stamp
   `reviewed@<sha>` of the exact HEAD you reviewed. No stamp on FIX/BLOCKED.
   End the comment with the machine-readable marker
   `<!-- pr-review verdict=<VERDICT> head=<full sha> -->` — VERDICT is one of
   `READY | FIX | BLOCKED`; head is the full reviewed commit sha — so
   automation can read the state without an LLM.
6. **Notify** per the contract's loop rules: the human hears about READY,
   BLOCKED, and ESCALATE — never intermediate FIX states. Bound: two fix
   loops, then escalate with findings history.

## Pitfalls

- Reviewer: do not stamp a SHA you did not fully verify — the stamp is the
  trust anchor for incremental re-review.
- Reviewer: ESCALATE findings (always including backwards-compat code) are
  stated as questions for the human, never resolved by agents.
- Author: do not open a draft PR as a substitute for self-review; do not let
  plan-internal artifacts leak into the body.
- A set across repositories: do not rewrite a submodule branch the root
  pins (the merge itself may squash); do not mark the root PR READY while a
  submodule PR of its set is unmerged; do not move a pointer to a merged
  commit whose tree differs from the reviewed head's.
- Either role: the manifest is pointers plus facts — if you find yourself
  copying rule text from the contract into a PR comment beyond the filled
  table, you are restating instead of referencing.

## Verification

Author: PR exists with contract-ordered body, pre-filled table, resolving
evidence links, commands actually run. Reviewer: PR comment with confirmed
table, anchored findings, verification outcomes, verdict, and stamp on READY.
A human reading only the PR (author case) or the comment (reviewer case) can
decide without reading the diff.
