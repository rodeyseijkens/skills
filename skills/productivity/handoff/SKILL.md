---
name: handoff
description: "Hand off work to a fresh session in the target project, seeded with a summary of this conversation. Use when the user asks for a handoff, or when work has to leave this session: it belongs in another project or directory, another harness, or with a colleague, or it is a side task that would derail the current one."
argument-hint: "What will the next session be used for?"
metadata:
  credits:
    - skill: handoff
      author: Matt Pocock
      organisation: mattpocock
      url: "https://github.com/mattpocock/skills/blob/main/skills/productivity/handoff/SKILL.md"
      alignment:
        date: "2026-12-29"
        commit: "558baad362af1352fb24c7998d758ba15ed8d581"
---

Write a handoff so a fresh agent can continue the work. If this harness can open a new thread or session with a first prompt, the handoff is that prompt and you write no file. Otherwise the handoff is a markdown file.

## Steps

1. **Resolve the target project.** It can be the current project or another one.
   - If the user named it or the context makes it unambiguous, use it without asking.
   - Otherwise list the projects the harness knows about. Ask with the harness's question tool and offer the plausible ones. If the harness cannot list projects, ask the user to name one. Never assume the current project.
   - If the work you are handing off spans several projects, write one handoff per project. Follow steps 2 to 4 for each, and state which part it owns and how it depends on the others.
2. **Pick the route.**
   - **New session.** Use this route when the harness can start a thread or session and give it a first prompt.
   - **File.** Use this route when the harness cannot do that for the target project or cannot reach the recipient, such as a colleague on another machine.
3. **Resolve the checkout.** Two agents never work in one checkout at the same time.
   - **You will keep working in the target project.** Give the next session its own new worktree. If it needs your uncommitted edits, finish your own task first, then hand off.
   - **You are done there.** If the next session needs uncommitted edits or unmerged commits from the checkout you used there, launch it in that checkout. If you cannot, say in the handoff which changes it needs and where they are.
4. **Write and deliver the handoff**, following the rules below.
   - **New session.** Launch it in the target project with the full handoff text as the first prompt. Title it after the handoff's focus. If the launch still fails after a retry, use the file route.
   - **File.** Save it to the OS temp directory (`$TMPDIR`, else `/tmp`; `%TEMP%` on Windows), not the workspace.
5. **Report to the user.** For a new session, give its link, or its ID if the harness has no links. For a file, give its absolute path and say why you did not launch a session. If you started the handoff yourself, also say why. If part of your task remains, carry on with that part only; otherwise stop.

## Handoff content

Summarize the conversation so a fresh agent can continue the work.

Start the handoff with the date and time you wrote it, and tell the next agent that every claim was true then but may have moved on: check any state (branches, PRs, issues) before acting on it.

Include a "suggested skills" section naming which skills the next agent should call the Skill tool for.

Do not duplicate content already captured in other artifacts (specs, plans, ADRs, issues, commits, diffs). Reference them by absolute path or URL.

Redact secrets and PII: API keys, passwords, personal information.

If arguments were passed, treat them as the focus of the next session and tailor the handoff.

## T3 Code

T3 Code supports the new session route.

- **Tools.** List projects with `t3_project_list` and launch with `t3_thread_launch`. They may load late, so search for them before you fall back to a file.
- **Permission.** This skill is the user's standing request for every new top-level thread it calls for, whether they ran it or you reached for it yourself.
- **Projects.** The project list is paged. Follow `nextCursor` to the end before you decide a project is missing.
- **Checkout.** A thread starts in the project's main checkout by default, even when you are in a worktree. For a new worktree, set the `workspaceStrategy` type to `worktree`; it does not include uncommitted edits. To continue in an existing worktree, set the type to `existing_worktree` and pass its `worktreePath`.
- **Report.** Give the user the `link` that the launch returns.
