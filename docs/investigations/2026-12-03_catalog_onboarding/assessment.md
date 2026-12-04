# assess-repo report — engineering-agents

**Date:** 2026-12-03 · **Task:** TASK-0011 · **Mode:** full pass (Assess + Setup/Update)
**Branch:** `t3/frontier-pipeline-onboarding`, stacked on PR #46 (`t3/assess-skill-requirements-pattern`)

Owner's standing instruction (2026-12-03): accept all recommendations, decide
and continue. Every call this report makes is a dated decision in
`findings.md` (D1–D11), marked "to confirm in review". Canonical
requirement edits are not applied; they are proposed in the PR body.

## 1. Essential checklist

| Item | Status | Evidence |
|---|---|---|
| Root `AGENTS.md` with rules, tech stack, architecture, testing, coding rules, where tests go | ✓ | `AGENTS.md` (routing only; 11 sections) |
| Every route resolves to an existing doc | ✓ | `tests/specs/repo-readiness-docs-spec.sh` (330 assertions) |
| Architecture doc (purpose, surfaces, flows, boundaries) | ✓ | `docs/architecture.md` |
| Testing strategy with levels, scope, timing, prerequisites | ✓ | `docs/testing-strategy.md`; `tests/README.md` |
| Per-directory guides | ✓ | `agents/`, `skills/`, `tests/`, `nix/`, `templates/` `AGENTS.md` |
| Plans directory with README | ✓ | `plans/README.md` |
| Development commands documented and runnable | ✓ | `docs/development-environment.md`; `tests/run-tests.sh fast\|all\|full` |
| Backlog with ID, sections, capture and critical policy | ✓ | `docs/backlog.md`, `docs/references/task-tracking.md` |
| Requirements system with stable IDs and test citations | ✓ | `docs/requirements.md`, `docs/references/requirements.md` |
| Pattern catalog: path file, profile, entries | **added, all drafts** | `docs/patterns/` (7 entries, D7) |
| Agent guide names the path file | **added** | `AGENTS.md` → "Pattern Catalog" |

## 2. Important checklist

| Item | Status | Evidence / action |
|---|---|---|
| Diagram tooling installed | ✓ | `c4ish` 0.1.0 (`validate`, `code`, `profile`); not in the devShell, on PATH |
| Model configuration per role | ✓, fallback added | `agents/*.md` frontmatter; `nix/modules/pi/model-sets.nix`; manual fallback order now in `agents/README.md` |
| PR review hooks manifest | ✓, extended | `pr-review-hooks.md`: one input (`docs/patterns/README.md`), one rule (`@pattern` tag), one verification row (`catalog`) |
| Plan directory layout known to agents | ✓, extended | `plans/README.md` names the path file and the profile |
| Worktree pool, port ranges, parallel E2E | N/A | no dev server; the dispatchers create worktrees in bot clones, not here |
| Every test wired into a mode | **fixed** | two specs ran in no mode, one suite in nothing (D9) |

## 3. Recommended checklist

| Item | Status |
|---|---|
| `.llm/` rule files for process docs and Nix | ✓ (one routing line added for `docs/patterns/**`) |
| ADRs with index | ✓ `docs/adr/` |
| Issues and learnings log | ✓ `docs/issues_learnings.md` |
| Demo evidence for a UI change | N/A |

## 4. Agent Configuration

- **No `.pi/settings.json` for this repo** (D3). The repo ships the canonical
  agents; `.gitignore` ignores `.pi/*` by design, and a project override would
  shadow the installed model set at `role.mjs` resolution time.
- **Role → model assignment** is documented in `agents/README.md`: the
  `model:` line of each agent file, aligned with the model set
  (`direct`: Codex for plan-author and implementer, GLM for reviewer and
  helper; `copilot`: the Copilot models). The manual fallback order is:
  switch the model set, then override one role through
  `subagents.agentOverrides`; never edit an agent file for one machine.

## 5. Architecture model

| Question | Before | After this branch |
|---|---|---|
| Does the diagram tool run (`validate`, `code`, `profile`)? | yes | yes |
| Does the agent guide name a path file? | no | yes: `docs/patterns/path.json` |
| Is there a profile, with a catalog beside it? | no | yes: `profile.c4ish.json`, seven entries |
| Does every entry validate and resolve its golden example? | — | yes (`c4ish validate --strict` 0/0 ×7; `c4ish code` exit 0) |
| Is any pattern a plan is about to use still a draft? | — | **yes: all seven**, until the owner approves them |
| Does the plan guide say the model, plan and review files sit together and name the path file? | partly | yes |

## 6. Top priority recommendations

1. **Approve or amend the seven entries** (`docs/patterns/README.md`). Until
   then a plan that uses one draws it as proposed and gets a full read.
2. **Decide the two open shapes** (D7): bot comments through one poster, and
   the dispatch ledger. Each is a design call, not a catalog call.
3. **Approve the tool change that unblocks the skill entry**: let
   `tools/model-check.mjs#firstComment` read a whole-file tag from SKILL.md
   frontmatter (`docs/patterns/skill.md`).
4. **Add FRs, or accept no citation, for the tracker adapter, the dispatchers
   and the sweep** (D8). Proposed in the PR body; canonical, so not applied.
