---
name: full-send
description: Take a change through proof, commits, and review, then land it by PR and merge, or by a direct push to the default branch if the user picks that. Needs explicit full-send authority.
disable-model-invocation: true
metadata:
  credits:
    - skill: full-send
      author: Theo Browne
      organisation: t3dotgg
      url: "https://github.com/t3dotgg/tstack/blob/main/skills/full-send/SKILL.md"
      alignment:
        date: "2026-12-21"
        commit: "b4260d887cf22bd26617cdf86847138577d46414"
  dependencies:
    - full-stop
    - babysit-pr
    - git-atomic-commit
    - code-review
    - council
    - pr
---

# Full Send

Run this only when the user clearly asks for **full send**. Read [`full-stop`](../full-stop/SKILL.md) in full, then follow it. This file lists what differs, and it wins where the two disagree.

## Route

Before step 1, read the default branch's rules, pick the route, and name it in your first update.

- `gh api repos/<owner>/<repo>/rules/branches/<default>`
- `gh api repos/<owner>/<repo>/branches/<default>/protection`. A 404 here does not rule out rulesets.

Take the first match:

1. **PR route** if you are in a worktree or on another branch.
2. **PR route** if the rules require a PR or status checks, even when GitHub would let the user's push bypass them.
3. **The route the user named** in this conversation.
4. **PR route** if GitHub returns a 403 that says "Upgrade to GitHub Pro or make this repository public". The repo's plan hides its rules, so do not ask about the route or a bypass.
5. **Ask the user** whether to push to the default branch (direct route) or open a PR from a new branch (PR route).

On the direct route, read [`DIRECT-ROUTE.md`](DIRECT-ROUTE.md) before step 1. It changes step 4 and replaces steps 5 to 8.

### Rule bypass

On the PR route, check the rules you could read for a requirement you cannot meet, usually an approval on the user's own PR. Checks and thread resolution do not count, because you can meet those.

For the ruleset that holds the requirement, `current_user_can_bypass` in `gh api repos/<owner>/<repo>/rulesets/<ruleset_id>` says whether the user can bypass it. An admin can bypass classic protection unless `enforce_admins` is on.

If the user can bypass the requirement, ask before step 1 whether to bypass it or wait. If not, name it in your first update as what the merge waits for.

A yes is an **authorized bypass**. It covers that requirement on this task's PR and nothing else. Without one, do not ask again. Keep watching the PR until the requirement is met.

## Permission

A full-send request grants everything in full-stop's Permission section. It also lets you merge this task's PR after the merge gate passes, or push this task's commits to the default branch after the direct route's push gate passes.

Ask before you delete data, change production, or touch another branch or PR. Bypass branch protection or use admin permissions only for an authorized bypass. Enable auto-merge or a merge queue only if the user separately authorized it. If the repo's own merge mechanism would merge before the gate passes or bypass protections, stop and ask. Harness approval prompts still apply.

If the PR is obsolete or another PR changes the goal, explain the blocker and stop without merging or pushing to the default branch.

## Steps

Steps 1 to 6 are full-stop's, with these changes:

- **Step 3, commit.** Plan only this task's files and hunks. Leave other uncommitted changes in the tree as they are.
- **Step 4, review.** The full-send request is the spec.
- **Step 5, file the PR.** If the branch already has a PR, update that one.

Then replace full-stop's steps 7 and 8 with these:

7. **Check the merge gate** on the latest head. Every condition in full-stop's Readiness gate holds, required approvals are present, and the PR is not a draft or marked `WIP:`. If the rules are hidden or require no checks, treat every CI check on the PR as required. An authorized bypass excuses only its own requirement and the blocked status it causes. A review that requests changes still blocks.
8. **Merge** with a method the rules and repository policy allow, then confirm GitHub reports the PR merged. If a bypassed requirement is still unmet, recheck the gate and run `gh pr merge <number> --<method> --admin --match-head-commit <full sha>`. The recheck matters because `--admin` skips every unmet requirement.
9. **Report** the route, the PR URL and merge commit, your proof and anything unverified, the review and check outcome, any requirement bypassed, each decision you made, and the remaining risk.
