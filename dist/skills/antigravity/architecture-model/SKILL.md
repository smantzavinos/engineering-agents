---
name: architecture-model
description: Load whenever you write, build, review, or run a plan whose design is a diagram model built from the project's pattern catalog: the rules for what goes in the model and what in plan.md, pattern states and code tags, the checks that tie the model to the code, deviation classes, approval lines, and the commands.
compatibility: antigravity
---

# Architecture model

A plan's design is a model: a JSON file the diagram tool (`docent`) validates and draws as diagrams and a guided tour. The human approves the plan from the tour. The code carries pattern tags, and the model is checked against the code before review and at close.

This skill holds the rules every role shares. `plan`, `implement`, `review`, `scope` and `run-plan` say what each role does with them.

## The files

| File | Holds |
|---|---|
| The **path file**, named in the project's agent guide | Where the catalog docs, optional modeling `guidelines`, the profile and the rules live, and what the checks leave out. Format, and what a catalog entry holds: [references/pattern-catalog.md](references/pattern-catalog.md) |
| `plan.md` | Why, what proves it, and the approval lines |
| `model.docent.json`, beside `plan.md` | What is built and how the pieces connect. Committed |
| `review.md`, beside `plan.md` | The ledger: findings, gate evidence, deviations |

Where the plan lives in one repository and the code in git submodules of it, [references/repositories.md](references/repositories.md) holds the further rules: paths, branches, what a handed-over state is, and how the checks read a submodule.

Diagrams and tour pages are generated when needed and never committed. After the PR the model is a review record; nobody maintains it.

`docent guide` is the reference for writing a model: fields, code reference forms, the tour and what counts as covered. Read it before writing or editing one. Don't restate it.

## One home per kind of content

| Content | Home |
|---|---|
| What is built in code: elements, change state, pattern state, code references, relationships, who enforces each data relationship | Model |
| Requirements, constraints, out-of-scope items, durable vs. plan-local traceability (`parent`/`parents`, `target`, `satisfies`) | Model `requirements[]` (viewed in the Trace tab and exported via `docent requirements`) |
| Ordered runtime / data flows across elements, payloads, and branch/error paths | Model `sequences[]` (messages linked to `relationships[]`; rendered as sequence diagrams and animated over C4 views) |
| Interfaces: arguments, results, access rule, limits, failure behaviour | Model contracts, as named clauses. The access rule is always the clause named `access` |
| A risk or open question about one element or connector | A model note attached to it |
| Each scenario's id and title | Model, so a tour step can name it |
| Execution plan: wave DAG (`steps[]`), non-diagram `artifacts[]`, verification `tests[]` (unit names, E2E preconditions/numbered `steps[]`/evidence), and `gates[]` | Model `plan` (viewed in Plan tab & `#tour=plan`; `plan.artifacts[]` unions with `plan.md` → Changes outside the model) |
| Inline human/agent review threads during planning | Model `comments[]` (edited in `docent view` or via `docent comments`; never mixed into authored `notes[]`) |
| Changes with no place in the picture (when not listed in `model.plan.artifacts[]`): migrations, configuration, dependency bumps, build and CI, docs, test infrastructure, catalog, guidelines, rule and profile files | `model.plan.artifacts[]` and/or `plan.md` → Changes outside the model |
| Why: decisions, rejected alternatives, departures from the prototype | `plan.md` → Design |
| Risks with no place in the picture: rollout, schedule, environment | `plan.md` → Risks |
| Approval lines, claims, budget, autonomy, handoff, and any scenario/gate narrative not already in `model.plan` | `plan.md` |
| The order to look in, and what to notice | Tour narration, one to three sentences a step. It states nothing new |

Nothing is stated twice. No notes file beside the model.

## Naming, descriptions, and tours

Follow the repo's `guidelines` doc (when named in the path file) plus these shared defaults:
- **Component naming:** Every element title must clearly indicate the pattern used and favor unambiguous specificity over brevity, even if longer. Follow the pattern entry's `In a plan model` naming convention and never reuse a suffix that denotes a different pattern (e.g., never call an RPC servicer `...Service` when `Service` denotes a different pattern).
- **Component descriptions:** Every component's `subtitle` states in **one concise sentence or phrase** what it is responsible for. When an element is `modified`, add **one additional concise sentence** stating how its responsibilities are changing (in `changeSummary` when supported by the installed `docent`, or as the opening line of `details`).
- **Views & disclosure:** Prefer one canonical `engineering` view (plus `product` when user-facing), using container collapse (`"collapsed": "all"`) and per-step `"expanded"` instead of duplicate container-level views or duplicate container-level relationships.
- **Tours:** Small single-area plans use one `review` tour. Multi-container plans may define **multiple focused tours** selectable by reviewer (for example, a container-level `overview` tour showing ownership boundaries plus focused area tours such as `frontend`, `engine`, `api`), whose union covers every review item, scenario, and requirement.
- **Narrate the system, never the diagram UI:** View subtitles, `focus` bullets, and tour step `body` text explain the architecture and domain — never diagram mechanics or viewer controls (never write *"containers start collapsed"*, *"expanding X shows…"*, *"click ▸"*, or *"pick a tour in Tours ▾"*).

