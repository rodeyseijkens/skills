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
  desktop skill. When no tool can capture the screen, write the one-line reason
  in the Evidence section instead.
- **Frame** the change: crop to the window or region that changed, at a size a
  reviewer can read without zooming. Check every frame for secrets, personal
  data, and unrelated windows before it leaves the machine.

A short flow reads best as a GIF, because GitHub plays it inline. Keep it a few
seconds and a few MB so the PR page stays fast. With `ffmpeg`:

```sh
ffmpeg -i after.mp4 -vf "fps=12,scale='min(960,iw)':-2:flags=lanczos,split[a][b];[a]palettegen[p];[b][p]paletteuse" after.gif
```

A longer recording stays an `.mp4` and is linked, because GitHub renders a
video player only for files uploaded through its web UI.

Done when every visible change has a before and an after file, each checked for
private details, or a one-line reason it could not be captured.

## Host

Host the files on an orphan `pr-evidence` branch in the repo the PR's head
branch lives in, one folder per head branch, and link them by commit SHA. The
PR diff stays clean, and the links work for everyone who can see the repo. Push
this branch only when the user asked you to open or update the PR. `<remote>` is
the git remote for that repo: usually `origin`, or the fork's remote when
`origin` is upstream.

1. Add a worktree for the branch at `<scratch>/pr-evidence`:
   - When `git fetch <remote> pr-evidence` succeeds:
     `git worktree add --detach <scratch>/pr-evidence FETCH_HEAD`
   - When the fetch reports the branch missing:
     `git worktree add --orphan -b pr-evidence-tmp-<random> <scratch>/pr-evidence`
     (git 2.42+). The unique name leaves any local `pr-evidence` branch alone.
   - On any other fetch error, use the fallback below.
2. Copy the captures into `<scratch>/pr-evidence/<head-branch>/`.
3. In that worktree: `git add -f <head-branch>` (so ignore rules cannot skip a
   capture), `git commit -m "evidence: <head-branch>"`,
   `git push <remote> HEAD:refs/heads/pr-evidence`, and note `git rev-parse HEAD`
   as `<sha>`. When nothing is staged, the captures are already hosted: skip the
   commit and push, and use `git rev-parse HEAD` as `<sha>`. When the push is
   rejected because another session pushed first, run step 4, then start again
   from step 1, up to three times.
4. Always end here, also on failure. From the main checkout, not the evidence
   worktree: `git worktree remove --force <scratch>/pr-evidence`, then delete
   the `pr-evidence-tmp-<random>` branch if step 1 created one. The captures
   are copies, so the originals stay in scratch.

Each file's URL is
`https://github.com/<owner>/<repo>/blob/<sha>/<head-branch>/<file>?raw=true`,
where `<owner>/<repo>` is the repo you pushed to (the fork, for a PR from a
fork). Percent-encode each path segment, so a `#` in a branch name becomes
`%23`.

Show a pair side by side:

```markdown
| Before | After |
| --- | --- |
| ![before](<before-url>) | ![after](<after-url>) |
```

Link a video: `[Recording: <what it shows>](<mp4-url>)`.

When you cannot push (copy-only request, no write access, the repo forbids
extra branches, or the steps above failed), write the body with the alt text in
place of each image, and list the local file paths so the user can drag them
into the PR description.

Done when every capture is linked in the body by its SHA URL, or the user has
the list of local files to add.
