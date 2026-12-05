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
                  architecture-model test-quality work-item; do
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
for hermes_only in skill-sync; do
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
for restricted in configure-pi skill-sync; do
  if [[ -e "$REPO_ROOT/dist/skills/antigravity/${restricted}" ]]; then
    fail "${restricted} is restricted to another harness but rendered for Antigravity"
  else
    pass "${restricted} is excluded from the Antigravity tree"
  fi
done

# Per-harness discoverability: hiddenSkills in harnesses/pi.json must render
# disable-model-invocation in frontmatter for Pi only, never leak into Hermes
# (Antigravity hides nothing, ADR 0013).
for hidden in configure-pi; do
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
# Removed skills must stay gone from every tree: `delegate` (its advice is
# injected by T3; the launch recipe lives in docs/references/launching-a-role.md),
# `create-skills` (Pi-specific authoring notes, manual-only), and
# `software-development` (Hermes-only pipeline router; Hermes no longer runs
# the pipeline through its own subprocess delegation).
for gone in delegate create-skills software-development; do
  if [[ -e "$REPO_ROOT/skills/${gone}" || -e "$REPO_ROOT/dist/skills/pi/${gone}" \
     || -e "$REPO_ROOT/dist/skills/hermes/${gone}" || -e "$REPO_ROOT/dist/skills/antigravity/${gone}" ]]; then
    fail "${gone} was removed but is still present"
  else
    pass "${gone} is removed from canonical sources and every rendered tree"
  fi
done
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

# ------------------------------------------------------------
# Rendered bundles must be self-contained: every relative .md link in any
# rendered file (SKILL.md, references/, materialized docs/references/*) must
# resolve inside the bundle. The renderer rewrites links in materialized
# resources (siblings stay links, out-of-bundle targets become plain paths);
# skill-local files are copied verbatim, so a broken link here is a canonical
# source defect. Absolute URLs and bare-#anchor links are not checked.
broken_links=0
while IFS= read -r f; do
  d="$(dirname "$f")"
  while IFS= read -r link; do
    [[ -z "$link" ]] && continue
    if [[ ! -f "$d/$link" ]]; then
      printf '    broken link: %s -> %s\n' "${f#"$REPO_ROOT"/}" "$link" >&2
      broken_links=$((broken_links + 1))
    fi
  done < <(grep -oE '\]\([^)#:]+\.md' "$f" 2>/dev/null | sed 's/^](//')
done < <(find "$REPO_ROOT/dist/skills" -name '*.md' | sort)
if [[ "$broken_links" -eq 0 ]]; then
  pass "every relative .md link in dist/skills resolves inside its bundle"
else
  fail "$broken_links relative .md link(s) in dist/skills do not resolve (see above); fix the canonical source or the resource link rewrite"
fi
# The rewrite itself: a materialized resource links a sibling that is also
# materialized (work-item ships both delivery-pipeline.md and task-tracking.md)
# and names an out-of-bundle target as plain text, not a link.
if grep -Fq '[Task Tracking](task-tracking.md)' "$REPO_ROOT/dist/skills/pi/work-item/docs/references/delivery-pipeline.md" \
  && grep -Fq 'ADR 0011 (adr/0011-retire-opencode.md)' "$REPO_ROOT/dist/skills/pi/work-item/docs/references/delivery-pipeline.md" \
  && ! grep -Eq '\]\(\.\./adr/' "$REPO_ROOT/dist/skills/pi/work-item/docs/references/delivery-pipeline.md"; then
  pass "renderer rewrites resource links: sibling stays a bundle link, out-of-bundle target becomes plain text"
else
  fail "renderer must rewrite links in materialized resources (sibling -> bundle link; ../adr -> plain text)"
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
  && JSON.stringify(p.hiddenSkills) === JSON.stringify([])
  && p.delegationStyle === undefined
  && Object.keys(p.roles ?? {}).length === 0
  && Object.keys(p.notes ?? {}).length === 0 ? 0 : 1);
' "$REPO_ROOT/harnesses/antigravity.json"; then
  pass "harnesses/antigravity.json targets ~/.gemini/config/skills/, hides nothing, and carries no macro mappings"
else
  fail "harnesses/antigravity.json must set compatibility antigravity, skillPathPrefix ~/.gemini/config/skills/, hiddenSkills [], and no delegationStyle, roles, or notes"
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

