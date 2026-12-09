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
  browser, auth-gated route, remote-only environment), fall back to the local
  capture recipe below before declaring the shot impossible. Only when that
  also fails may you write the one-line reason in the Evidence section.
- **Frame** the change: crop to the window or region that changed, at a size a
  reviewer can read without zooming. Check every frame for secrets, personal
  data, and unrelated windows before it leaves the machine.

Keep each file under 10 MB, GitHub's attachment limit. GitHub plays `.mp4`,
`.mov` and `.webm` recordings inline, so Playwright's `.webm` needs no
conversion. Trim a recording to the few seconds that show the change.

Done when every visible change has a before and an after file, each checked for
private details, or a one-line reason it could not be captured.

## Local capture recipe

The expected path when the app's route is auth-gated or no browser tool is
attached. Do not skip to "screenshots impossible" while any of this is
untried. Worked example: a Next.js app whose workspace route redirected to a
staging auth wall; the capture succeeded with this loop.

1. **Run the app locally.** Start the dev server in the app package, e.g.
   `pnpm exec next dev -p 3124` inside `apps/web`. Note the port.
2. **Bypass auth for the capture only.** Temporarily edit the auth middleware
   (e.g. `apps/web/proxy.ts`) so the route renders without a session: empty
   the matcher entry or short-circuit the guard for the routes you need. This
   is a capture aid, never part of the change: revert it before pushing and
   keep it out of the diff. Never weaken auth beyond the local capture; do not
   commit, push, or deploy the bypass. Say in the PR body that auth was
   bypassed locally for the capture.
3. **Fix asset loading for localhost.** If CSS or assets 404 on localhost
   (absolute `assetPrefix` pointing at a CDN/domain), temporarily make
   `assetPrefix` relative in `next.config.ts` (or set the root-domain env var
   the config reads). Also set `devIndicators: false` so the dev overlay does
   not cover the frame. Revert both afterwards.
4. **Pick a viewport where the bug actually reproduces.** If the layout only
   overflows below a certain height or width, capture at that size — e.g.
   headless Chrome at 1280x500 with
   `chrome --headless=new --screenshot=after.png --window-size=1280,500 <url>`.
   Use query params or fixtures that render the problematic content (e.g.
   `?fid=a&fid=b` to render tall placeholder cards). If the base build looks
   correct at the chosen size, the viewport or fixture is wrong, not the
   evidence.
5. **Before shot**: check out the base branch versions of the changed files
   (or use a `git worktree add --detach <scratch>/base <base>`), restart the
   dev server if needed, capture the same URL at the same size. The before
   image must visibly show the reported symptom (e.g. the bar below the
   viewport). If it does not, change the viewport or fixture until it does —
   do not ship a before/after pair where the before looks fine.
6. **After shot**: restore the branch head versions, capture again.
7. **Revert the temporary edits** (auth bypass, `assetPrefix`,
   `devIndicators`) and run `git status` — the tree must contain only the
   intended change before you push. Delete the base worktree.

Checks before the images leave the machine:

- The before image reproduces the reported symptom; the after image shows it
  fixed. If not, the evidence is invalid regardless of how clean the pair
  looks.
- No bypass, config, or fixture edit from the capture leaked into the diff
  (`git status`, `git diff`).
- No secrets or personal data in frame.

If any step fails, record exactly which step and why; that list is what the
Evidence section quotes when capture truly fails.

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
