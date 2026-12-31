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

Use this only when the user clearly asks for **full send**. It is the merge-authorized counterpart to the local [`full-stop`](../full-stop/SKILL.md) workflow: follow full-stop's finish, proof, commit, review, PR, and babysitting discipline, then merge only when its readiness gate passes. On the [direct route](#route), the rules here replace full-stop's rules about branches, PRs, and the default branch.

Updates and the final report may go unread until the work is complete. Stay active from the start until the final report; while CI or review is pending on a PR, wait with the watcher from `babysit-pr` (its Waiting section).

## Route

Settle the route before step 1 and name it in your first update:

- **In a worktree, on another branch, or when the default branch requires a PR or status checks**: take the PR route. Look up the branch's rules, because GitHub can let an owner's push bypass them.
- **When GitHub refuses to return those rules because of the repo's plan** (a 403 that says "Upgrade to GitHub Pro or make this repository public"): take the PR route without asking, unless the user already named a route in this conversation. There is no rule bypass to ask about, and every check on the PR counts as required.
- **Otherwise, on the default branch in the main checkout**: ask the user through the harness question tool whether to push to the default branch (**direct route**) or use a new branch and a PR (**PR route**). If they already named one in this conversation, take it without asking.

### Rule bypass

On the PR route, before step 1, check the default branch for a requirement this workflow cannot meet, usually an approval on the user's own PR. Checks and thread resolution do not count, because the workflow can meet them.

- **Rules.** Read `gh api repos/<owner>/<repo>/rules/branches/<default>` and `.../branches/<default>/protection`. A 404 from the second does not rule out rulesets.
- **Permission.** Read `current_user_can_bypass` from `.../rulesets/<ruleset_id>`, using the ruleset that holds the requirement. Classic protection lets admins bypass unless `enforce_admins` is on.

If the user can bypass it, ask through the harness question tool whether to bypass it or wait. Otherwise, say in the first update what the merge will wait for.

A yes is an **authorized bypass** of that requirement only, for this task's PR. Without one, keep watching the PR at the gate until the requirement is met, and do not ask again.

## Permission boundary

An explicit **full send** request grants permission to:

- Create a branch when starting on the default branch (PR route).
- Rebase this task's unpushed commits on the default branch, and push them there after the push gate below passes (direct route).
- Rebase and update this task's own branch, using `--force-with-lease` against the observed head.
- Use necessary test methods without separate confirmation.
- Pre-approve `git-atomic-commit` plans (see its Approval section).
- Merge this task's PR only after the merge gate below passes.

It does not grant permission to delete data, change production, modify unrelated branches, bypass harness approvals, bypass branch protection beyond an [authorized bypass](#rule-bypass), or merge another PR. Never use admin/bypass permissions outside that, or enable auto-merge/merge-queue participation unless the user separately authorized that behavior. If the repo's merge mechanism would auto-merge before the gate or bypass protections, stop and ask.

## Workflow

Both routes share steps 1 to 4 and 9. Steps 5 to 8 are the PR route; the direct route swaps them for [its own](#direct-route).

1. **Finish.** Continue the user's stated goal with the smallest complete change. On the PR route, create a task branch if you are on the default branch.
2. **Prove.** Reproduce the original failure or run the most direct validation available. Follow `full-stop`'s Proof rules: a temporary test is valid proof, and it stays only if it clears the repo's testing bar. Run required CI-equivalent checks; for UI/runtime changes, inspect the actual experience when possible. Report anything not verified.
3. **Commit.** Use the local `git-atomic-commit` skill. Plan only this task's files and hunks; other uncommitted changes stay in the tree as they are. Commit every later fix the same way before re-reviewing or pushing it.
4. **Review.** Follow `full-stop`'s step 4 (**Review it**) in full. Its spec rule covers every `code-review` in this workflow, with the full-send request as the spec. On the direct route, the diff to review is `git diff origin/<default>...HEAD`, which leaves out uncommitted changes from other threads.
5. **File or update the PR.** Use the local `pr` skill. Rebase onto the latest default branch first and open a real PR, not a draft. Its Evidence section shows how you proved the change (`Tests kept: none` is fine when no permanent test cleared the repo's bar). Do not create a second PR if one already exists for the branch.
6. **Babysit.** Use `babysit-pr` to handle CI and review findings. Prove each fix before pushing it.
7. **Check the merge gate.** On the latest head, confirm everything below. An authorized bypass excuses only its own requirement and the blocked status it causes; a review that requests changes still blocks:
   - Proof covers every change.
   - Required checks are green.
   - Review bots have finished and every finding is fixed or dismissed with a written reason.
   - No human review requests changes and required approvals are present.
   - The branch is current with its base and GitHub reports it mergeable.
   - The PR is open, non-draft, and not configured to merge without the user.
   - The merge method follows branch protection and repository policy.
8. **Merge.** Only after all gate conditions pass, use the repository-approved merge method. Do not force-merge, bypass protections beyond an authorized bypass, or merge with unresolved blockers. If the bypassed requirement is still unmet, use `gh pr merge <number> --<method> --admin --match-head-commit <full sha>`. `--admin` skips every unmet requirement, so recheck the gate first. Confirm GitHub reports the PR merged.
9. **Report.** Include the route, the PR URL and merge commit (direct route: the pushed commits), proof, review/check outcome, any requirement bypassed, decisions made, and remaining risk.

## Direct route

Other threads share this checkout. Move only this task's work, and ask the user when theirs is in the way.

1. **Update.** Fetch. If `origin/<default>..HEAD` holds commits from other work, ask. If `origin/<default>` moved, rebase and repeat the proof; if uncommitted changes from other work block that, ask instead of stashing them.
2. **Check the push gate** on the commit `git rev-parse HEAD` prints: proof covers every change, the CI-equivalent checks pass, and every commit since `origin/<default>` passes **Review before push** in the `pr` skill.
3. **Push that commit** with `git push origin <full sha>:refs/heads/<default>`. If the remote moved, return to Update. If a rule refuses the push, report it and ask.
4. **Watch CI.** If the repo runs CI on push, find the runs with `gh run list --commit <full sha> --event push` (they can take a moment to appear) and wait for each with `gh run watch <run id> --exit-status --interval 30` in the background; it also exits non-zero for a skipped run, which is fine. Fix a failure this task caused with a new commit, taken through Workflow steps 2 to 4 and this section again.

## If blocked

Ask the user through the harness question tool if proof is unavailable, the gate cannot pass, the next action falls outside the permission above, or the goal is ambiguous. Otherwise resolve ordinary findings yourself. If the PR is obsolete or another PR changes the goal, do not merge or push to the default branch; explain the exact blocker and stop safely.
