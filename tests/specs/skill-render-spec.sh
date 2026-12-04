#!/usr/bin/env bash
# Verify the skill render pipeline: dist/ is up to date with canonical sources,
# and each harness tree uses the correct harness-specific delegation syntax.
# Requirement: FR-007
# Requirement: FR-008
# Requirement: NFR-003
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../lib/common.sh
source "$SCRIPT_DIR/../lib/common.sh"

require_commands node >/dev/null

REPO_ROOT="$(repo_root)"
PASS=0 FAIL=0

pass() { PASS=$((PASS + 1)); printf '  PASS: %s\n' "$1"; }
fail() { FAIL=$((FAIL + 1)); printf '  FAIL: %s\n' "$1" >&2; }

# ============================================================
printf 'Skill render pipeline verification\n'
printf '==================================\n\n'

# Harness profiles exist and are valid JSON (OpenCode retired by ADR 0011;
# Antigravity added by ADR 0013)
for harness in pi hermes antigravity; do
  profile="$REPO_ROOT/harnesses/${harness}.json"
  if node -e "JSON.parse(require('fs').readFileSync('$profile','utf8'))" 2>/dev/null; then
    pass "Harness profile '${harness}.json' is valid JSON"
  else
    fail "Harness profile '${harness}.json' is missing or invalid JSON"
  fi
done
if [[ -e "$REPO_ROOT/harnesses/opencode.json" || -e "$REPO_ROOT/dist/skills/opencode" ]]; then
  fail "OpenCode harness profile / rendered tree must be absent (retired by ADR 0011)"
else
  pass "OpenCode harness profile and rendered tree are absent (retired by ADR 0011)"
fi

# Renderer has valid syntax
if node --check "$REPO_ROOT/tools/render-skills.mjs" 2>/dev/null; then
  pass "render-skills.mjs has valid syntax"
else
  fail "render-skills.mjs has syntax errors"
fi

# dist/ must match a fresh render (drift gate). This is the core contract:
# canonical skills + harness profiles are the single source of truth.
if node "$REPO_ROOT/tools/render-skills.mjs" --check >/dev/null 2>&1; then
  pass "dist/skills/ is up to date with canonical sources + harness profiles"
else
  fail "dist/skills/ is stale — run: node tools/render-skills.mjs --write"
fi

# Skills that declare packaged references in skill-resources.json must render them
for harness in pi hermes antigravity; do
  for packaged in work-item/docs/references/delivery-pipeline.md \
                  work-item/docs/references/owner-policy.md \
                  architecture-model/tools/model-check.mjs \
                  architecture-model/references/pattern-catalog.md \
                  map-patterns/references/pattern-catalog.md \
                  assess-repo/references/pattern-catalog.md; do
    if [[ -f "$REPO_ROOT/dist/skills/${harness}/${packaged}" ]]; then
      pass "${harness} tree packages ${packaged}"
    else
      fail "${harness} tree is missing ${packaged} — check skill-resources.json"
    fi
  done
done

# Retired parallel-machinery and OpenCode skills must not be rendered anywhere
for retired in dynamic-create-plan dynamic-execute-plan dynamic-review-plan dynamic-review-code direct-plan create-team-plan review-team-plan create-team-worklog execution-orchestrator-team configure-opencode; do
  if [[ -e "$REPO_ROOT/dist/skills/pi/${retired}" || -e "$REPO_ROOT/dist/skills/hermes/${retired}" \
     || -e "$REPO_ROOT/dist/skills/antigravity/${retired}" ]]; then
    fail "${retired} is retired but still rendered"
  else
    pass "${retired} is not rendered (retired)"
  fi
done

# Canonical sources must NOT hardcode compatibility in their frontmatter block
# (the renderer injects it per harness). Body documentation may still mention it.
if node -e '
  const fs=require("fs"),path=require("path");
  const dir=path.join(process.argv[1],"skills");
  let bad=[];
  for(const name of fs.readdirSync(dir)){
    const f=path.join(dir,name,"SKILL.md");
    if(!fs.existsSync(f))continue;
    const src=fs.readFileSync(f,"utf8");
    if(!src.startsWith("---\n"))continue;
    const end=src.indexOf("\n---\n",4);
    const fm=src.slice(4,end);
    if(/^compatibility:/m.test(fm))bad.push(name);
  }
  if(bad.length){console.error(bad.join(","));process.exit(1);}
' "$REPO_ROOT" 2>/dev/null; then
  pass "canonical skills/ leave compatibility to the renderer"
