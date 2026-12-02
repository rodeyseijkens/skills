# Issue tracker: ClickUp

Issues and specs for this repo live as ClickUp tasks. Use the `clickup` CLI for all operations; its generic `clickup api` command reaches any endpoint not covered by the commands below.

## Tracker location

- **Space**: `<space-name>` (`<space-id>`)
- **Folder**: `<folder-name>` (`<folder-id>`) — omit when the list is folderless
- **List**: `<list-name>` (`<list-id>`)

If the repo has a directory-specific list binding, commands use it by default. Check `directory_defaults` in `~/.config/clickup/config.yml` for this repo's absolute path; if there is no entry, pass `--list-id <list-id>` explicitly. Verify with `clickup auth status` and `clickup task list --list-id <list-id> --json`.

ClickUp has no repo-scoped `#42`. A task is identified by its native ID (`86abc123`) or custom ID (`CU-abc123`). Commands take the ID, not the ClickUp URL; in a URL, use the ID segment after `/t/`.

## Conventions

- **Create an issue**: `clickup task create --list-id <list-id> --name "..." --markdown-description "..."`. Use a heredoc for a multi-line description. If this repo deliberately tracks work in the active sprint list, use `--current` in place of `--list-id`; never hardcode a sprint list ID.
  - Follow the repo's existing task naming; if none is established, use a concise, descriptive, imperative title.
  - Populate what is known: `--status`, `--priority`, `--assignee`, `--tags`, `--due-date`, `--time-estimate`. Add acceptance criteria as a checklist.
  - Apply the configured triage tags when appropriate; see **Triage roles are tags** below.
- **Read an issue**: `clickup task view <task-id> --json` for the description, status, tags, assignees, dependencies, and subtasks; `clickup comment list <task-id> --json` for comments (newest first). `clickup task activity <task-id>` gives the combined history.
- **List issues**: `clickup task list --list-id <list-id> --json` (add `--include-closed` for all states, `--include-subtasks` for children). Under `--json`, the "Not shown:" line goes to stderr: read it, because an empty result is not proof of absence. When it reports later pages, fetch them with `--page <n>`. Tasks linked into the list from another list appear only with `--linked`.
- **Filter by triage role**: `clickup task list --list-id <list-id> --json --jq '[.[] | select(any(.tags[]?; .name == "needs-triage"))]'`.
- **Make an issue a subtask of a parent**: `clickup task create ... --parent <parent-id>`, or `clickup task edit <child-id> --parent <parent-id>`. ClickUp subtasks are the native parent/child representation.
- **Blocking**: ClickUp's native **dependencies**, the canonical, UI-visible representation. Make a ticket wait on a blocker with `clickup task dependency add <child-id> --depends-on <blocker-id>`; `--blocks` records the same edge from the other side. A ticket is unblocked when every task it `depends_on` is closed; use the status test in **Count open blockers** below.
- **Count open blockers**: read the task's dependency edges, then check each blocker's status:

  ```bash
  clickup task view <task-id> --json \
    | jq '[. as $task | .dependencies[]? | select(.task_id == $task.id) | .depends_on]'
  ```

  If that returns IDs, pass every blocker ID to one `clickup task view` and count the non-closed ones. `clickup task view` returns an object for one ID and an array for several, so normalise first:

  ```bash
  clickup task view <blocker-id> [<blocker-id> ...] --json \
    | jq 'if type == "array" then . else [.] end
          | [.[] | select(.status.type != "closed" and .status.type != "done")] | length'
  ```

  `0` means startable.

- **Comment on an issue**: `clickup comment add <task-id> "..."`. Comments parse markdown; `@username` resolves to a real mention.
- **Apply / remove triage tags**: `clickup task edit <task-id> --add-tags needs-triage --remove-tags needs-info`. Use `--add-tags`/`--remove-tags`, never `--tags`, which replaces the whole set.
- **Assign / claim**: find your user ID with `clickup auth status` (or `clickup member list`), then `clickup task edit <task-id> --assignee <user-id>`. There is no `@me` shorthand for assignees.
- **Close**: post the explanation with `clickup comment add <task-id> "..."`, then set the space's closed status: `clickup task edit <task-id> --status "<closed-status>"`. Discover it with `clickup status list --space <space-id>`; status names vary by space ("Closed", "done", "complete"). Do not invent one.
- **Archive**: `clickup task archive <task-id>` removes a task from active views without deleting it. Close completed work; archive duplicates or abandoned work.
- **Link a PR**: on GitHub, `clickup link pr <number> --task <task-id>` (or `clickup link pr` from a branch named `feature/CU-abc123-...`); `clickup link branch` and `clickup link commit` do the same for those objects. On GitLab, `clickup link pr` does not work; add the MR URL to the task description or a comment instead.
- **Search**: `clickup task search "..."` when the ID is unknown. Search is a local index and can lag deletions; add `--space` or `--folder` to scope a sweep, and read its "Not shown:" line.

## Triage roles are tags

ClickUp has workflow **statuses** and freeform **tags**. The five canonical triage roles are stored as **tags** so they can change independently of the space's workflow; the category roles (`bug`, `enhancement`) are tags too. Check `clickup tag list --space-id <space-id>` before inventing one. Create missing tags with `clickup tag create <name> --space-id <space-id>`.

## Pull requests as a triage surface

**PRs as a request surface: no.** _(Set to `yes` if this repo treats external PRs as feature requests; `/triage` reads this flag.)_

ClickUp has no shared issue/PR number space and no pre-triage queue for PRs. When set to `yes`, file a ClickUp task for each external PR with the same triage tags and link it as in **Link a PR** above. Read the task with **Read an issue** and the PR itself with the code host's CLI (`gh pr view <number> --comments` and `gh pr diff <number>` on GitHub, the `glab mr` equivalents on GitLab). Comment, label, and close the ClickUp task; review and merge the PR on the code host.

## When a skill says "publish to the issue tracker"

Create a ClickUp task in the configured list, as in **Create an issue**.

## When a skill says "fetch the relevant ticket"

Read it as in **Read an issue** above.

## Wayfinding operations

Used by `/wayfinder`. The **map** is a single task with **child** tasks as tickets.

- **Map**: a single task in the configured list tagged `wayfinder:map`, with the Notes / Decisions-so-far / Fog body as its markdown description. `clickup task create ... --tags wayfinder:map`; create any missing `wayfinder:*` tags as in **Triage roles are tags**.
- **Child ticket**: a task created as a ClickUp subtask of the map (`--parent <map-id>`). Tags: `wayfinder:<type>` (`research`/`prototype`/`grilling`/`task`). The body is the question.
- **Blocking**: see **Blocking** under Conventions.
- **Frontier query**: list the map's subtasks (`clickup task view <map-id> --recursive --json --jq '.subtasks[]?'`), then bulk-view their IDs for full status, tags, assignees, and dependencies. Keep the open tasks tagged `wayfinder:<type>`, then drop any with an assignee or an open blocker (see **Count open blockers** for the status test). First in the map's subtask array order wins.
- **Claim**: `clickup task edit <task-id> --assignee <your-user-id>`, the session's first write.
- **Resolve**: `clickup comment add <task-id> "<answer>"`, set the closed status, then read the map's markdown description, append the context pointer (gist + link) under Decisions so far, and write it back with `clickup task edit <map-id> --markdown-description "..."`.
