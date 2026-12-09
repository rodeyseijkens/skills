---
name: handoff
description: Compact the current conversation into a handoff document and continue the work in a T3 thread in the target project.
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
---

Write a handoff so a fresh agent can continue the work, and land it as a T3 Code thread in the right project.

## Decision rule

1. **Resolve the target project** before writing or launching anything:
   - If the user named the project, or it is unambiguous from context, use it without asking.
   - Otherwise call `t3_project_list` and ask via the question tool, offering the plausible projects as candidates. Do not guess a project from the current thread.
2. **Write the handoff document** (see rules below).
3. **Launch the handoff thread** with `t3_thread_launch` in the resolved project. The new thread's first prompt must summarize the handoff document or reference it by absolute path.
4. **Report the thread link** back to the user (use the `link` from the launch result).

## Handoff document

Write a handoff document summarising the current conversation so a fresh agent can continue the work. Save to the temporary directory of the user's OS (`$TMPDIR`, else `/tmp`; `%TEMP%` on Windows) - not the current workspace. A standalone doc is only needed when it is still useful after the thread is launched (for example when the user wants a file to keep, or the thread cannot read it); otherwise the thread's first prompt carrying the summary or the doc path is enough.

Include a "suggested skills" section in the document, naming which skills the next agent should call the Skill tool for.

Do not duplicate content already captured in other artifacts (specs, plans, ADRs, issues, commits, diffs). Reference them by path or URL instead.

Redact any sensitive information, such as API keys, passwords, or personally identifiable information.

If the user passed arguments, treat them as a description of what the next session will focus on and tailor the doc accordingly.

## T3 thread destination

A handoff ends in a T3 thread, not just a file. When launching:

- Use `t3_project_list` to resolve project names to IDs; match on name/title, not on the current thread's project.
- Use `t3_thread_launch` with the resolved `projectId`. Title it after the handoff's focus. Put the handoff summary (or the absolute doc path plus a short summary) in `message`.
- Link the new thread to the user in your final reply.
- Do not create standalone files or scratch threads as a substitute for a project thread when a project was named or resolved.
