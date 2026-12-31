# Direct route

Push this task's commits straight to the default branch. Stay on that branch and open no PR.

Other threads share this checkout. Move only this task's work, and ask the user when other work is in the way. If a question goes unanswered, leave the commits unpushed.

In step 4, review `git diff origin/<default>...HEAD`, which leaves out uncommitted changes from other threads. Then replace steps 5 to 8 with these:

1. **Update.** Fetch. Ask if `origin/<default>..HEAD` holds commits from other work. If `origin/<default>` moved, rebase this task's unpushed commits and repeat the proof. Ask, rather than stash, if other uncommitted changes block the rebase.
2. **Check the push gate** on the commit that `git rev-parse HEAD` prints. Your proof covers every change, the checks CI would run pass, and every commit since `origin/<default>` passes **Review before push** in the `pr` skill.
3. **Push that commit** with `git push origin <full sha>:refs/heads/<default>`. If the remote moved, return to **Update**. If a rule refuses the push, report it and ask.
4. **Watch CI** if the repo runs it on push. Find the runs with `gh run list --commit <full sha> --event push`. They can take a moment to appear. Wait for each in the background with `gh run watch <run id> --exit-status --interval 30`. A skipped run also exits non-zero, which is fine. If this task caused a failure, prove, commit, and review a fix the same way as the original change, then start again from **Update**.

In step 9, report the pushed commits in place of the PR URL and merge commit.