## Pattern states

Every new or modified element that lives in code (a code or data kind in the profile) is in exactly one state. Reused context names its pattern when the catalog has one, and otherwise says `pattern: null`. Containers, product concepts and removed elements have none.

| State | Meaning | In the model | Tag on the code | Code review |
|---|---|---|---|---|
| Catalogued | Follows a catalog pattern | `pattern: <id>` | `@pattern <id>` | With a passing rule: skip only what the entry says the rule proves, and read the rest. No rule: a normal read against the golden example |
| Partial fit | Follows it except where stated | The id, `patternFit: partial`, and what differs | `@pattern <id> partial: R4` | Full read of what differs. The rule skips it |
| Proposed | No pattern fits and the shape will be reused; this plan adds it to the catalog | `proposedPatterns` and the id, until the build adds it to the profile | `@pattern <id>` | Full read. The entry, rule and golden example are in the diff |
| Bespoke | No pattern fits; a one-off | `bespoke: <reason>` | `@pattern bespoke: <what it is>` | Full read |

- A part of an element may state its own pattern, fit or bespoke reason; it is then judged by its own.
- `pattern: null` means "no pattern applies". It is for reused context only: on an element the build creates or changes it fails the check.
- **A proposed pattern** is approved with the plan from its `proposedPatterns` entry and its requirements in `plan.md` → Design. The build writes its catalog entry, profile entry, golden example and any rule. The commit that adds the profile entry removes the pattern from `proposedPatterns`.
- Untagged changed code is unknown, and gets a full read.
- Tag forms and where a tag goes: the catalog contract → Tags. A tag is added only to a definition the plan creates or changes, or one the plan says to retag (the second use of a bespoke shape).
- **A tag agrees with the model** when it names the element's pattern and its further patterns, says `partial` exactly when the model does, and says `bespoke` exactly when the model does.

## Code references

Each new, modified or removed element that lives in code names its definition in `code`: `path#Name`, `path#Outer.Inner`, a label where the code declares no name, or the path alone for a whole file (`docent guide` → Code references). A reference is a name, not a line number. One that spans several definitions lists several, or puts them on parts. At plan time the path is enough; the implementer makes each exact before handoff.

## The checks

| Check | Proves | Run with | When |
|---|---|---|---|
| 1. Valid, covered, walked | The model is well formed, requirement hierarchy & legal test traces hold, the tour points at every review item, and every scenario is walked by a step | `docent validate --strict` & `docent comments --fail-on-open` | Plan author before handoff; plan reviewer; `scope` before approval |
| 2. Model to code | Each element's code changed as its change state says, its tags agree, and no tag sits on code the model doesn't own. It lists every changed line no element owns | `model-check code` | Implementer before handoff; code reviewer; a helper at close |
| 3. Approved versus shipped | Every structural difference from the approved model is recorded as a deviation, and none (including dropped/weakened approved tests) needs re-approval | `model-check approved` | The same three |
| 4. Approved tests & traces | Every approved `plan.tests[]` spec exists (and changed when `new`/`modified`), declared `testNames[]` and requirement traces exist in the spec, and `requirementsValidateCommand` (if configured) passes | `model-check tests` (included in `model-check all` when `plan.tests[]` or validator hook is present) | The same three |

- A valid model can still be wrong or incomplete. Checks 2 and 3 and the reviewer close that gap.
- Check 2 lists **unaccounted lines**: changed production lines that no code reference owns, marking those in files the approved plan lists under Changes outside the model. The reviewer reads all of them.
- Check 3 reads the Deviations in the ledger, so they are written and committed before a run that is recorded.
- The implementer's recorded results are claims. The code reviewer owns the verdict on checks 2 and 3.

## Deviations

A deviation is a difference from the approved model in what check 3 compares. It does not compare titles, descriptive text, code references, views, layout, tours or narration.

| Class | What changed | What happens |
|---|---|---|
| **Detail** | Nothing compared: internals, private names, file layout, code references, tests, a changed file outside the model that the plan didn't list and that is not a catalog, guidelines, rule, profile or path file | Build it, note it in the ledger under `Details`, update the references |
| **Model change** | Anything compared that is not on the re-approval list | Update the model in the same commit as the code, and record it under Deviations. The code reviewer judges each, and may raise one to re-approval |
| **Re-approval** | Anything on the list below | Stop for the human |

