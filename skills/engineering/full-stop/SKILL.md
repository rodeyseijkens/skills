---
name: full-stop
description: Take a change to a PR that is ready for the user to merge, without merging it.
disable-model-invocation: true
metadata:
  credits:
    - skill: full-stop
      author: Theo Browne
      organisation: t3dotgg
      url: "https://github.com/t3dotgg/tstack/blob/main/skills/full-stop/SKILL.md"
      alignment:
        date: "2026-12-05"
        commit: "680a65b151827c0844366a1aa03ef419d977dacf"
  dependencies:
    - git-atomic-commit
    - code-review
    - council
    - pr
    - babysit-pr
---

# Full Stop

Trigger this if the user says **full stop**, even as a closing "Full stop." that
reads like emphasis. The trigger means the user is not watching this thread:
your updates go unread until long after you stop. You own the work from its
current state to a PR that is ready to merge.

Finish the change, prove it, commit it, review it, file it, and babysit it. Then
stop. You never merge.

## Permission

A "full stop" request is the permission for the work below. It grants:

- Creating a branch when you are on the default branch.
- Rebasing and updating this task's branch, including `--force-with-lease`
  against the head SHA observed before the rebase.
- Using the test methods that Proof needs, without asking first.
- Pre-approving `git-atomic-commit` plans (see its Approval section).

### Testing permission

If a project file or other instruction says to ask before a test method, or to
leave testing to the user, this request replaces that rule for this task. That
includes ask-first rules for computer use, browser automation, simulators and
devices, running the app or a dev server, screenshots, and visual checks.

Rules about *how* to test still apply: follow rules that name the correct
command, fixture, or check. This permission only removes the ask-first or
leave-it-to-the-user step. It does not override a repo's keep bar for permanent
CI tests. If a preferred method cannot prove the change, use a gated method
under this permission.

It covers only the tests needed for this task. It does not add permission for
production changes, data deletion, or anything outside the repository, and it
does not bypass a harness or system approval prompt.

## No merging

You may commit, push, rebase, fix conflicts, and use `--force-with-lease` on
this task's branch. Never merge, enable auto-merge, enter a merge queue, push to
the default branch, bypass branch protection, or delegate those actions.

Disable existing auto-merge and remove the PR from any merge queue before work
begins; check again before each push. Report these changes. If you cannot
prevent automatic merging, report the blocker before proceeding.

## WIP on pushback

If the PR is open and the user pushes back in any way (disagrees with the
approach, asks for changes, flags an issue, or questions the diff), mark the PR
as WIP immediately, before you investigate, edit code, or reply:

1. Convert the PR to a draft (`gh pr ready --undo` or your PR tool's draft
   action) if it is not one already, and add a `WIP:` prefix to the title if it
   does not have one.
2. Confirm auto-merge is off and the PR is not in a merge queue.
3. If the PR is already merged or closed, stop and report that immediately.
4. If you cannot convert the PR to a draft, still add the `WIP:` prefix,
   disable auto-merge, and warn the user that the PR is still mergeable.