else
  fail "canonical skills/ hardcode 'compatibility:' in frontmatter (renderer injects it)"
fi

# No unexpanded macros may survive into any rendered tree
if grep -rn '{{' "$REPO_ROOT/dist/skills/" >/dev/null 2>&1; then
  fail "rendered dist/ contains unexpanded {{...}} macros"
else
  pass "rendered dist/ has no unexpanded macros"
fi

# Pi tree uses Pi delegation syntax (subagent), never the OpenCode task tool
if grep -rn 'task(category=\|task({' "$REPO_ROOT/dist/skills/pi/" >/dev/null 2>&1; then
  fail "Pi tree must not contain OpenCode 'task(...)' delegation"
else
  pass "Pi tree uses only Pi-style delegation"
fi

# Pi, Hermes and Antigravity run the Frontier Pipeline (ADR 0007, ADR 0012,
# ADR 0013): all entry points, role skills, shared rules, and work-item render
# for every harness.
for harness in pi hermes antigravity; do
  for frontier in prototype scope run-plan run-epic map-patterns plan implement review \
                  architecture-model delegate test-quality work-item; do
    if [[ -f "$REPO_ROOT/dist/skills/${harness}/${frontier}/SKILL.md" ]]; then
      pass "${harness} tree renders ${frontier}"
    else
      fail "${harness} tree is missing ${frontier}"
    fi
  done
done

# configure-pi is Pi-only, project-scoped, and preserves the spawn-limit boundary.
if [[ -f "$REPO_ROOT/dist/skills/pi/configure-pi/SKILL.md" ]] \
  && grep -Fq '`.pi/settings.json`' "$REPO_ROOT/dist/skills/pi/configure-pi/SKILL.md" \
  && grep -Fq '`.pi/extensions/guardrails.json`' "$REPO_ROOT/dist/skills/pi/configure-pi/SKILL.md" \
  && grep -Fq '`.pi/session-autoname.json`' "$REPO_ROOT/dist/skills/pi/configure-pi/SKILL.md" \
  && grep -Fq 'seeds `github-copilot/gpt-6-luna`' "$REPO_ROOT/dist/skills/pi/configure-pi/SKILL.md" \
  && grep -Fq 'pathAccess.allowedPaths' "$REPO_ROOT/dist/skills/pi/configure-pi/SKILL.md" \
  && grep -Fq 'autoDenyPatterns' "$REPO_ROOT/dist/skills/pi/configure-pi/SKILL.md" \
  && grep -Fq 'maxSubagentSpawnsPerSession' "$REPO_ROOT/dist/skills/pi/configure-pi/SKILL.md" \
  && grep -Fq 'PI_SUBAGENT_MAX_SPAWNS_PER_SESSION=100 pi' "$REPO_ROOT/dist/skills/pi/configure-pi/SKILL.md" \
  && grep -Fq 'outside this project-scoped skill' "$REPO_ROOT/dist/skills/pi/configure-pi/SKILL.md"; then
  pass "configure-pi documents project settings, repository Guardrails, session naming, and spawn-limit boundaries"
else
  fail "configure-pi is missing Pi project settings, repository Guardrails, session naming, or spawn-limit boundaries"
fi

# Team mode was retired (ADR 0006): the Pi-only team skills are gone.
for gone in pi-team-plan pi-team-lead pi-team-worker; do
  if [[ ! -e "$REPO_ROOT/dist/skills/pi/${gone}" ]]; then
    pass "${gone} is absent from the Pi tree"
  else
    fail "${gone} must be absent from the Pi tree"
  fi
done
# The sequential pipeline is retired across all harnesses (ADR 0012; OpenCode
# retired by ADR 0011). None of the 14 retired sequential skills may render.
for sequential in discovery design discover-and-design discover-and-design-simple \
                  research review-approach review-epic create-plan review-plan \
                  create-worklog execute-task execution-orchestrator review-code \
                  prototype-first; do
  if [[ -e "$REPO_ROOT/dist/skills/pi/${sequential}" || -e "$REPO_ROOT/dist/skills/hermes/${sequential}" \
     || -e "$REPO_ROOT/dist/skills/antigravity/${sequential}" ]]; then
    fail "${sequential} is retired (ADR 0012) but still rendered"
  else
    pass "${sequential} is not rendered anywhere (retired by ADR 0012)"
  fi
