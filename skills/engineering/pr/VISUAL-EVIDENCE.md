# Visual evidence

Capture, trim, and host the screenshots and recordings for the Evidence section.

## Capture

Keep every capture in your scratch directory, named `before.png`, `after.png`,
`after.gif`, and so on.

- **After**: run the branch and capture the changed screen or flow.
- **Before**: run the base in a separate worktree (`git worktree add --detach
  <scratch>/base <base>`) and capture the same screen at the same size, so the
  pair lines up. Remove the worktree when done. A bug fix's before is the bug.
- **Tools**: use the capture tool the session already has: browser or
  computer-use tools, Playwright (`page.screenshot`, `recordVideo`), or a
  desktop skill. When none can capture the screen, ask the user for the
  captures.
- **Frame** the change: crop to the window or region that changed, at a size a
  reviewer can read without zooming. Check every frame for secrets, personal
  data, and unrelated windows before it leaves the machine.

A short flow reads best as a GIF, because GitHub plays it inline. Keep it a few
seconds and under 10 MB. With `ffmpeg`:

```sh
ffmpeg -i after.mp4 -vf "fps=12,scale=960:-1:flags=lanczos,split[a][b];[a]palettegen[p];[b][p]paletteuse" after.gif
```

A longer recording stays an `.mp4` and is linked, because GitHub renders a
video player only for files uploaded through its web UI.

## Host

Host the files on an orphan `pr-evidence` branch in the PR's repo, one folder
per head branch, and link them by commit SHA. The PR diff stays clean, and the
links work for everyone who can see the repo. Push this branch only when the
user asked you to open or update the PR.

1. Add a worktree for the branch at `<scratch>/pr-evidence`:
   - When `git fetch origin pr-evidence` succeeds:
     `git worktree add --detach <scratch>/pr-evidence FETCH_HEAD`
   - Otherwise: `git worktree add --orphan <scratch>/pr-evidence` (git 2.42+).
2. Copy the captures into `<scratch>/pr-evidence/<head-branch>/`.
3. In that worktree: `git add -A`, `git commit -m "evidence: <head-branch>"`,
   `git push origin HEAD:refs/heads/pr-evidence`, and note `git rev-parse HEAD`
   as `<sha>`. When the push is rejected because another session pushed first,
   start again from step 1.
4. `git worktree remove <scratch>/pr-evidence`, then delete the local
   `pr-evidence` branch if step 1 created one.

Each file's URL is
`https://github.com/<owner>/<repo>/raw/<sha>/<head-branch>/<file>`.

Show a pair side by side:

```markdown
| Before | After |
| --- | --- |
| ![before](<before-url>) | ![after](<after-url>) |
```

Link a video: `[Recording: <what it shows>](<mp4-url>)`.

When you cannot push (copy-only request, no write access, or the repo forbids
extra branches), write the body with the alt text in place of each image, and
list the local file paths so the user can drag them into the PR description.
