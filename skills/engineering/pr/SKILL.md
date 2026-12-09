---
name: pr
description: "Write a problem-first pull request title and body with diagrams, evidence, merge danger, and cross-PR dependency banners, then open the pull request when asked."
metadata:
  credits:
    - skill: pr
      author: Matt Pocock
      organisation: mattpocock
      url: "https://github.com/mattpocock/skills/blob/main/skills/engineering/pr/SKILL.md"
      alignment:
        date: "2026-12-05"
        commit: "72188b29f453b07d5759c56e303e1542cb1cea92"
    - skill: file-pr
      author: Theo Browne
      organisation: t3dotgg
      url: "https://github.com/t3dotgg/tstack/blob/main/skills/file-pr/SKILL.md"
      alignment:
        date: "2026-12-05"
        commit: "680a65b151827c0844366a1aa03ef419d977dacf"
  dependencies:
    - code-review
    - show-me
    - unslop
    - babysit-pr
    - leaving-pr-comments
---

# PR

Write PR copy a human reviewer can scan in twenty seconds. Lead with the problem.
Then cluster the change by concern. The diff is the source of truth; commit
messages are clustering hints.

The problem-first opening and model attribution are adapted from
[t3dotgg/tstack](https://github.com/t3dotgg/tstack)'s `file-pr` (MIT).

Before writing, check whether a PR for this branch already exists. Review the
diff locally against the base branch to make sure its contents match the goal.

## Range

Default base is the repo's default branch (`origin/HEAD`, else `main`). The user
can name another. The range is `base...HEAD`. Uncommitted files are not in the
PR: mention them, leave them out of the copy.

Done when the base and range are known.

## Review before push

When this run will push, every commit pushed to the PR passes `code-review`
first. This holds for the first push, for updates to an existing PR, and for
every later push from `babysit-pr`. A copy-only request skips this section.

A commit is **reviewed** when `code-review` covered it in this session, or when
it is a clean rebase of a reviewed commit. A commit with hand-resolved rebase
conflicts is new code: it is unreviewed.

When the range holds unreviewed commits, call the Skill tool with "code-review".
Set the fixed point to the parent of the earliest unreviewed commit in the
current range, so the diff covers every unreviewed commit and nothing from the
base branch. Each review keeps `code-review`'s two-round cap. Commit each fix
for a hard finding, and list soft findings for the user as follow-ups.

Done when every commit in the range is reviewed and no hard finding is open.
Push only then. A hard finding still open after round 2 goes to the user
instead of the remote.

## Map

Read the log and the diff for the range. Lockfiles and generated files are not
narrative; if they are the only change they go under Chore.

Cluster by concern. Name each cluster from the work. Use the natural number of
clusters. Deps, upgrades, and generated files go under Chore.

Done when every change in the range sits in exactly one named cluster.

## Dependencies

When this PR only works after another PR merges or deploys, put a banner at the
very top of the body, before `## Summary`. GitHub renders `[!CAUTION]` red and
`[!WARNING]` amber, so the banner is the first thing a reviewer sees.

Dependent PR, the one that must wait:

```markdown
> [!CAUTION]
> **Depends on [owner/repo#123](https://github.com/owner/repo/pull/123).** Merge and deploy it first. <What breaks until it lands.>
```

Prerequisite PR, the one that must land first:

```markdown
> [!WARNING]
> **Required for [owner/repo#456](https://github.com/owner/repo/pull/456).** Merge and deploy this PR first so <what the other PR needs>.
```

Link the `#number` and state the consequence of landing in the wrong order. Add
the reciprocal banner to the other PR when you can edit it. Use this only for a
real merge or deploy dependency: landing the other PR first must change whether
this one works.

Done when every cross-PR dependency has a banner on both PRs, or the side you
cannot edit is reported to the user.

## Write

Open with the problem, not an inventory of implementation. Titles usually become
commit messages, so follow the repository's title conventions and look at
recently merged PRs and Git history for examples.

BAD

> ❌ perf(server): negotiate permessage-deflate on the websocket

GOOD

> ✅ perf(server): cut websocket frame size by 70%+ with gzipping

BAD

> ❌ Removed implicit workspace carry-over from every "new thread" entry point (cmd+n / cmd+shift+o, sidebar v1/v2 buttons, command palette). Deleted buildContextualThreadOptions, startNewThreadInProjectFromContext, and the v1 sidebar's seed-context machinery.

GOOD

> ✅ My "new worktree" default was ignored when starting new threads on existing worktrees. Super unintuitive. Now your preferences always apply.

Output the title and body in this shape:

```markdown
<dependency banner, when this PR needs another PR to merge or deploy first>

## Summary

<1–3 sentences: the problem in the user's terms, then the outcome.>

<diagram, diff-sketch, or tree>

## Evidence

- **Before:** <screenshot/recording/output/failing test run>
  **After:** <screenshot/recording/output/passing test run>

## Merge Danger

**Door:** <one-way or two-way>

<optional: description>

**Blast Radius:** <one-word description>

<optional: potential ramifications of merge>

Created with <model> in <harness>.
```

**PR Title:** one line, concrete. Name the clusters if several, or the one change
if one. Title the PR after the clusters, not the template sections.

Skip all preambles and keep prose brief. Use the user's domain language from
`GLOSSARY.md`.

### Summary

The first paragraph is the problem the user had, in their words, and what is now
true. It must stand alone: a reader who stops there knows why the PR exists. Then
call the Skill tool with "show-me" to choose the smallest diagram, diff, tree, or
code sketch — not an HTML artifact — that makes the key point clear. Use the
cluster map from above as the outline; each visual should name a real change in
the diff.

### Evidence

Concrete evidence that the change works. Show a before and after.

Never open a PR whose Evidence section says screenshots were impossible
without first attempting the local-capture route in
[`VISUAL-EVIDENCE.md`](VISUAL-EVIDENCE.md) (dev server + base-branch checkout +
headless Chrome or Playwright), or stating why each attempt failed. "The route
requires auth" or "no browser attached" is not a stop — it is the cue to run
the local recipe: bypass the auth middleware locally for the capture only,
label that in the PR, and never weaken auth beyond local capture.

Rules:

- Temporary capture-only edits (auth bypass, `assetPrefix`, `devIndicators`,
  fixtures) stay out of the diff. Revert them and verify `git status` is clean
  of them before pushing.
- The before shot must reproduce the reported symptom. If the base code looks
  correct at the chosen viewport, the viewport or fixture is wrong, not the
  evidence — pick a size/content where the bug shows.
- If capture truly fails, the body names the attempts and the exact blocker,
  and you ask the user rather than silently shipping.

Checklist for the Evidence step:

- [ ] Every visible change has a before and an after capture (or output for
      non-visual changes).
- [ ] Before image was captured from the base (worktree or base-branch
      checkout) at the same size and URL as the after image.
- [ ] Before image visibly reproduces the reported symptom; if not, viewport
      or fixture was changed until it does.
- [ ] Auth/asset/dev-overlay bypasses used for capture were reverted;
      `git status` shows only the intended change.
- [ ] Capture-only bypasses are labeled in the PR body.
- [ ] No secrets or personal data in any frame.
- [ ] If any item above failed, the body lists each attempt and the exact
      blocker, and the user was asked before shipping.

Pick the medium by what a reviewer would otherwise have to run the branch to
see:

- **Screenshots** for anything visible: UI, layout, styling, rendered docs or
  charts, a TUI screen. Capture before and after even when tests also cover the
  change; green tests do not show what the user sees.
- **A screen recording** when the change is motion or a sequence:
  animations, transitions, drag and drop, focus and keyboard flows, loading
  states, a multi-step flow.
- **Text** for everything else: test runs, CLI output, logs, API responses. Paste
  the output in a code block; text a reviewer can copy and search beats a
  picture of a terminal. Sketch the test that now fails and passes as
  pseudocode above its output.

How to capture the files and reference them in the body is in
[`VISUAL-EVIDENCE.md`](VISUAL-EVIDENCE.md). Read it whenever the diff changes
anything visible.

Done when the checklist above is fully checked, or the body names each capture
attempt and its exact blocker and the user has been asked.

### Merge Danger

Describe whether it is a one-way or two-way door. You can walk back through
two-way doors, but not one-way doors. A PR that is cheap to roll back is lower
risk. Changes that involve destructive actions or hard-to-reverse decisions are
one-way doors.

The blast radius is the potential impact or scope of the changes introduced by
this PR. Consider all possibilities, such as layout shift, breakage for
consumers, or mobile responsiveness.

### Attribution

End the description with the model name and harness that made the changes, for
example `Created with <model> in <harness>.` Include subagent models that wrote
part of the change. Use the human-readable model name reported by the harness,
runtime info, or model catalog rather than a raw slug. Treat models reported by
the harness as public by default; do not omit or replace a known model name
because it is newer than your training cutoff or unfamiliar. Use the harness
name alone only when the harness does not expose a model identity, and never
substitute another model's name.

## Secrets

Before submission, check the title, description, quotes, and attachments for
secrets and private details.

## Unslop

Call the Skill tool with "unslop" on the title and body. Done when the self-audit
finds no remaining AI tells.

## Open

When the user asked to create or open the PR, run `gh pr create` with that title
and body against the base, plus one `--attach <file>` per capture the body
references (when uploads are unavailable, follow the fallback in
`VISUAL-EVIDENCE.md` and leave `--attach` out). Open a real PR rather than a
draft so review bots run. If `gh pr create` fails because the GraphQL rate limit
is used up, open it through REST with `gh api repos/<owner>/<repo>/pulls -f
title=... -f head=... -f base=... -F body=@<file>`. REST cannot attach files, so
once the limit resets, add the captures the way `VISUAL-EVIDENCE.md` recovers a
PR with missing uploads.

Done when the command prints the PR URL. When they only asked for copy, stop after
Unslop. If the user also asked to babysit it, continue with the `babysit-pr`
skill. Do not post a follow-up PR comment unless it serves the user's request;
when a comment is needed, use `leaving-pr-comments`.
