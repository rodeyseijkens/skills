---
name: handoff
description: Compact the current conversation into a handoff and continue the work in a T3 thread in the target project.
argument-hint: "What will the next session be used for?"
disable-model-invocation: true
metadata:
  credits:
    - skill: handoff
      author: Matt Pocock
      organisation: mattpocock
      url: "https://github.com/mattpocock/skills/blob/main/skills/productivity/handoff/SKILL.md"
      alignment:
        date: "2026-12-05"
        commit: "72188b29f453b07d5759c56e303e1542cb1cea92"
        note: "Local adaptation 2026-12-09: handoffs now land in a T3 Code thread instead of only a temp-dir document; diverges from upstream."
---

Write a handoff so a fresh agent can continue the work, and land it as a T3 Code thread in the right project. T3 Code is the agent orchestrator this environment runs in; `t3_project_list`, `t3_thread_launch` and friends come from its MCP server.

## Decision rule

1. **Resolve the target project** before writing or launching anything:
   - If the user named the project, or it is unambiguous from context, use it without asking.
   - Otherwise call `t3_project_list` (page through `nextCursor` if needed) and ask via the question tool, offering the plausible projects as candidates. Do not guess a project from the current thread.
2. **Write the handoff document** (rules below). A standalone doc is only needed when it is still useful after the thread is launched (for example when the user wants a file to keep, or the thread cannot read it); otherwise skip the file and carry the summary in the launch prompt.
3. **Launch the handoff thread** with `t3_thread_launch` in the resolved `projectId`. Title it after the handoff's focus. The first prompt (`message`) must summarize the handoff or reference the doc by absolute path. If the `t3_*` tools are unavailable, fall back to writing the doc to the temp dir and tell the user why no thread was launched.
4. **Report the thread link** back to the user (the `link` from the launch result, or the thread ID if no link is returned).

## Handoff document

When a standalone document is useful, write it summarising the current conversation so a fresh agent can continue the work. Save to the temporary directory of the user's OS (`$TMPDIR`, else `/tmp`; `%TEMP%` on Windows) - not the current workspace.

Include a "suggested skills" section in the document, naming which skills the next agent should call the Skill tool for.

Do not duplicate content already captured in other artifacts (specs, plans, ADRs, issues, commits, diffs). Reference them by path or URL instead.

Redact any sensitive information, such as API keys, passwords, or personally identifiable information.

If the user passed arguments, treat them as a description of what the next session will focus on and tailor the doc accordingly.
