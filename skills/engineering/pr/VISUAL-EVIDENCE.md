# Visual evidence

Capture the screenshots and recordings for the Evidence section, and get them
into the PR.

Screenshots go on a **sheet**: before and after in one image, with the difference
marked and backed by values taken from the running app. Motion goes in a
recording.

## Claim

A **claim** is an outcome of this PR that a reviewer can see, such as "Orders can
be placed without a phone number". Pick the three that matter most and give each
its own sheet or recording. Mention any other visible change in a sentence in the
Evidence section.

Before capturing, decide for each claim:

- **Rule**: the test After has to meet, decided by values rather than by eye:
  "the Order button is enabled", "the fields are 24px apart".
- **Kind**: `fix` if Before was a bug and should fail that test, `change` if
  Before worked as intended and is there for comparison.

Done when no visible change is left without a claim or a sentence, and each claim
has its rule and kind.

## Capture

Use whatever can see the screen: the session's browser, computer-use, simulator
or device tools, the project's own test runner, or the operating system's
screenshot and recording commands. The sheet takes image files and coordinates,
so the choice is free. Keep every file in your scratch directory.

- **After**: run the branch and capture the changed screen or flow.
- **Before**: run the base in a separate worktree (`git worktree add --detach
  <scratch>/base <base>`) and capture the same screen with the same tool, window
  size, data, and steps, so the pair lines up. Remove the worktree when done. A
  bug fix's before is the bug.
- **Leave the shot unedited.** The script adds the marks and crops.
- **Read the values and boxes** in the same state as the shot: the values the
  rule needs, and the box of each part to crop or mark. A page gives both through
  any tool that can run JavaScript:

  ```js
  JSON.stringify({
    scale: devicePixelRatio,
    card: box("#checkout-card"),
    enabled: !document.querySelector("#order").disabled,
  });
  function box(selector) {
    const r = document.querySelector(selector).getBoundingClientRect();
    return [r.x, r.y, r.width, r.height];
  }
  ```

  These count from the window, so they match a window screenshot; for a full-page
  shot add `scrollX` and `scrollY`. A native app gives boxes through its
  accessibility tree. Otherwise read them off the image, in image pixels.

When every tool fails to capture the screen, go to
[When the capture stalls](#when-the-capture-stalls).

### Recordings

Record when the claim is motion or a sequence. Before and after run the same
steps at the same window size, trimmed to the few seconds that show the change.
Hold the start and end state for about a second each, so the change can be
followed.

When one moment carries the claim, take that frame from both recordings and put
the pair on a sheet above them.

GitHub plays `.mp4`, `.mov` and `.webm` inline; convert anything else.

### Before anything leaves the machine

Check every frame, recordings included, for secrets, personal data, and unrelated
windows. Keep each file under 10 MB, GitHub's attachment limit, sheets included.

Done when every claim has a before and an after file (a new screen has only the
after), each checked for private
details, or the Evidence section names each capture attempt and its exact blocker
and the user has been asked.

## Sheet

`<this skill>/scripts/evidence-sheet.sh --help` lists the options. It is a bash
script on top of ImageMagick; write its output to the scratch directory. Versions
sit next to each other, or below each other when the row would be too wide to
read.

Use one kind of mark per sheet:

| The change | Option |
| --- | --- |
| Something appeared | `--new` in After |
| Something disappeared | `--removed` in Before |
| Something was swapped for something else | `--removed` in Before, `--new` in After |
| A value, state, or position differs | `--note` in both, saying what it means |
| The space between two parts differs | `--gap` in both |
| Everything differs | no mark, no crop |

- `--crop`: the surrounding card or section, so there is context. Crop the same
  element in each version.
- `--new` and `--removed`: box the complete control, including its label and help
  text.
- `--title`: the claim. "Orders can be placed without a phone number", not "Fix
  `CheckoutForm` validation".
- `--caption`: built on a reading, `{count} cards`, not "looks right".

Look at the finished PNG at 900px wide, about what GitHub shows:

- The title and marks explain the change without the PR text.
- Marks line up with their parts and leave all text legible.
- Nothing important is cropped away or too small to read.

Exit code 1 means the readings contradict the claim. Look for the cause in the
change or the capture setup, and leave the readings as measured.

A plain image table stands in for the sheet when ImageMagick cannot be installed,
or when the screen is new and has no before.

Done when the script exits 0 and the PNG meets all three points, or the plain
table stands in for one of those two reasons.

## When the capture stalls

When no tool can reach the screen (gated route, no attached browser, remote-only
environment), capture locally: run the app, bypass the gate for the capture only
(an auth bypass is the common case), and fix whatever the local environment needs
to render faithfully. Pick a size and fixture where the bug actually reproduces.
Revert every capture-only edit and verify `git status` before pushing; label the
bypass in the PR body.

When that also fails, the Evidence section names each attempt and its exact
blocker, and the user is asked before shipping.

## Reference

`gh pr create` and `gh pr edit` upload files passed with `--attach` (gh 2.103 or
newer, push access to the repo), the same way a drag and drop in the web editor
does. Nothing is committed or pushed. When the body references an attached file
by its local path, `gh` rewrites that reference to the uploaded URL.

Write the body to `<scratch>/body.md`, next to the captures, and reference each
capture by its relative path. Paste each sheet's `<out>.md` as it is. Put a
recording on its own line, with its description in the text above, because a
video has no alt text:

```markdown
![Orders can be placed without a phone number](./phone-optional.png)

Pass when the Order button is enabled.

| Before | After |
| --- | --- |
| ✗ Order enabled: false | ✓ Order enabled: true |

Before, <what it shows>:

![](./before.mp4)

After, <what it shows>:

![](./after.mp4)
```

Add a sentence below the captures if they used sample data, a stubbed API, or a
bypassed gate.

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
