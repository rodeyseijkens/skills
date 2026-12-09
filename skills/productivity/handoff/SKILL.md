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
---

Write a handoff so a fresh agent can continue the work. If the harness can start a session in another project, launch it there. Otherwise write a temp-dir document.

## Decision rule

1. **Resolve the target project** before writing or launching anything:
   - User named the project, or it is unambiguous from context: use it, do not ask.
   - Otherwise list the harness's projects if it exposes a list, and ask via the harness's question tool, offering the plausible ones. Do not guess from the current session. If the harness cannot list projects, ask the user to name it.
2. **Write the handoff document** (rules below). Only write the file if it stays useful after launch, for example the user wants it kept or the new session cannot read it. Otherwise skip the file and carry the summary in the launch prompt.
3. **Launch the session** in the resolved project using the harness's launch capability, with the handoff as the first prompt (summary, or the doc by absolute path). Title it after the handoff's focus.
   - If the harness cannot launch a session with an initial prompt, write the doc to the temp dir and tell the user why no session was launched.
4. **Report the session's link** to the user, or its ID if the harness returns no link.

## Harness mappings

The skill names capabilities, not tools. Known mappings:

**T3 Code**
- List projects: `t3_project_list` (page through `nextCursor`).
- Launch: `t3_thread_launch` with the resolved `projectId`; the first prompt goes in `message`.
- Report the `link` from the launch result, or the thread ID if none.

**Herdr Codey** (as of 2026-12)
- No launch-with-prompt exists. `herdr-app do 'codey-threads.new-in:<project-id>'` opens the project's draft (empty Chat tab), but the first message must be typed there, so do not claim a thread was started.
- Projects are not listable outside the layout; ask the user for the project.
- Fall back: temp-dir doc, tell the user to open the project and start a thread with the doc as the first message.

**Anything else**
- Look for the harness's equivalent of "start a session in directory X with an initial prompt" (CLI, MCP tool, or app command) and use it. If none exists, fall back as above.

## Handoff document

When a standalone document is useful, summarize the conversation so a fresh agent can continue the work. Save to the OS temp directory (`$TMPDIR`, else `/tmp`; `%TEMP%` on Windows), not the workspace.

Include a "suggested skills" section naming which skills the next agent should call the Skill tool for.

Do not duplicate content already captured in other artifacts (specs, plans, ADRs, issues, commits, diffs). Reference them by path or URL.

Redact secrets and PII: API keys, passwords, personal information.

If the user passed arguments, treat them as the focus of the next session and tailor the doc.
