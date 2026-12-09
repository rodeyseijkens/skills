---
name: handoff
description: Compact the current conversation into a handoff and continue the work in a fresh session in the target project.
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
        note: "Local adaptation 2026-12-09: handoffs land in a new session/thread in the target project when the harness supports it; diverges from upstream."
---

Write a handoff so a fresh agent can continue the work. When the harness can start a new session in another project (threads, sessions, workspaces), the handoff lands there. Otherwise it falls back to a temp-dir document. The skill is harness-agnostic; the T3 Code mapping is called out inline.

## Decision rule

1. **Resolve the target project** before writing or launching anything:
   - If the user named the project, or it is unambiguous from context, use it without asking.
   - Otherwise list the harness's known projects and ask via the harness's question tool, offering the plausible projects as candidates. Do not guess a project from the current session.
   - T3 Code: call `t3_project_list` (page through `nextCursor` if needed) and ask via the question tool.
2. **Write the handoff document** (rules below). A standalone doc is only needed when it is still useful after the new session is launched (for example when the user wants a file to keep, or the new session cannot read it); otherwise skip the file and carry the summary in the launch prompt.
3. **Launch the new session** in the resolved project. Title it after the handoff's focus. The first prompt must summarize the handoff or reference the doc by absolute path.
   - T3 Code: `t3_thread_launch` with the resolved `projectId`; the first prompt goes in `message`.
   - If the harness has no session-launch capability, or the launch fails, write the doc to the temp dir and tell the user why no session was launched.
4. **Report the new session's link** back to the user (or its ID if the harness returns no link).
   - T3 Code: use the `link` from the launch result, or the thread ID if no link is returned.

## Handoff document

When a standalone document is useful, write it summarising the current conversation so a fresh agent can continue the work. Save to the temporary directory of the user's OS (`$TMPDIR`, else `/tmp`; `%TEMP%` on Windows) - not the current workspace.

Include a "suggested skills" section in the document, naming which skills the next agent should call the Skill tool for.

Do not duplicate content already captured in other artifacts (specs, plans, ADRs, issues, commits, diffs). Reference them by path or URL instead.

Redact any sensitive information, such as API keys, passwords, or personally identifiable information.

If the user passed arguments, treat them as a description of what the next session will focus on and tailor the doc accordingly.
