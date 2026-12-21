# Issue tracker: ClickUp

Issues and specs for this repo live as ClickUp tasks. Use the `clickup` CLI. `clickup api` reaches any endpoint the commands below do not cover.

## Tracker location

- **Space**: `<space-name>` (`<space-id>`)
- **Folder**: `<folder-name>` (`<folder-id>`). Omit when the list is folderless.
- **List**: `<list-name>` (`<list-id>`)

If the repo has a directory-specific list binding, commands use it by default. Check `directory_defaults` in `~/.config/clickup/config.yml` for this repo's absolute path. If there is no entry, pass `--list-id <list-id>` explicitly. Verify with `clickup auth status` and `clickup task list --list-id <list-id> --json`.

ClickUp has no repo-scoped `#42`. A task is identified by its native ID (`86abc123`) or custom ID (`CU-abc123`). Commands take the ID, not the ClickUp URL. In a URL, use the ID segment after `/t/`.

## Conventions

- **Create an issue**: `clickup task create --list-id <list-id> --name "..." --markdown-description "..."`. Use a heredoc for a multi-line description. If this repo deliberately tracks work in the active sprint list, use `--current` in place of `--list-id`. Never hardcode a sprint list ID.
  - Follow the repo's existing task naming. If none is established, use a concise, descriptive, imperative title.
  - Populate what is known: `--status`, `--priority`, `--assignee`, `--tags`, `--due-date`, `--time-estimate`. Add acceptance criteria as a checklist.
  - Apply the configured triage tags when appropriate. See **Triage roles are tags** below.
- **Read an issue**: `clickup task view <task-id> --json` returns the description, status, tags, assignees, dependencies, and subtasks. `clickup comment list <task-id> --json` returns comments newest first. `clickup task activity <task-id>` returns the combined history.
- **List issues**: `clickup task list --list-id <list-id> --json`. Add `--include-closed` for all states and `--include-subtasks` for children. Under `--json`, read the "Not shown:" line on stderr. An empty result is not proof of absence. When it reports later pages, fetch them with `--page <n>`. Tasks linked into the list from another list appear only with `--linked`.
- **Filter by triage role**: `clickup task list --list-id <list-id> --json --jq '[.[] | select(any(.tags[]?; .name == "needs-triage"))]'`.
- **Make an issue a subtask of a parent**: `clickup task create ... --parent <parent-id>`, or `clickup task edit <child-id> --parent <parent-id>`. ClickUp subtasks are the native parent/child representation.
- **Blocking**: ClickUp's native **dependencies** are the canonical, UI-visible representation. Make a ticket wait on a blocker with `clickup task dependency add <child-id> --depends-on <blocker-id>`. `--blocks` records the same edge from the other side. A ticket is unblocked when every task it `depends_on` is closed. Use the status test in **Count open blockers** below.
- **Count open blockers**: read the task's dependency edges, then check each blocker's status:

  ```bash
  clickup task view <task-id> --json \
    | jq '[. as $task | .dependencies[]? | select(.task_id == $task.id) | .depends_on]'
  ```

  If that returns IDs, pass every blocker ID to one `clickup task view` and count the non-closed ones. `clickup task view` returns an object for one ID and an array for several. Normalise first:

  ```bash
  clickup task view <blocker-id> [<blocker-id> ...] --json \
    | jq 'if type == "array" then . else [.] end
          | [.[] | select(.status.type != "closed" and .status.type != "done")] | length'
  ```

  `0` means startable.

- **Comment on an issue**: `clickup comment add <task-id> "..."`. Comments parse markdown. `@username` resolves to a real mention.
- **Apply / remove triage tags**: `clickup task edit <task-id> --add-tags needs-triage --remove-tags needs-info`. Use `--add-tags`/`--remove-tags`, never `--tags`, which replaces the whole set.
- **Assign / claim**: find your user ID with `clickup auth status` (or `clickup member list`), then `clickup task edit <task-id> --assignee <user-id>`. There is no `@me` shorthand for assignees.
- **Close**: post the explanation with `clickup comment add <task-id> "..."`, then set the space's closed status with `clickup task edit <task-id> --status "<closed-status>"`. Discover the status with `clickup status list --space <space-id>`. Names vary by space, such as "Closed", "done", or "complete". Do not invent one.
- **Archive**: `clickup task archive <task-id>` removes a task from active views without deleting it. Close completed work. Archive duplicates or abandoned work.
- **Link a PR**: on GitHub, `clickup link pr <number> --task <task-id>`, or `clickup link pr` from a branch named `feature/CU-abc123-...`. `clickup link branch` and `clickup link commit` do the same for those objects. On GitLab, `clickup link pr` does not work. Add the MR URL to the task description or a comment instead.
- **Search**: `clickup task search "..."` when the ID is unknown. Search is a local index and can lag deletions. Add `--space` or `--folder` to scope a sweep, and read its "Not shown:" line.

## Docs