done
for hermes_only in skill-sync software-development; do
  if [[ -e "$REPO_ROOT/dist/skills/pi/${hermes_only}" ]]; then
    fail "${hermes_only} (hermes-only) leaked into the pi tree"
  else
    pass "${hermes_only} is excluded from the pi tree"
  fi
  if [[ -f "$REPO_ROOT/dist/skills/hermes/${hermes_only}/SKILL.md" ]]; then
    pass "${hermes_only} is present in the Hermes tree"
  else
    fail "${hermes_only} is missing from the Hermes tree"
  fi
done
# Harness-restricted skills stay in their own trees: the Pi-only and
# Hermes-only skills never render for Antigravity (ADR 0013).
for restricted in configure-pi skill-sync software-development; do
  if [[ -e "$REPO_ROOT/dist/skills/antigravity/${restricted}" ]]; then
    fail "${restricted} is restricted to another harness but rendered for Antigravity"
  else
    pass "${restricted} is excluded from the Antigravity tree"
  fi
done

# Per-harness discoverability: hiddenSkills in harnesses/pi.json must render
# disable-model-invocation in frontmatter for Pi only, never leak into Hermes
# (Antigravity hides only create-skills, ADR 0013).
for hidden in configure-pi create-skills; do
  if grep -Eq '^disable-model-invocation: true$' "$REPO_ROOT/dist/skills/pi/${hidden}/SKILL.md"; then
    pass "${hidden} is hidden from the Pi system prompt"
  else
    fail "${hidden} should be hidden from the Pi system prompt"
  fi
  if [[ -f "$REPO_ROOT/dist/skills/hermes/${hidden}/SKILL.md" ]] \
     && grep -Eq '^disable-model-invocation:' "$REPO_ROOT/dist/skills/hermes/${hidden}/SKILL.md"; then
    fail "${hidden} discoverability must not leak into the Hermes tree"
  else
    pass "${hidden} discoverability does not leak into the Hermes tree"
  fi
done
if grep -Eq '^disable-model-invocation: true$' "$REPO_ROOT/dist/skills/antigravity/create-skills/SKILL.md"; then
  pass "create-skills is hidden from the Antigravity system prompt"
else
  fail "create-skills should be hidden from the Antigravity system prompt"
fi
for shown in assess-repo; do
  if grep -Fq 'disable-model-invocation' "$REPO_ROOT/dist/skills/pi/${shown}/SKILL.md"; then
    fail "${shown} must remain discoverable in Pi"
  else
    pass "${shown} remains discoverable in Pi"
  fi
done

# Retired parallel resources must not be referenced by any rendered skill.
if grep -rqE 'dynamic-(create|execute|review)|execution-orchestrator-team|create-team-plan' "$REPO_ROOT/dist/skills/pi" "$REPO_ROOT/dist/skills/hermes" "$REPO_ROOT/dist/skills/antigravity" 2>/dev/null; then
  fail "rendered skills must not reference retired parallel machinery"
else
  pass "rendered skills reference no retired parallel machinery"
fi

# Every rendered SKILL.md must carry the harness-correct compatibility value
for harness in pi hermes antigravity; do
  bad=0
  while IFS= read -r f; do
    if ! grep -q "^compatibility: ${harness}$" "$f"; then bad=$((bad + 1)); fi
  done < <(find "$REPO_ROOT/dist/skills/${harness}" -name SKILL.md)
  if [[ "$bad" -eq 0 ]]; then
    pass "All ${harness} skills declare compatibility: ${harness}"
  else
    fail "${bad} ${harness} skill(s) have wrong compatibility frontmatter"
  fi
done

# ------------------------------------------------------------
# Antigravity (ADR 0013) runs inside T3 Code from its global skill store. The
# profile names that store and hides exactly the authoring skill Pi hides
# (configure-pi is not rendered there at all). It carries no delegationStyle,
# roles, or notes on purpose: a {{delegate}}/{{note}} macro rendered for
# Antigravity must fail the renderer until the profile is extended. The tree
# exposes the same model-visible skills as Pi so an Antigravity orchestrator
# can run the Frontier Pipeline.
if node -e '
const p = JSON.parse(require("fs").readFileSync(process.argv[1], "utf8"));
process.exit(p.compatibility === "antigravity"
  && p.skillPathPrefix === "~/.gemini/config/skills/"
  && JSON.stringify(p.hiddenSkills) === JSON.stringify(["create-skills"])
  && p.delegationStyle === undefined
  && Object.keys(p.roles ?? {}).length === 0
  && Object.keys(p.notes ?? {}).length === 0 ? 0 : 1);