# Hermes alignment (ADR 0012): Hermes consumes the Frontier Pipeline skills
# and the board/PR skills, but no longer runs its own role delegation: no
# `delegationStyle` or `roles` in its profile, no Hermes-only pipeline router.
H="$REPO_ROOT/dist/skills/hermes"
for s in scope run-plan run-epic work-item babysit-pr skill-sync; do
  if [[ -f "$H/$s/SKILL.md" ]]; then pass "hermes tree renders $s"; else fail "hermes tree is missing $s"; fi
done
if node -e 'const p=require(process.argv[1]);process.exit(p.delegationStyle===undefined&&Object.keys(p.roles??{}).length===0?0:1)' "$REPO_ROOT/harnesses/hermes.json"; then
  pass "harnesses/hermes.json carries no delegationStyle or roles (Hermes does not launch roles)"
else
  fail "harnesses/hermes.json must not carry delegationStyle or roles"
fi
if grep -rqE 'pi -p|hermes-pi' "$REPO_ROOT/dist/skills/pi" "$REPO_ROOT/dist/skills/antigravity"; then
  fail "rendered Pi/Antigravity skills still describe the Hermes pi -p launcher"
else
  pass "no Hermes launcher instructions reach the Pi or Antigravity trees"
fi

printf '\n'
# ============================================================
# Delegation through T3 (ADR 0009): one shared launch recipe, a role
# resolver, process skills that say "launch role X", and the visibility split.
# Requirement: FR-008

LAUNCH_REF="$REPO_ROOT/docs/references/launching-a-role.md"
if [[ -f "$LAUNCH_REF" ]] \
  && grep -Fq 'delegate_task' "$LAUNCH_REF" \
  && grep -Fq 't3_thread_send' "$LAUNCH_REF" \
  && grep -Fq 'task_cancel' "$LAUNCH_REF" \
  && grep -Fq 'childThreadId' "$LAUNCH_REF" \
  && grep -Fq 'tools/role.mjs' "$LAUNCH_REF" \
  && grep -Fq '/tools/role.mjs <role>' "$LAUNCH_REF" \
  && grep -Fq 'subagent' "$LAUNCH_REF" \
  && grep -Fq 'body' "$LAUNCH_REF" \
  && ! grep -Fq 'pi -p' "$LAUNCH_REF"; then
  pass "docs/references/launching-a-role.md covers T3 and terminal Pi, puts the role body in the task, resolves with the skill's own tools/role.mjs, and names no Hermes launcher"
else
  fail "docs/references/launching-a-role.md is missing or lacks the T3 and terminal launcher forms, the role-body rule, the installed-copy resolver path, or still names the Hermes launcher"
fi
if [[ -f "$REPO_ROOT/tools/role.mjs" ]] && ! grep -Fq 'mayDelegate' "$REPO_ROOT/tools/role.mjs"; then
  pass "tools/role.mjs exists and no longer derives mayDelegate from a delegate skill"
else
  fail "tools/role.mjs is missing or still carries the mayDelegate field"
fi
# Self-contained installs: a skill is consumed from the Nix store, never from
# a clone of this repository. Whatever the model is told to run must ship with
# the skill. The resolver is therefore a resource of every skill that names it,
# beside the recipe, and no rendered text may point the model at a checkout.
for skill in scope work-item run-plan run-epic plan implement review map-patterns assess-repo configure-pi; do
  if [[ -f "$REPO_ROOT/dist/skills/pi/${skill}/tools/role.mjs" ]] \
     && cmp -s "$REPO_ROOT/tools/role.mjs" "$REPO_ROOT/dist/skills/pi/${skill}/tools/role.mjs"; then
    pass "${skill} ships tools/role.mjs (installed copy, identical to the canonical tool)"
  else
    fail "${skill} must ship the role resolver as tools/role.mjs via skill-resources.json (identical to tools/role.mjs)"
  fi
done
# Every launching skill also ships the recipe beside the resolver.
for skill in scope work-item run-plan run-epic plan implement review map-patterns; do
  [[ -f "$REPO_ROOT/dist/skills/pi/${skill}/references/launching-a-role.md" && -f "$REPO_ROOT/dist/skills/pi/${skill}/tools/role.mjs" ]] \
    || fail "${skill} must ship references/launching-a-role.md and tools/role.mjs together"
done
# Nothing a model reads may assume this repository is cloned.
if grep -rniE 'engineering-agents checkout|clone (this|the) repo|run it from that checkout' \
     "$REPO_ROOT/dist/skills" "$REPO_ROOT/agents"; then
  fail "rendered skills or agent files still require cloning the engineering-agents repository"
else
  pass "no rendered skill or agent file requires cloning the repository"
fi