Report when you mark the PR as WIP or ready again. Keep it in draft with the
`WIP:` prefix while you discuss or iterate. When the pushback is resolved and
the updated commits are pushed, remove the prefix and mark the PR ready for
review (`gh pr ready` or your PR tool's ready action) so CI and review bots run
on the new head before you stop at the gate. If you hand back with an open
question or unresolved pushback, leave the PR as a draft with the `WIP:` prefix.

## Steps

1. **Finish the change.** Complete the goal from the user's request with the
   smallest change that works. Fix the case that happened, not every case that
   could. If you are on the default branch, create a branch first.
2. **Prove it.** Get proof for every change you made. See Proof.
3. **Commit it** with the `git-atomic-commit` skill. Commit every later fix the
   same way before you re-review or push it.
4. **Review it.** Run `code-review` on the changes since the branch point. It
   caps at two rounds and separates hard findings from judgement calls. Verify
   each finding against the source before changing code. Fix hard findings.
   Dismiss false ones with evidence. List soft findings as follow-ups instead of
   opening another round. If the user's request explicitly names council, run
   its workflow as a second review. You are not calling a user-invoked skill on
   your own. If the change is high-risk and council was not named, recommend
   `/council` in the handoff instead. By starting full-stop, the user labels
   their full-stop request as the spec. Whenever `code-review` runs in this
   workflow, including the reviews `pr` triggers, and finds no issue or spec
   file, give it that request, quoted verbatim, as the spec.
5. **File the PR** with the `pr` skill. Rebase onto the latest default branch
   first and open a real PR, not a draft. Its Evidence section shows how the
   change was proven (`Tests kept: none` is fine when no permanent test cleared
   the repo's bar).
6. **Babysit the PR** with the `babysit-pr` skill. Fix real findings and CI
   failures. Get proof for each fix before you push it.
7. **Stop at the gate.** Report the handoff. Never merge.
8. **Report** in your final message: the PR link, the final head SHA, your
   proof, the review outcome, any dismissed findings, the soft follow-ups, each
   decision you made for the user, the remaining risk, and whether the PR is
   still open, unmerged, and in draft/WIP.

Stay active from step 1 to step 8. If you end your turn while checks or bots are
pending, the work stops, because nobody will prompt you again. Wait with the
watcher from `babysit-pr` (its Waiting section), so something wakes you when the
PR changes.

## Proof

Proof is evidence you observed yourself in this session: command output, a
reproduction, a screenshot. Use the most direct proof the change allows:

- Reproduce the original failure, apply the fix, then watch the same
  reproduction pass.
- Run the checks that the repo's CI runs (typecheck, lint, tests).
- Proof is not automatically a permanent CI test. A temporary test that fails
  before the fix and passes after is valid proof; delete it before committing
  unless it clears the repo's testing bar (or, if the repo has none, guards a
  realistic user-facing regression that types, lint, and existing tests miss).
  Record ephemeral proof in the PR's Evidence section.
- For UI and runtime behavior, run the app and look at the change. Green mocked
  tests do not prove that the user experience works. Attach screenshots or a
  recording to the PR when they help; the `pr` skill's Evidence section covers
  how.

When you cannot find a way to prove a change, you do not have full confidence.
Ask the user.

## Readiness gate

Full confidence means all of these are true on the latest commit:

- Your proof covers every change in the diff.
- Required checks are green.
- Review bots have finished, and each finding is fixed or dismissed with a
  written reason.
- No human review still requests changes.
- The branch is up to date with the default branch, and GitHub reports it as
  mergeable.

Fetch the target branch and check the live PR's head, base, checks, reviews,
and mergeability. Confirm it is open and not set to merge without the user. If
someone else merged it, report that instead.

- **Ready to merge:** the gate passes, and the PR is not a draft or marked
  `WIP:`. Leave the PR open and unmerged.
- **Waiting for required approval:** only human approval remains, and the PR is
  not a draft or marked `WIP:`. Confirm that this is the actual blocker.
- **Blocked:** explain what prevents readiness, what you tried, and what is
  needed. Keep the PR in draft with `WIP:` if pushback is unresolved. Use the
  harness's question tool.

In T3 Code, call `unwatch_pull_request` before the handoff or a question.

## Asking the user

A question in a normal message goes unseen, and the thread looks done. To ask
the user something, use the harness's question tool so the thread shows that it
is waiting. Put all the context in the question: the PR link, what blocks you,
and the options with your recommendation first.

Ask only when you cannot continue alone:

- You cannot prove the change.
- The readiness gate cannot pass, and you cannot fix that yourself.
- The next step is outside the grant above: deleting data, touching production,
  changing things outside the repo, closing a PR, or force-pushing any other
  branch.
- The goal is ambiguous in a way that changes the result.
- Another PR makes this one obsolete.

Decide everything else yourself with sensible defaults, and list those decisions
in the report.

If no question tool is available, or the tool returns no answer, take the safe
path: leave the PR open and unmerged, and start your final message with the
question.
