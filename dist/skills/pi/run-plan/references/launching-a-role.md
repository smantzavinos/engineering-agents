# Launching a role

Named roles (`plan-author`, `implementer`, `reviewer`, `helper`, `researcher`,
`oracle`) run through the launcher of the session that drives them:

- If `delegate_task` is available, use **T3**.
- Otherwise, in interactive Pi, use **terminal Pi** (`subagent`).

Both launchers start from the same role definition: the installed
`agents/<role>.md` file (`~/.pi/agent/agents/`, or `$PI_CODING_AGENT_DIR/agents/`).
Don't substitute a different model for a missing role model; stop and report
the model and set.

## Resolve the role first

From the project root, run the resolver that ships beside this file:

```bash
node ~/.pi/agent/skills/<this-skill>/tools/role.mjs <role>
```

(`<this-skill>` is the directory this file sits in, e.g. `scope`; under
`$PI_CODING_AGENT_DIR` use that instead of `~/.pi/agent`. The script is
installed with the skill, so nothing else needs to be on the machine.) It
prints the role's `model`, `thinking`, `skills` and `skillPaths`:
the repo's `.pi/settings.json` override (`subagents.agentOverrides.<role>`, the
shared key both T3 and terminal Pi read), then the user's override, then the
installed `agents/<role>.md` frontmatter, field by field. It does not read
`agentOverridesByProvider`, `subagents.defaultModel`, `subagents.defaultProvider`,
or project `.pi/agents/<role>.md` files.

## T3

T3 has no agent-file mechanism: whatever the child knows about its role comes
from the `task` you write. So the task carries the role, it does not point at it.

1. Discover the local catalog with `orchestrator_capabilities` before the first
   launch. Use the Pi instance offering the resolved model.
2. Read the installed `agents/<role>.md` and put its **body** (everything after
   the frontmatter) at the top of the task, verbatim. Then the resolved skill
   paths, one per line, as `Read <path>` instructions. Then the errand.
   Launch with `delegate_task`, for example:

   ```json
   {
     "title": "Implement approved plan",
     "role": "implementation",
     "mode": "async",
     "target": {
       "providerInstanceId": "pi",
       "model": "openai-codex/gpt-5.6-sol",
       "options": { "thinking": "medium" }
     },
     "task": "<body of agents/implementer.md>\n\nRead ~/.pi/agent/skills/implement/SKILL.md\nRead ~/.pi/agent/skills/architecture-model/SKILL.md\nRead ~/.pi/agent/skills/test-quality/SKILL.md\n\nBuild the approved plan at <path> from <base>."
   }
   ```

   Substitute the resolved model and thinking. T3's `role` is a generic tool
   category (`design` for plan-author, `implementation` for implementer,
   `review` for reviewer, `research` for researcher, `general` for helper or
   oracle). The installed `plan-author`, `implementer` and `reviewer` bodies say
   the child may delegate bounded `helper` errands: keep that sentence, since
   under T3 nothing else grants nested delegation. For any other role, don't.
   A manual-only skill (such as `/skill:configure-pi`) is not in `skillPaths`;
   give its file path or start the task with `/skill:<name>`.
3. Record `taskId`, `childThreadId`, the child run ID if returned, and the
   launcher in `state.json` when the workflow uses it. Each child is a visible
   thread. Honor the launch receipt's completion instruction; don't poll a
   running task or block for its result. On completion, consume the result
   once (`task_status` if the completion notice didn't include it).
4. Continue the same stopped/finished author or implementer with
   `t3_thread_send` to its `childThreadId` (`mode: "auto"`); record any new
   task/run IDs. For a running child, steer with `mode: "steer"`. Stop a
   delegate's work with `task_cancel` on its `taskId`, not a thread interrupt.
   A fresh review (including a re-check) is always a new `delegate_task`.

Shared checkout is the default; allow only one writer at a time. For an
isolated epic lane pass `isolation: "worktree"`: T3 prepares it from your
committed state. There is no `cwd` argument. Never make the child's checkout
in the shell or tell the child to make it. Integrate its reported branch.

## Terminal Pi

Launch `subagent` with `agent: "<role>"`, `task: "<brief>"` and `async: true`.
The launcher loads the agent file and applies the settings overrides itself, so
the task is only the errand. For an existing lane checkout, pass its `cwd`.
Record the returned run ID and launcher; use the completion notice to consume
the result. Continue an exited or paused author or implementer with
`action: "resume"`, `id` and `message`; record the new run ID. Use
`action: "steer"` with `id` and `message` to guide a running child,
`action: "stop"` with `id` to cancel it permanently, and `action: "status"`
with `id` to reconcile a known run after recovery. Start a new run for every
fresh review. See the manual-only `/skill:pi-subagents` for launcher details.
