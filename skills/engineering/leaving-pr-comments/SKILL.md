---
name: leaving-pr-comments
description: Use whenever leaving a comment on GitHub on the user's behalf.
metadata:
  credits:
    - skill: leaving-pr-comments
      author: Theo Browne
      organisation: t3dotgg
      url: "https://github.com/t3dotgg/tstack/blob/main/skills/leaving-pr-comments/SKILL.md"
      alignment:
        date: "2026-12-05"
        commit: "680a65b151827c0844366a1aa03ef419d977dacf"
---

# Leaving PR Comments

Prefix every agent-authored comment left on the user's behalf with this GitHub
note callout:

```md
> [!NOTE]
> 🤖 **<model> responding on behalf of <user>**

Actual comment starts here.
```

## Attribution values

- `<model>`: the human-readable name of the model that wrote the comment, as
  reported by the harness, runtime info, or model catalog. Treat models reported
  by the harness as public by default; do not omit or replace a known model name
  because it is newer than your training cutoff or unfamiliar. Use the harness
  name alone only when the harness does not expose a model name. Do not guess or
  substitute another model's name.
- `<user>`: resolve with `gh api user --jq .name`. If that returns nothing, fall
  back to `git config user.name`. Ask only when both fail.

## Format rules

Keep the attribution inside the note and the actual reply outside it. The context
line must start with the robot emoji. Do not add a horizontal rule, Setext
underline, heading, signature footer, or a second attribution.

Apply this format to top-level PR comments, inline review comments, replies to
bots or reviewers, and written explanations used before resolving or dismissing
feedback. Do not add it to PR descriptions, commit messages, or text the user
explicitly asked to post verbatim without attribution.

## Secrets

Before posting, check the entire comment, including quoted text and attachments,
for secrets and private details.

## Write the comment

Write in a direct style:

- Lead with the conclusion.
- Cite the relevant code, behavior, check, or reproduction.
- Keep it concise and avoid filler, canned thanks, or status narration.
- Distinguish verified facts from judgment.

Preview the final Markdown before posting so quoting and blank lines render as
shown. After posting, verify that GitHub returned the comment or review URL.
Resolve a review thread only after its response was posted successfully.

## Posting with `gh`

`gh api -f` (raw field) sends its value literally: it does **not** expand an
`@file` argument. `-f body=@comment.md` posts the path itself, not the file
contents. For a file-backed API comment body, read the file with `jq -Rs` and
pipe the JSON to `gh api --input -`:

```bash
# Reply to an inline review comment, body read from a file
jq -Rs '{body: .}' comment.md | gh api \
  repos/<owner>/<repo>/pulls/<n>/comments/<comment-id>/replies \
  -X POST --input -

# Top-level PR comment
gh pr comment <n> --body-file comment.md

# Edit an inline review comment, body read from a file
jq -Rs '{body: .}' comment.md | gh api \
  repos/<owner>/<repo>/pulls/comments/<id> -X PATCH --input -
```

After posting, read the comment back and check what actually landed:

```bash
gh api repos/<owner>/<repo>/pulls/comments/<id> --jq .body | head -3
```

If the stored body is exactly the `@<file>` argument rather than the intended
text, the file was not expanded. Replace it by rerunning the edit example above
with the intended file before resolving.

For commands to fetch review threads, reply, edit or delete comments, resolve
threads, or update stale SHA links after a rebase, see
[GH-RECIPES.md](GH-RECIPES.md).