' "$REPO_ROOT/harnesses/antigravity.json"; then
  pass "harnesses/antigravity.json targets ~/.gemini/config/skills/, hides create-skills, and carries no macro mappings"
else
  fail "harnesses/antigravity.json must set compatibility antigravity, skillPathPrefix ~/.gemini/config/skills/, hiddenSkills [create-skills], and no delegationStyle, roles, or notes"
fi
model_visible() {
  node -e '
const fs = require("node:fs"), path = require("node:path");
const root = process.argv[1];
process.stdout.write(fs.readdirSync(root).filter((d) => {
  const f = path.join(root, d, "SKILL.md");
  return fs.existsSync(f) && !/^disable-model-invocation: true$/m.test(fs.readFileSync(f, "utf8"));
}).sort().join(" "));
' "$REPO_ROOT/dist/skills/$1"
}
if [[ -d "$REPO_ROOT/dist/skills/antigravity" ]]; then
  AG_VISIBLE="$(model_visible antigravity)"
  PI_VISIBLE="$(model_visible pi)"
  if [[ "$AG_VISIBLE" == "$PI_VISIBLE" ]]; then
    pass "Antigravity exposes the same model-visible skills as Pi ($(wc -w <<<"$AG_VISIBLE") skills)"
  else
    fail "Antigravity model-visible skills differ from Pi: antigravity=[$AG_VISIBLE] pi=[$PI_VISIBLE]"
  fi
else
  fail "dist/skills/antigravity is missing — run: node tools/render-skills.mjs --write"
fi
# Antigravity returns at most 800 lines / 46,080 bytes per file read, so every
# rendered SKILL.md must fit one read. The Agent Skills standard bounds (name
# at most 64 characters, description at most 1,024) keep a skill inside
# Antigravity's shared customization budget; the 24,000-byte preload cap is
# advisory (docs/skill-rendering.md) and not asserted here.
if [[ -d "$REPO_ROOT/dist/skills/antigravity" ]] && node -e '
const fs = require("node:fs"), path = require("node:path");
const root = process.argv[1];
const bad = [];
for (const d of fs.readdirSync(root)) {
  const f = path.join(root, d, "SKILL.md");
  if (!fs.existsSync(f)) continue;
  const text = fs.readFileSync(f, "utf8");
  const lines = text.replace(/\n$/, "").split("\n").length;
  const bytes = Buffer.byteLength(text);
  const description = (text.match(/^description:[ \t]*(.*)$/m) || [])[1] || "";
  if (lines > 800 || bytes > 46080 || description.length > 1024 || d.length > 64) {
    bad.push(`${d}: ${lines} lines, ${bytes} bytes, ${description.length}-char description`);
  }
}
if (bad.length) { console.error(bad.join("\n")); process.exit(1); }
' "$REPO_ROOT/dist/skills/antigravity"; then
  pass "Every Antigravity SKILL.md fits one read (800 lines, 46,080 bytes) and its description fits 1,024 characters"
else
  fail "An Antigravity SKILL.md exceeds the single-read or description limit"
fi

# ============================================================
# Every rendered Pi delegation block must be syntactically valid JavaScript.
# Prompts are prose and may contain quotes or backslashes; raw interpolation
# silently emitted broken snippets before the renderer encoded them properly.
if node -e '
const fs = require("fs"), path = require("path");
let bad = 0, n = 0;
const root = path.join(process.argv[1], "dist", "skills", "pi");
for (const d of fs.readdirSync(root)) {
  const f = path.join(root, d, "SKILL.md");
  if (!fs.existsSync(f)) continue;
  for (const m of fs.readFileSync(f, "utf8").matchAll(/^subagent\(\{[\s\S]*?^\}\)$/gm)) {
    n += 1;
    try { new Function("subagent", "return " + m[0]); }
    catch (e) { bad += 1; console.error(`invalid subagent block in ${d}: ${e.message}`); }
  }
}
// No Pi skill renders a delegation block today: the frontier skills describe
// delegation in prose. Any block a later skill adds is still checked here.
process.exit(bad === 0 ? 0 : 1);
' "$REPO_ROOT"; then
  pass "every rendered Pi subagent block is valid JavaScript"
else
  fail "a rendered Pi subagent block is not valid JavaScript"
fi