**Re-approval** is needed for:
- a data element, a container or a product element added or removed, or one whose kind changes into or out of those. One whose change state becomes `removed` is removed;
- enforcement on a data relationship or tie moved down the order `platform`, `platform-correlated`, `derived`, `our-code`, `nothing`; or a new one enforced by `our-code` or `nothing`;
- a contract or a clause removed, or the `access` clause added or changed;
- a catalog, guidelines, rule, profile or path file changed that the approved `plan.md` → Changes outside the model (or `model.plan.artifacts[]`) doesn't list;
- a scenario removed, or one that can't be delivered as approved;
- an approved `plan.tests[]` entry dropped, its `verifies[]` narrowed, its `layer` downgraded (e.g. `e2e` → `unit`), its required `evidence[]` dropped, or its approved E2E/integration `steps[]` removed.

When a difference fits both lists, re-approval wins.

**Model changes** include: a component added, split, merged or dropped; a change state that flips (planned reused, built modified); a new bespoke or partial-fit element; one catalogued pattern swapped for another; a relationship added, removed or rerouted without lowering enforcement; fields, indexes or ties changed without lowering enforcement; a sequence added, removed or structurally changed (`sequence:<id>`); a clause added, or one other than `access` changed; a library added; a scenario added.

Changing the code of a golden example is ordinary code, and the comparison doesn't see it: note it under `Details`, and the code reviewer checks that the example still meets every requirement of its entry.

**Recording.** The ledger has a section headed exactly `Deviations`, at any heading level. One list item per differing item, starting with its key in backticks, as the tool names it:

```
### Deviations
- `element:collector` dropped; nothing calls it after the page reads landed
- `relationship:mergeIndexes` rerouted through the summary query
```

Details go in words under their own heading, `Details`, beside it. Each fix pass and plan refresh that changes the model adds its own `Deviations` list; the check reads them all.

`plan.md` → Changes outside the model has the same form: one list item per path or glob, starting with it in backticks. The check reads that list as it stood at the latest approval, so editing it afterwards changes nothing until the human re-approves.

## Approval lines

- `Approved: <date> <commit>` in `plan.md` names the commit that holds the approved model: the date as `YYYY-MM-DD`, the commit id in full. `Re-approved: <date> <commit>` follows a re-approval, with what changed.
- Checks 2 and 3 are judged by the latest of them: the path file, the profile and Changes outside the model are read at that commit, never from the working copy.
- **Only the session that receives the approval writes one:** `scope` at the gate or when reopened, `run-plan` at a re-approval stop, and `run-epic` for a child's plan (`run-epic` → Approving a child's plan). A plan-author, implementer, reviewer or helper never writes or edits one.
- The check can't tell who wrote a line, so it prints the lines it relied on. The code reviewer confirms each against what the human approved.

## Commands

`<plan>` is the plan directory; `<skill>` is this skill's directory.

```sh
docent validate <plan>/model.docent.json --strict      # until: 0 error(s), 0 warning(s)
docent comments <plan>/model.docent.json --fail-on-open # open inline review comments (add|reply|resolve|reopen)
docent requirements <plan>/model.docent.json --changes # durable requirement delta & approved file targets
docent tests <plan>/model.docent.json                  # planned unit/E2E test scripts, requirement ancestry & evidence
docent view <plan>/model.docent.json --tour            # Design tour, Plan tour (#tour=plan), Trace tab & inline comments
docent tour <plan>/model.docent.json --out <dir>       # Design & Plan tours as static pages (--tour <id> for one tour)
docent render <plan>/model.docent.json --all           # SVGs for all views and sequences (seq-<id>.svg)
docent render <plan>/model.docent.json --sequence <id> # one sequence diagram SVG
docent diff <plan>/model.docent.json --base <commit> --out <file>   # a tour of only what differs
node <skill>/tools/model-check.mjs all --model <plan>/model.docent.json --project <path file>
```

- Generated files (tour pages, diagrams, a differences tour) go outside the repo tree. They are never committed, and an untracked file in the tree counts as a change.
- `model-check` takes `code`, `approved`, `tests` or `all`. It reads `plan.md`, `model.docent.json` (`plan.artifacts[]`, `plan.tests[]`), and `review.md` beside the model. Exit 0 is a pass, 1 a failure or a re-approval difference, 2 an error. `--json` prints the full result.
- The command is fixed: `--model` is the plan's own model and `--project` is the path file the agent guide names. Anything else is not the check.
- It runs only on an approved plan. `--no-approval` is a trial on an unapproved plan, judged by the working copy and marked as one. A trial is never evidence.
- Where code sits in git submodules, run it from the repository that holds the plan, on a state that is one root commit ([references/repositories.md](references/repositories.md)). Exit 2 names a submodule it needed and couldn't read. It prints the submodule commits it compared.
- It needs `docent` on the path. When `docent`, the check script or the path file the agent guide names is missing, stop and report; don't work around it.

## Don't
- State anything in two homes.
- Write a tag the model doesn't agree with, or leave the model behind the code.
- Change a catalog, guidelines, rule, profile or path file the approved plan doesn't list.
- Loosen a rule, a tag or the model to make a check pass.
