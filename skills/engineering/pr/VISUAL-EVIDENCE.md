# Visual evidence

Capture the screenshots and recordings for the Evidence section, and get them
into the PR.

## Capture

Keep every capture in your scratch directory, named `before.png`, `after.png`,
`after.mp4`, and so on.

- **After**: run the branch and capture the changed screen or flow.
- **Before**: run the base in a separate worktree (`git worktree add --detach
  <scratch>/base <base>`) and capture the same screen at the same size, so the
  pair lines up. Remove the worktree when done. A bug fix's before is the bug.
- **Tools**: use the capture tool the session already has: browser or
  computer-use tools, Playwright (`page.screenshot`, `recordVideo`), or a
  desktop skill. When none of those can capture the screen (no attached
  browser, auth-gated route, remote-only environment), capture locally as
  below. Only when that also fails may you write the one-line reason in the
  Evidence section.
- **Frame** the change: crop to the window or region that changed, at a size a
  reviewer can read without zooming. Check every frame for secrets, personal
  data, and unrelated windows before it leaves the machine.

Keep each file under 10 MB, GitHub's attachment limit. GitHub plays `.mp4`,
`.mov` and `.webm` recordings inline, so Playwright's `.webm` needs no
conversion. Trim a recording to the few seconds that show the change.

Done when every visible change has a before and an after file, each checked for
private details, or a one-line reason it could not be captured.

## When the capture stalls

When no browser tool can reach the page (auth wall, no attached browser,
remote-only environment), capture locally instead: run the app locally, reach the
gated page by temporarily relaxing whatever guards it for the capture only,
and fix whatever the local environment needs to render faithfully. Shoot
before (base branch) and after (branch head) with whatever headless or
scripted browser the environment offers. Pick a size and fixture where the
bug actually reproduces. Revert every capture-only edit and verify `git status`
before pushing; label the bypass in the PR body. Keep the guard relaxed
nowhere beyond the local capture.

If capture still fails, the Evidence section names each attempt and its exact
blocker, and the user is asked before the PR ships.

## Reference

`gh pr create` and `gh pr edit` upload files passed with `--attach` (gh 2.103 or
newer, push access to the repo), the same way a drag and drop in the web editor
does. Nothing is committed or pushed. When the body references an attached file
by its local path, `gh` rewrites that reference to the uploaded URL.

Write the body to `<scratch>/body.md`, next to the captures, and reference each
capture by its relative path. Put an image pair in a table. Put a recording on
its own line, with its description in the text above, because a video has no
alt text:

```markdown
| Before | After |
| --- | --- |
| ![before](./before.png) | ![after](./after.png) |

Recording of <what it shows>:

![](./after.mp4)
```

The Open step passes one `--attach` per referenced file. Afterwards, read the
body back with `gh pr view <n> --json body`. When an upload fails, `gh` exits
non-zero:

- **The PR exists** (`gh pr create` printed a URL, or `gh pr edit` failed):
  save its body with
  `gh pr view <n> --json body --jq .body > <scratch>/body-live.md`, then run
  `gh pr edit <n> --body-file <scratch>/body-live.md` with one `--attach` per
  file that is still a local path in that body. Repeat until none are left.
- **`gh pr create` printed no URL**: no PR was created. Run the same
  `gh pr create` again.

When you cannot upload (copy-only request, no push access, or `gh` older than
2.103), keep the relative references in the body and list the local file paths
so the user can drag them into the PR description.

Done when every capture in the PR body points at an uploaded URL, or the user
has the list of local files to add.