# Hermes alignment (ADR 0012): Hermes routes through software-development into
# the Frontier Pipeline and packages its operational references.
H="$REPO_ROOT/dist/skills/hermes"
for s in scope run-plan run-epic work-item babysit-pr software-development skill-sync; do
  if [[ -f "$H/$s/SKILL.md" ]]; then pass "hermes tree renders $s"; else fail "hermes tree is missing $s"; fi
done
for r in execution-modes.md testing-strategy.md agent-roles.md; do
  if [[ -f "$H/software-development/references/$r" ]]; then pass "software-development packages $r"; else fail "software-development lacks references/$r"; fi
done
if grep -Fq '## Hermes (`pi -p`)' "$H/delegate/references/launching-a-role.md"; then
  pass "hermes delegate ships the pi -p launcher instructions"
else
  fail "hermes delegate is missing pi -p launcher instructions"
fi

printf '\n'
# ============================================================
# Delegation through T3 (ADR 0009): one launcher reference in delegate, a role
# resolver, process skills that say "launch role X", and the visibility split.
# Requirement: FR-008

DELEGATE_DIST="$REPO_ROOT/dist/skills/pi/delegate"
if [[ -f "$DELEGATE_DIST/references/launching-a-role.md" ]] \
  && grep -Fq 'delegate_task' "$DELEGATE_DIST/references/launching-a-role.md" \
  && grep -Fq 't3_thread_send' "$DELEGATE_DIST/references/launching-a-role.md" \
  && grep -Fq 'task_cancel' "$DELEGATE_DIST/references/launching-a-role.md" \
  && grep -Fq 'childThreadId' "$DELEGATE_DIST/references/launching-a-role.md" \
  && grep -Fq 'role.mjs' "$DELEGATE_DIST/references/launching-a-role.md" \
  && grep -Fq 'subagent' "$DELEGATE_DIST/references/launching-a-role.md"; then
  pass "delegate ships references/launching-a-role.md with both launcher forms and run ids"
else
  fail "delegate/references/launching-a-role.md is missing or lacks the T3 and terminal launcher forms"
fi
if [[ -f "$DELEGATE_DIST/role.mjs" ]]; then
  pass "delegate renders role.mjs next to its SKILL.md"
else
  fail "delegate does not render role.mjs"
fi
if grep -Eq '^#+ Launching a role$' "$DELEGATE_DIST/SKILL.md" \
  && grep -Fq 'references/launching-a-role.md' "$DELEGATE_DIST/SKILL.md"; then
  pass "delegate SKILL.md has a Launching a role section pointing at the reference"
else
  fail "delegate SKILL.md lacks the Launching a role section"
fi

for process in scope run-plan run-epic plan implement review map-patterns; do
  f="$REPO_ROOT/dist/skills/pi/${process}/SKILL.md"
  if [[ -f "$f" ]] && grep -Fqi 'launch role' "$f" && grep -Fq 'Launching a role' "$f" \
     && ! grep -Eq '`subagent`|subagent\(|pi-subagents' "$f"; then
    pass "${process} launches roles through delegate, not the subagent tool"
  else
    fail "${process} must say 'launch role X' pointing at delegate → Launching a role, and name no subagent tool"
  fi
done

# Visibility split (ADR 0009): process skills stay visible; the hidden
# list in harnesses/pi.json stays exactly the two authoring skills.
if node -e 'const h=require(process.argv[1]);process.exit(JSON.stringify(h.hiddenSkills)==="[\"configure-pi\",\"create-skills\"]"?0:1)' "$REPO_ROOT/harnesses/pi.json"; then
  pass "harnesses/pi.json hiddenSkills is exactly configure-pi and create-skills"
else
  fail "harnesses/pi.json hiddenSkills must stay exactly configure-pi and create-skills"
fi
for visible in scope run-plan run-epic prototype map-patterns assess-repo delegate backlog \
               triage-backlog work-item pull-request babysit-pr plan implement review architecture-model test-quality; do
  if [[ -f "$REPO_ROOT/dist/skills/pi/${visible}/SKILL.md" ]] \
     && ! grep -Fq 'disable-model-invocation' "$REPO_ROOT/dist/skills/pi/${visible}/SKILL.md"; then
    pass "${visible} stays visible to the model in Pi"
  else
    fail "${visible} must stay visible to the model in Pi"
  fi
done

