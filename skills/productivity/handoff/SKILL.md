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

Write a handoff so a fresh agent can continue the work. If this harness can start a session in another project, launch it there. Otherwise write a temp-dir document.

## Decision rule

1. **Resolve the target project** before writing or launching anything:
   - User named the project, or it is unambiguous from context: use it, do not ask.
   - Otherwise list the projects the harness knows about, if it can. Ask via the harness's question tool, offering the plausible ones as candidates. If the harness cannot list projects, ask the user to name one. Never guess from the current project.
2. **Write the handoff document** (rules below). Only write the file if it stays useful after launch, for example the user wants it kept or the new session cannot read it. Otherwise skip the file and carry the summary in the launch prompt.
3. **Launch the session** in the resolved project, using whatever the harness provides for starting a session in another project. The handoff goes in as the first prompt: the summary, or the doc by absolute path. Title the session after the handoff's focus.
   - If the harness cannot start a session in another project, or cannot take an initial prompt, write the doc to the temp dir and tell the user why no session was launched.
4. **Report the new session** to the user: its link if the harness gives one, else its ID, else the doc path.

## Handoff document

When a standalone document is useful, summarize the conversation so a fresh agent can continue the work. Save to the OS temp directory (`$TMPDIR`, else `/tmp`; `%TEMP%` on Windows), not the workspace.

Include a "suggested skills" section naming which skills the next agent should call the Skill tool for.

Do not duplicate content already captured in other artifacts (specs, plans, ADRs, issues, commits, diffs). Reference them by path or URL.

Redact secrets and PII: API keys, passwords, personal information.

If the user passed arguments, treat them as the focus of the next session and tailor the doc.