Domain language and ADRs live as one ClickUp Doc named `GLOSSARY` per list, parented to the repo's configured list (`--parent-type LIST`), not in task descriptions. Its root page indexes the contexts; one child page per context, named after the context, holds that context's domain glossary; an `adr` page beneath it holds one page per ADR named `ADR-NNNN — <title>`. The effort brief (destination, pipeline and taxonomy diagrams, downstream contract) stays on the wayfinding map's body, not in any doc. Link GLOSSARY from the map's Notes and Architecture decisions; never paste its content into the map body.

- **List docs**: `clickup doc list --parent-id <list-id> --parent-type LIST`.
- **Create a doc**: `clickup doc create --name "..." --parent-id <list-id> --parent-type LIST --create-page=false`. The returned doc id is what the `page` commands take. Docs render at `https://app.clickup.com/<workspace-id>/v/dc/<doc-id>`.
- **Create a page**: `clickup doc page create <doc-id> --parent-page-id <page-id> --name "..." --content "..." --content-format text/md`. Nest under another page with `--parent-page-id` (e.g. the root index, the context page, or `adr`); omit it for a top-level page.
- **Edit a page**: `clickup doc page edit <doc-id> <page-id> --content "..." --content-format text/md --content-edit-mode replace`. Content is markdown; `--content-edit-mode` controls replace vs append (default `replace`).
- **View a page**: `clickup doc page view <doc-id> <page-id>`.
- **Placement**: the wayfinder map keeps Destination, Notes, Decisions so far, Architecture decisions (ADRs as links), Not yet specified, Out of scope. Domain-modeling output (GLOSSARY / ADR equivalents) is written as pages in the GLOSSARY doc, never appended to the map description.

## Triage roles are tags

ClickUp has workflow **statuses** and freeform **tags**. The five canonical triage roles are stored as **tags** so they can change independently of the space's workflow. The category roles (`bug`, `enhancement`) are tags too. Check `clickup tag list --space-id <space-id>` before inventing one. Create missing tags with `clickup tag create <name> --space-id <space-id>`.

## Pull requests as a triage surface

**PRs as a request surface: no.** _(Set to `yes` if this repo treats external PRs as feature requests; `/triage` reads this flag.)_

ClickUp has no shared issue/PR number space and no pre-triage queue for PRs. When set to `yes`, file a ClickUp task for each external PR with the same triage tags and link it as in **Link a PR** above. Read the task with **Read an issue**, then read the PR with the code host's CLI: `gh pr view <number> --comments` and `gh pr diff <number>` on GitHub, or the `glab mr` equivalents on GitLab. Comment, label, and close the ClickUp task. Review and merge the PR on the code host.

## When a skill says "publish to the issue tracker"

Create a ClickUp task in the configured list, as in **Create an issue**.

## When a skill says "fetch the relevant ticket"

Read it as in **Read an issue** above.

## Wayfinding operations

Used by `/wayfinder`. The **map** is a single task with **child** tasks as tickets.

ClickUp has native **task types** in addition to tags. Set the task type at creation with `--type <id>` (works on `task create`, `task edit`, and `--from-file`) so the map and its tickets are visually distinguishable in ClickUp views. Task type IDs are **workspace-specific**: discover them with `clickup api team/<workspace-id>/custom_item` (the workspace ID is in `clickup auth status`; `0` is the built-in `task` type). Check the configured list's workspace before creating, and record the resolved IDs in `docs/agents/issue-tracker.md` for the repo.

Suggested mapping from wayfinder ticket type to ClickUp task type (adjust to the workspace's available types):

| wayfinder type | ClickUp task type |
| -------------- | ----------------- |
| `map`          | Map               |
| `research`     | Research          |
| `prototype`    | prototype         |
| `grilling`     | Feedback          |
| `task`         | task (`0`)        |

- **Map**: a single task in the configured list tagged `wayfinder:map` and created with the workspace's map task type (`--type <map-type-id>`), with the Notes / Decisions-so-far / Fog body as its markdown description. The body holds the effort brief (destination, pipeline and taxonomy diagrams, downstream contract) plus links into the GLOSSARY doc, never its contents. Create it with `clickup task create ... --tags wayfinder:map --type <map-type-id>`. Create any missing `wayfinder:*` tags as in **Triage roles are tags**.
- **Child ticket**: a task created as a ClickUp subtask of the map (`--parent <map-id>`). Tags: `wayfinder:<type>` (`research`/`prototype`/`grilling`/`task`). Task type: the workspace's type for that wayfinder type per the mapping above (`--type <type-id>`). The body is the question.
- **Blocking**: see **Blocking** under Conventions.
- **Frontier query**: list the map's subtasks with `clickup task view <map-id> --recursive --json --jq '.subtasks[]?'`, then bulk-view their IDs for full status, tags, assignees, and dependencies. Keep the open tasks tagged `wayfinder:<type>`, then drop any with an assignee or an open blocker. Use the status test in **Count open blockers**. Start with the first task in that array.
- **Claim**: `clickup task edit <task-id> --assignee <your-user-id>`, the session's first write.
- **Resolve**: `clickup comment add <task-id> "<answer>"`, then set the closed status. Read the map's markdown description, add the context pointer (gist + link) under the `## Decisions so far` heading, and write it back with `clickup task edit <map-id> --markdown-description "..."`.