# The recipe is a framework-owned resource: every skill that launches roles
# materializes it next to its SKILL.md and links it relatively.
for process in scope run-plan run-epic work-item plan implement review map-patterns; do
  f="$REPO_ROOT/dist/skills/pi/${process}/SKILL.md"
  ref="$REPO_ROOT/dist/skills/pi/${process}/references/launching-a-role.md"
  if [[ -f "$f" ]] && grep -Fqi 'launch role' "$f" && [[ -f "$ref" ]] \
     && grep -Fq 'references/launching-a-role.md' "$f" \
     && ! grep -Eq '`subagent`|subagent\(|pi-subagents' "$f"; then
    pass "${process} launches roles through the shared recipe, not the subagent tool"
  else
    fail "${process} must say 'launch role X' linking references/launching-a-role.md (materialized beside it), and name no subagent tool"
  fi
done
# run-epic's own references link the recipe from the same directory.
for r in lanes checkpoint-failures; do
  if [[ -f "$REPO_ROOT/dist/skills/pi/run-epic/references/$r.md" ]] \
     && grep -Fq '(launching-a-role.md)' "$REPO_ROOT/dist/skills/pi/run-epic/references/$r.md"; then
    pass "run-epic/references/$r.md links the shared recipe"
  else
    fail "run-epic/references/$r.md must link launching-a-role.md"
  fi
done
# Agent files no longer list the delegate skill; their bodies carry the
# nested-delegation grant themselves (under T3 the body is pasted into the task).
for agent in plan-author implementer reviewer; do
  if grep -Eq '^skill:.*delegate' "$REPO_ROOT/agents/${agent}.md"; then
    fail "agents/${agent}.md still lists the delegate skill"
  else
    pass "agents/${agent}.md does not list the delegate skill"
  fi
done
if grep -Fq 'skills/delegate' "$REPO_ROOT/agents/preset.jsonc"; then
  fail "agents/preset.jsonc still points a preset at the delegate skill"
else
  pass "no preset points at the delegate skill"
fi

# Visibility split (ADR 0009): process skills stay visible; the hidden
# list in harnesses/pi.json stays exactly the authoring skill.
if node -e 'const h=require(process.argv[1]);process.exit(JSON.stringify(h.hiddenSkills)==="[\"configure-pi\"]"?0:1)' "$REPO_ROOT/harnesses/pi.json"; then
  pass "harnesses/pi.json hiddenSkills is exactly configure-pi"
else
  fail "harnesses/pi.json hiddenSkills must stay exactly configure-pi"
fi
for visible in scope run-plan run-epic prototype map-patterns assess-repo backlog \
               triage-backlog work-item pull-request babysit-pr plan implement review architecture-model test-quality; do
  if [[ -f "$REPO_ROOT/dist/skills/pi/${visible}/SKILL.md" ]] \
     && ! grep -Fq 'disable-model-invocation' "$REPO_ROOT/dist/skills/pi/${visible}/SKILL.md"; then
    pass "${visible} stays visible to the model in Pi"
  else
    fail "${visible} must stay visible to the model in Pi"
  fi
done

# ------------------------------------------------------------
# role.mjs resolver regression. Run as `node tools/role.mjs <role>`
# from a project directory, with PI_CODING_AGENT_DIR pointing at the user
# config. Precedence: project .pi/settings.json subagents.agentOverrides, then
# the user's settings.json, then the agents/<role>.md frontmatter.
ROLE_TMP="$(mktemp -d)"
trap 'rm -rf "$ROLE_TMP"' EXIT
ROLE_PROJECT="$ROLE_TMP/project"
ROLE_AGENT_DIR="$ROLE_TMP/agent"
mkdir -p "$ROLE_PROJECT/.pi" "$ROLE_AGENT_DIR/agents"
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
  (cd "$ROLE_PROJECT" && PI_CODING_AGENT_DIR="$ROLE_AGENT_DIR" node "$REPO_ROOT/tools/role.mjs" "$1" 2>/dev/null) || true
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

if (cd "$ROLE_PROJECT" && PI_CODING_AGENT_DIR="$ROLE_AGENT_DIR" node "$REPO_ROOT/tools/role.mjs" no-such-role >/dev/null 2>&1); then
  fail 'role.mjs must exit non-zero for a role with no agent file or override'
else
  pass 'role.mjs exits non-zero for an unknown role'
fi

printf 'Results: %d passed, %d failed\n' "$PASS" "$FAIL"
if [[ "$FAIL" -gt 0 ]]; then
  exit 1
fi
