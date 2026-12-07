#!/usr/bin/env bash
# Verify skill content quality: templates exist, skills have required sections
# Requirement: FR-007
# Requirement: FR-008
# Requirement: FR-009
# Requirement: FR-010
# Requirement: NFR-003
# Requirement: OPR-003
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "$SCRIPT_DIR/../lib/common.sh"

REPO_ROOT="$(repo_root)"
PASS=0 FAIL=0

pass() { PASS=$((PASS + 1)); printf '  PASS: %s\n' "$1"; }
fail() { FAIL=$((FAIL + 1)); printf '  FAIL: %s\n' "$1" >&2; }

assert_skill_has_section() {
  local skill_path="$1" section="$2" desc="$3"
  if grep -qi "^## *${section}" "$skill_path" 2>/dev/null || grep -qi "^# *${section}" "$skill_path" 2>/dev/null; then
    pass "$desc"
  else
    fail "$desc (missing '## ${section}' in $(basename "$(dirname "$skill_path")"))"
  fi
}

assert_references_valid() {
  local skill_dir="$1" skill_name="$2"
  local ref_dir="$skill_dir/references"
  if [[ ! -d "$ref_dir" ]]; then
    return 0  # References are optional
  fi
  local count
  count=$(find "$ref_dir" -type f | wc -l)
  if [[ "$count" -gt 0 ]]; then
    pass "Skill '${skill_name}' has ${count} reference file(s)"
    for ref in "$ref_dir"/*; do
      if [[ -s "$ref" ]]; then
        pass "Skill '${skill_name}' reference $(basename "$ref") is non-empty"
      else
        fail "Skill '${skill_name}' reference $(basename "$ref") is empty"
      fi
    done
  fi
}

# ============================================================
printf 'Skill content verification\n'
printf '==========================\n\n'

# Skills that carry references
SKILLS_WITH_REFS=(assess-repo)
for skill in "${SKILLS_WITH_REFS[@]}"; do
  assert_references_valid "$REPO_ROOT/skills/$skill" "$skill"
done

# Frontier Pipeline skills (ADR 0007 + ADR 0012): verify core contracts
if grep -qi 'PROTOTYPE.md' "$REPO_ROOT/skills/scope/SKILL.md" \
  && grep -qi 'documented scope' "$REPO_ROOT/skills/scope/SKILL.md"; then
  pass "scope accepts both prototype and documented-scope inputs"
else
  fail "scope must accept both PROTOTYPE.md and documented scope inputs"
fi

if grep -qi 'model.docent.json' "$REPO_ROOT/skills/plan/SKILL.md" \
  && grep -qi 'documented scope' "$REPO_ROOT/skills/plan/SKILL.md" \
  && grep -Fq 'sequences[]' "$REPO_ROOT/skills/plan/SKILL.md"; then
  pass "plan writes model.docent.json with sequences[] from prototype or documented scope"
else
  fail "plan must reference model.docent.json, documented scope, and sequences[]"
fi

if grep -Fq 'sequences[]' "$REPO_ROOT/skills/architecture-model/SKILL.md" \
  && grep -Fq 'docent render' "$REPO_ROOT/skills/architecture-model/SKILL.md" \
  && grep -Fq 'sequence:<id>' "$REPO_ROOT/skills/architecture-model/SKILL.md"; then
  pass "architecture-model covers sequences[], docent render, and sequence:<id> deviations"
else
  fail "architecture-model must cover sequences[], docent render, and sequence:<id> deviations"
fi

if grep -qi 'model-check' "$REPO_ROOT/skills/implement/SKILL.md" \
  && grep -qi 'test-quality' "$REPO_ROOT/skills/implement/SKILL.md"; then
  pass "implement enforces model-check and test-quality"
else
  fail "implement must reference model-check and test-quality"
fi

if grep -qi 'review\.md' "$REPO_ROOT/skills/review/SKILL.md" \
  && grep -qi 'model.docent.json' "$REPO_ROOT/skills/review/SKILL.md" \
  && grep -Fq 'sequences[]' "$REPO_ROOT/skills/review/SKILL.md"; then
  pass "review verifies model.docent.json, sequences[], and records the review.md ledger"
else
  fail "review must reference review.md ledger, model.docent.json, and sequences[]"
fi

if grep -Fq 'missing-pattern-catalog' "$REPO_ROOT/skills/work-item/SKILL.md" \
  && grep -Fq 'stage=Plan' "$REPO_ROOT/skills/work-item/SKILL.md" \
  && grep -Fq 'Autonomy: auto' "$REPO_ROOT/skills/work-item/SKILL.md" \
  && grep -Fq 'run-plan' "$REPO_ROOT/skills/work-item/SKILL.md"; then
  pass "work-item implements Frontier Plan gate, missing-pattern-catalog block, Autonomy: auto rule, and run-plan handoff"
else
  fail "work-item is missing Frontier Pipeline contract elements"
fi

# The shared launch recipe covers T3 and terminal Pi only (Hermes no longer
# runs its own role delegation).
if grep -Fq '## T3' "$REPO_ROOT/docs/references/launching-a-role.md" \
  && grep -Fq '## Terminal Pi' "$REPO_ROOT/docs/references/launching-a-role.md" \
  && ! grep -Fq 'pi -p' "$REPO_ROOT/docs/references/launching-a-role.md"; then
  pass "launching-a-role reference covers T3 and terminal Pi, with no Hermes launcher"
else
  fail "docs/references/launching-a-role.md must cover T3 and terminal Pi and name no Hermes pi -p launcher"
fi

# Requirement trace in the Frontier skills (ADR 0014): a plan on a requirements-maintaining
# repo names the requirements it satisfies or changes and the documents it edits.
# Requirement: FR-010
if grep -Fq 'Requirement refs' "$REPO_ROOT/skills/plan/SKILL.md" \
  && grep -Fq 'A `findings/` directory' "$REPO_ROOT/skills/plan/SKILL.md" \
  && grep -Fq 'existing workflow spec' "$REPO_ROOT/skills/plan/SKILL.md"; then
  pass "plan requires Requirement refs, keeps its evidence in the plan directory's findings directory, and extends the use case's workflow spec"
else
  fail "plan must carry the requirement refs, findings-directory, and workflow-spec hooks"
fi

if grep -Fq 'Requirement refs' "$REPO_ROOT/skills/review/SKILL.md" \
  && grep -Fq 'major (`scope`)' "$REPO_ROOT/skills/review/SKILL.md" \
  && grep -Fq 'that workflow spec ran' "$REPO_ROOT/skills/review/SKILL.md"; then
  pass "review raises missing requirement refs as a major (scope) and checks the requirement documents, the invariants and the workflow spec in code mode"
else
  fail "review must check requirement refs in plan mode and the requirement documents, invariants and workflow spec in code mode"
fi

if grep -Fq "requirement's invariant" "$REPO_ROOT/skills/test-quality/SKILL.md"; then
  pass "test-quality lets a requirement invariant be the contract a test names"
else
  fail "test-quality must let a requirement invariant be the contract a test names"
fi

if grep -Fq 'use case or sequence document' "$REPO_ROOT/skills/scope/SKILL.md"; then
  pass "scope accepts a use case or sequence document as documented scope"
else
  fail "scope must accept a use case or sequence document as documented scope"
fi

# assess-repo offers the sequence-doc layout by posture (ADR 0014)
# Requirement: FR-009
if grep -Fq 'Option A2: Sequence-doc layout' "$REPO_ROOT/skills/assess-repo/SKILL.md" \
  && grep -Fq 'templates/requirements-sequence-docs/' "$REPO_ROOT/skills/assess-repo/SKILL.md" \
  && [[ -s "$REPO_ROOT/skills/assess-repo/templates/requirements-sequence-docs/README.md" ]] \
  && ! grep -Fq 'Draft requirement changes live in brief/approach/plan artifacts' "$REPO_ROOT/skills/assess-repo/SKILL.md"; then
  pass "assess-repo offers Option A2 from its scaffold and no longer routes drafts through retired sequential artifacts"
else
  fail "assess-repo must offer the sequence-doc layout (Option A2) with its scaffold"
fi

if cmp -s "$REPO_ROOT/docs/references/standard-test-levels.md" "$REPO_ROOT/skills/assess-repo/references/standard-test-levels.md" \
  && grep -Fq 'One E2E workflow spec per use case' "$REPO_ROOT/docs/references/standard-test-levels.md"; then
  pass "standard-test-levels copies are identical and carry the one-workflow-spec-per-use-case rule"
else
  fail "standard-test-levels copies must be identical and carry the one-workflow-spec-per-use-case rule"
fi

# The pull-request skill follows the Frontier prototype handoff: scenarios come
# from PROTOTYPE.md in the plan directory, not a sequential-era findings file,
# and the plan directory's copy stays in the diff.
if grep -Fq 'Path: prototype-first' "$REPO_ROOT/skills/pull-request/SKILL.md" \
  || grep -Fq 'findings/prototype.md' "$REPO_ROOT/skills/pull-request/SKILL.md"; then
  fail "pull-request must not reference the retired prototype-first path or findings/prototype.md"
elif grep -Fq "The plan directory's \`PROTOTYPE.md\`" "$REPO_ROOT/skills/pull-request/SKILL.md" \
  && grep -Fq 'artifact and is committed' "$REPO_ROOT/skills/pull-request/SKILL.md"; then
  pass "pull-request takes prototype scenarios from the plan directory's PROTOTYPE.md and keeps the plan copy in the diff"
else
  fail "pull-request must describe the Frontier prototype handoff (the plan directory's PROTOTYPE.md is committed)"
fi

# Requirement trace in the Frontier skills (ADR 0014): a plan on a requirements-maintaining
# repo names the requirements it satisfies or changes and the documents it edits.
# Requirement: FR-010
if grep -Fq 'Requirement refs' "$REPO_ROOT/skills/plan/SKILL.md" \
  && grep -Fq 'A `findings/` directory' "$REPO_ROOT/skills/plan/SKILL.md" \
  && grep -Fq 'existing workflow spec' "$REPO_ROOT/skills/plan/SKILL.md"; then
  pass "plan requires Requirement refs, keeps its evidence in the plan directory's findings directory, and extends the use case's workflow spec"
else
  fail "plan must carry the requirement refs, findings-directory, and workflow-spec hooks"
fi

if grep -Fq 'Requirement refs' "$REPO_ROOT/skills/review/SKILL.md" \
  && grep -Fq 'major (`scope`)' "$REPO_ROOT/skills/review/SKILL.md" \
  && grep -Fq 'that workflow spec ran' "$REPO_ROOT/skills/review/SKILL.md"; then
  pass "review raises missing requirement refs as a major (scope) and checks the requirement documents, the invariants and the workflow spec in code mode"
else
  fail "review must check requirement refs in plan mode and the requirement documents, invariants and workflow spec in code mode"
fi

if grep -Fq "requirement's invariant" "$REPO_ROOT/skills/test-quality/SKILL.md"; then
  pass "test-quality lets a requirement invariant be the contract a test names"
else
  fail "test-quality must let a requirement invariant be the contract a test names"
fi

if grep -Fq 'use case or sequence document' "$REPO_ROOT/skills/scope/SKILL.md"; then
  pass "scope accepts a use case or sequence document as documented scope"
else
  fail "scope must accept a use case or sequence document as documented scope"
fi

# assess-repo offers the sequence-doc layout by posture (ADR 0014)
# Requirement: FR-009
if grep -Fq 'Option A2: Sequence-doc layout' "$REPO_ROOT/skills/assess-repo/SKILL.md" \
  && grep -Fq 'templates/requirements-sequence-docs/' "$REPO_ROOT/skills/assess-repo/SKILL.md" \
  && [[ -s "$REPO_ROOT/skills/assess-repo/templates/requirements-sequence-docs/README.md" ]] \
  && ! grep -Fq 'Draft requirement changes live in brief/approach/plan artifacts' "$REPO_ROOT/skills/assess-repo/SKILL.md"; then
  pass "assess-repo offers Option A2 from its scaffold and no longer routes drafts through retired sequential artifacts"
else
  fail "assess-repo must offer the sequence-doc layout (Option A2) with its scaffold"
fi

if cmp -s "$REPO_ROOT/docs/references/standard-test-levels.md" "$REPO_ROOT/skills/assess-repo/references/standard-test-levels.md" \
  && grep -Fq 'One E2E workflow spec per use case' "$REPO_ROOT/docs/references/standard-test-levels.md"; then
  pass "standard-test-levels copies are identical and carry the one-workflow-spec-per-use-case rule"
else
  fail "standard-test-levels copies must be identical and carry the one-workflow-spec-per-use-case rule"
fi

# The pull-request skill follows the Frontier prototype handoff: scenarios come
# from PROTOTYPE.md in the plan directory, not a sequential-era findings file,
# and the plan directory's copy stays in the diff.
if grep -Fq 'Path: prototype-first' "$REPO_ROOT/skills/pull-request/SKILL.md" \
  || grep -Fq 'findings/prototype.md' "$REPO_ROOT/skills/pull-request/SKILL.md"; then
  fail "pull-request must not reference the retired prototype-first path or findings/prototype.md"
elif grep -Fq "The plan directory's \`PROTOTYPE.md\`" "$REPO_ROOT/skills/pull-request/SKILL.md" \
  && grep -Fq 'artifact and is committed' "$REPO_ROOT/skills/pull-request/SKILL.md"; then
  pass "pull-request takes prototype scenarios from the plan directory's PROTOTYPE.md and keeps the plan copy in the diff"
else
  fail "pull-request must describe the Frontier prototype handoff (the plan directory's PROTOTYPE.md is committed)"
fi

if [[ -f "$REPO_ROOT/tools/model-check.mjs" ]]; then
  pass "canonical tools/model-check.mjs exists"
else
  fail "canonical tools/model-check.mjs is missing"
fi

# Team mode was retired (ADR-0006): the Pi-only team skills and
# the team task reviewer are removed.
for gone in pi-team-plan pi-team-lead pi-team-worker; do
  if [[ ! -e "$REPO_ROOT/skills/$gone" ]]; then
    pass "${gone} is removed with team mode"
  else
    fail "${gone} is removed with team mode"
  fi
done
if [[ ! -e "$REPO_ROOT/agents/pi-team-reviewer.md" ]]; then
  pass "pi-team-reviewer agent is removed with team mode"
else
  fail "pi-team-reviewer agent is removed with team mode"
fi

# Sequential pipeline skills were retired across all harnesses (ADR 0012).
for sequential in discovery design discover-and-design discover-and-design-simple \
                  research review-approach review-epic create-plan review-plan \
                  create-worklog execute-task execution-orchestrator review-code \
                  prototype-first; do
  if [[ ! -e "$REPO_ROOT/skills/$sequential" ]]; then
    pass "${sequential} is removed (retired by ADR 0012)"
  else
    fail "${sequential} must be removed (retired by ADR 0012)"
  fi
done

if grep -Fq 'General model suggestion' "$REPO_ROOT/docs/orchestration.md" \
  && grep -Fq 'GitHub Copilot suggestion' "$REPO_ROOT/docs/orchestration.md" \
  && grep -Fq 'Role-to-runtime mapping' "$REPO_ROOT/docs/orchestration.md"; then
  pass "Orchestration docs separate role routing from general and Copilot model suggestions"
else
  fail "Orchestration docs are missing role or model recommendation tables"
fi

# ============================================================
printf '\n'
printf 'Results: %d passed, %d failed\n' "$PASS" "$FAIL"
if [[ "$FAIL" -gt 0 ]]; then
  exit 1
fi