# ------------------------------------------------------------
# role.mjs resolver regression. Run as `node skills/delegate/role.mjs <role>`
# from a project directory, with PI_CODING_AGENT_DIR pointing at the user
# config. Precedence: project .pi/settings.json subagents.agentOverrides, then
# the user's settings.json, then the agents/<role>.md frontmatter.
ROLE_TMP="$(mktemp -d)"
trap 'rm -rf "$ROLE_TMP"' EXIT
ROLE_PROJECT="$ROLE_TMP/project"
ROLE_AGENT_DIR="$ROLE_TMP/agent"
mkdir -p "$ROLE_PROJECT/.pi" "$ROLE_PROJECT/skills/delegate" "$ROLE_AGENT_DIR/agents"
ln -s "$REPO_ROOT/skills/delegate/role.mjs" "$ROLE_PROJECT/skills/delegate/role.mjs"
cat >"$ROLE_PROJECT/.pi/settings.json" <<'JSON'
{"subagents":{"agentOverrides":{"reviewer":{"model":"zai-coding-plan/glm-5.3","thinking":"low"}}}}
JSON
cat >"$ROLE_AGENT_DIR/settings.json" <<'JSON'
{"subagents":{"agentOverrides":{"planner":{"model":"openai-codex/gpt-6.2-sol","thinking":"high"},"reviewer":{"model":"openai-codex/gpt-5.6-luna","thinking":"medium"}}}}
JSON
cat >"$ROLE_AGENT_DIR/agents/reviewer.md" <<'MD'
---
name: reviewer
description: fixture reviewer
model: github-copilot/claude-opus-5.5
thinking: high
skill: review, test-quality, delegate
---
Fixture body.
MD
cat >"$ROLE_AGENT_DIR/agents/planner.md" <<'MD'
---
name: planner
description: fixture planner
model: github-copilot/gpt-6.1-sol
thinking: medium
---
Fixture body.
MD
cat >"$ROLE_AGENT_DIR/agents/helper.md" <<'MD'
---
name: helper
description: fixture helper
model: zai-coding-plan/glm-5.3-flash
thinking: low
skill: test-quality
---
Fixture body.
MD

role_json() {
  (cd "$ROLE_PROJECT" && PI_CODING_AGENT_DIR="$ROLE_AGENT_DIR" node skills/delegate/role.mjs "$1" 2>/dev/null) || true
}

json_expect() {
  local description="$1" json="$2" expression="$3"
  if printf '%s' "$json" | node -e 'const j = JSON.parse(require("fs").readFileSync(0, "utf8")); process.exit((('"$expression"')) ? 0 : 1);' 2>/dev/null; then
    pass "$description"
  else
    printf '    resolver output: %s\n' "${json:-<empty>}" >&2
    fail "$description"
  fi
}

REVIEWER_JSON="$(role_json reviewer)"
json_expect 'role.mjs: project override beats user settings and frontmatter' "$REVIEWER_JSON" \
  'j.role === "reviewer" && j.model === "zai-coding-plan/glm-5.3" && j.thinking === "low"'
json_expect 'role.mjs: frontmatter skills and skill paths are reported' "$REVIEWER_JSON" \
  'JSON.stringify(j.skills) === JSON.stringify(["review", "test-quality", "delegate"]) && j.skillPaths.length === 3 && j.skillPaths.every((p) => p.endsWith("/SKILL.md"))'

PLANNER_JSON="$(role_json planner)"
json_expect 'role.mjs: user settings override beats frontmatter when no project entry exists' "$PLANNER_JSON" \
  'j.model === "openai-codex/gpt-6.2-sol" && j.thinking === "high"'

HELPER_JSON="$(role_json helper)"
json_expect 'role.mjs: frontmatter is used when no override exists' "$HELPER_JSON" \
  'j.model === "zai-coding-plan/glm-5.3-flash" && j.thinking === "low" && JSON.stringify(j.skills) === JSON.stringify(["test-quality"])'

json_expect 'role.mjs: delegate skill grants mayDelegate' "$REVIEWER_JSON" 'j.mayDelegate === true'
json_expect 'role.mjs: roles without delegate skill do not get mayDelegate' "$HELPER_JSON" 'j.mayDelegate === false'

if (cd "$ROLE_PROJECT" && PI_CODING_AGENT_DIR="$ROLE_AGENT_DIR" node skills/delegate/role.mjs no-such-role >/dev/null 2>&1); then
  fail 'role.mjs must exit non-zero for a role with no agent file or override'
else
  pass 'role.mjs exits non-zero for an unknown role'
fi

printf 'Results: %d passed, %d failed\n' "$PASS" "$FAIL"
if [[ "$FAIL" -gt 0 ]]; then
  exit 1
fi