5. **Fix the twelve lint findings** in `scripts/gh-project.py` and
   `scripts/board-sync.py` in their own PR (D10); five change behaviour.

## 7. Test level mapping status

| Level | Scope | Timing | Prerequisites | Documented |
|---|---|---|---|---|
| unit (`tests/scripts/test_*.py`, `model-check.test.mjs`) | one script or tool | every fast run, through wrapper specs | none | ✓ `docs/testing-strategy.md` |
| fast (23 specs) | repo contracts, render, helpers, dispatchers | task completion gate | `nix develop` | ✓ |
| all (fast + flake eval + proof-set) | built Nix output | final gate before merge | Nix, network for fetches | ✓ |
| full (all + CLI smoke) | installed commands | before release | Nix | ✓ |
| E2E workflow spec per use case | — | — | — | N/A: the use cases are contributor contracts (D1) |

Wiring after D9: `pi-vendor-spec.sh` and `pi-module-content-spec.sh` run in
`fast`; `test_pipeline_workspace.py` runs in `pipeline-dispatch-spec.sh`.

## 8. Operational readiness findings

| # | Finding | Severity | Status |
|---|---|---|---|
| 1 | `pi-vendor-spec.sh`, `pi-module-content-spec.sh` wired into no mode | high | fixed `2bde378` |
| 2 | `test_pipeline_workspace.py` run by nothing | high | fixed `2bde378` |
| 3 | 21 false `Requirement: FR-001` citations under `tests/` | medium | fixed `cc864ba` (D8) |
| 4 | No check that a cited ID exists | medium | fixed `665dfb0` |
| 5 | Install-state spec pinned no exit code | medium | fixed `ae180f7` |
| 6 | `tests/README.md` Quick Commands omitted three specs | low | fixed `2bde378` |
| 7 | `docs/architecture.md` omitted `sync-skills.mjs` | low | fixed (this branch) |
| 8 | Skill `name == directory` documented, not enforced | medium | proposed |
| 9 | Twelve lint findings in two golden-example files | medium | proposed (D10) |
| 10 | Seven tools with no test: `sync-skills.mjs`, four trace/sim tools, `critical-path.py`, `measure-gate-cost.sh` | medium | proposed |
| 11 | Env vars undocumented in three scripts and one wrapper (26 variables) | low | proposed |
| 12 | Seven `.mjs` tools carry a shebang but no executable bit | low | proposed |
| 13 | No skill uses the `{{delegate:…}}` / `{{note:…}}` macros; role maps are exercised by fixtures only | info | recorded |
| 14 | Deprecated Nix attrs (`pkgs.system`, `stdenv.isLinux`) | low | known: TASK-0012 |

## 9. Task tracking status

| Hook | Status |
|---|---|
| System | Markdown backlog `docs/backlog.md` |
| Create with a stable `TASK-XXXX` id and a source backlink | ✓ |
| Reference ids in plans and PRs; a PR moves the item, never duplicates it | ✓ (`pr-review-hooks.md`) |
| Sections: Inbox, Up next, Ready, Done, Canceled, Icebox, Your turn | ✓ |
| Agent capture policy (no item without the owner's approval) | ✓ `AGENTS.md` |
| Critical-issue policy (raise now, never defer into the backlog) | ✓ |
| Which scheduled jobs run on this repo's own board | **hand over**: the `repositories` entry for `engineering-agents` in the board's `board.json` (owner, another machine) |

TASK-0011 moves to "In review" with the draft PR.

## 10. Requirements handling status

| Question | Answer |
|---|---|
| Posture | maintains requirements; single file (`docs/requirements.md`) |
| Layout under the sequence-doc model | single file, by the when-rule: a process repo whose use cases are contributor contracts and which has no per-use-case E2E suite (D1). PR #46's sentence and ADR 0014 hold. |
| Plan cites requirement ids | ✓ `plans/README.md` |
| Plan lists changes outside the model, including requirement docs | ✓ approval boundary in `AGENTS.md` |
| Validate and query | grep queries in the doc; now also a check that every cited id is defined (`665dfb0`) |
| Traceability index | not maintained (a discovery aid, not a coverage claim) |
| Retired entries kept with their reason; tests may cite them | ✓ FR-007, FR-008, NFR-003, OPR-003 |
| Not verified by any test | NFR-001; WF-003 and FR-003 beyond a structural check; OPR-002 |
| Canonical edits on this branch | none (D2); proposals in the PR body |

## 11. Quick wins applied on this branch

| Commit | Change |
|---|---|
| `cc864ba` | false FR-001 citations removed from 21 test files |
| `2bde378` | two specs wired into `fast`; orphaned suite wired; README Quick Commands completed |
| `ae180f7` | install-state helper exit codes pinned (0 · 2 · 3) |
| `665dfb0` | every `Requirement:` citation under `tests/` must name a defined id |
| `b3397c9` | seven golden examples tagged (`@pattern`) |
| this commit | catalog (7 entries, profile, path file, 7 diagrams), findings, this report, routing lines, review manifest rows, role → model assignment |

## 12. Handed over

- The board `repositories` entry for this repo (owner, on the board's
  machine).
- Provider keys on any other machine (z.ai for `direct`).
- No `home-manager switch` is needed for this branch: the Nix changes are
  comment lines.
