---
name: hyprland
description: "Computer use on a Linux Hyprland desktop through the shell and the hyprmasq plugin. It needs no computer-use tool, so prefer it when those tools aren't connected. Use when the user asks you to control their computer, look at their screen, work an app, or arrange windows and monitors."
---

# Hyprland

You are working on the user's live desktop, and they are probably sitting at it. hyprmasq lets you drive one window **in the background**: it renders that window offscreen and sends input to it alone, so the user's cursor, focus and workspace stay theirs. Work that way by default. Only arranging windows and monitors touches the user's view, and only because they asked for it.

Everything here is plain shell: `hyprctl`, `jq` and hyprmasq's two command-line tools. The plugin's own reference is `hyprctl hyprmasq help`, `hyprmasq-input --help` and `hyprmasq-launch --help`.

## Preflight

Run once per session, before the first action:

1. `hyprctl version` must succeed. If it fails, there is no reachable Hyprland session: stop and tell the user.
2. `hyprctl hyprmasq version` must print `hyprmasq <version> interface 5`. `unknown request` means the plugin is not loaded: stop and tell the user. On NixOS it comes from `programs.hyprmasq.enable` plus `dofile("/etc/xdg/hypr/hyprmasq_plugin.lua")` in `hyprland.lua`. Another interface number means the commands below may have changed: check `hyprctl hyprmasq help` before going on.
3. `command -v hyprmasq-launch hyprmasq-input jq` must find all three. If one is missing, stop and tell the user: the first two ship with the plugin package.

## Pick the window

Every hyprmasq command names a window by its `address` from `hyprctl -j clients`.

- **A window of your own** is the default: start the app on a hidden workspace and drive it there.

  ```sh
  addr=$(hyprmasq-launch -- <command> [args…])
  ```

  It prints the address of the app's first window. An app that hands the launch to an instance already running (a browser, `footclient`, a single-instance terminal such as the user's `ghostty`) or that D-Bus starts makes the launch time out. Start a separate instance instead: `firefox --new-instance -P <profile>`, `ghostty --gtk-single-instance=false`.
- **A window the user already has open**, when the task is about that window: take its address from `hyprctl -j clients | jq -r '.[] | "\(.address)  \(.workspace.name)  \(.class)  \(.title)"'`. A second window of an app the user is typing in shares its Wayland connection, so drags, held keys and modified clicks get unreliable there. Prefer a separate instance when you have the choice.

Check `hyprctl -j hyprmasq eis list` first: a window that already has a socket is being driven by another agent, and `eis open` would hand you that agent's socket. Pick another window, or ask the user. Then open the window's input socket, and keep the path:

```sh
socket=$(hyprctl hyprmasq eis open "$addr")
```

## The loop

Every action is **closed-loop**: _shoot → act → wait → shoot_.

1. **Shoot** the window into your scratch directory (`$scratch` below; an absolute path without spaces) and keep the reply:

   ```sh
   shot=$(hyprctl -j hyprmasq screenshot "$addr" "$scratch/s1.png")
   ```

   View the PNG with your image-reading tool. The reply carries `scale`, `region` and `commits`. When it says `resizing`, `starved` or `outdated` true, the image may show an older frame: wait (step 3) and shoot again.
2. **Act** with one `hyprmasq-input` run. Coordinates are **window-local logical pixels**: image pixel `PX,PY` is at `region.x + PX/scale`, `region.y + PY/scale`.

   ```sh
   hyprmasq-input --socket "$socket" move 120 40 click text 'hello' keys enter
   ```
3. **Wait** for the window to redraw since your shot:

   ```sh
   hyprctl -j hyprmasq wait "$addr" since "$(jq .commits <<<"$shot")" expect 1000
   ```

   `ended` is `quiet` once it has drawn its response, `no_redraw` when nothing changed, `timeout` after 4.5 s, or `window_closed`. Wait again for slow apps.
4. **Shoot** again and read back. The step is done when the new shot shows the target state. Exit status 0 from `hyprmasq-input` only proves the plugin delivered the events, not that the app acted on them.

Ask first before any action that is irreversible or reaches other people: sending a message, submitting a form, paying, closing a window that may hold unsaved work.

## Finish

The task is done when the read-back shows its target state. Then:

1. `hyprctl hyprmasq lease "$addr" release` if you took a lease, and `hyprctl hyprmasq eis close "$addr"` for every socket you opened in this run.
2. Close the windows you launched, unless the user wants to keep them: `hyprctl dispatch 'hl.dsp.window.close({ window = "address:0x…" })'`.
3. Delete your screenshots.

## hyprmasq commands

All `hyprctl hyprmasq …` arguments are plain words (`since`, `max`, `release`): `hyprctl` takes any argument that starts with a dash as its own flag. With `-j` every reply but `help` is one JSON object, and errors are JSON too with exit status 0, so check `.ok`; without `-j`, an error prints `error: …` and exits 7.

| Need | Command |
| --- | --- |
| Smaller image | `screenshot "$addr" <path> max 1280` |
| One region, in window-local pixels | `screenshot "$addr" <path> X Y W H` |
| Menus that reach past the window | `screenshot "$addr" <path> popups` (`region.x`/`y` may go negative) |
| Size, scale, open popups, lease | `hyprctl -j hyprmasq state "$addr"` |
| Wait for quiet, no baseline | `hyprctl hyprmasq wait "$addr"` |
| Windows your launches opened | `hyprctl -j hyprmasq launched` |

**Menus and dropdowns** close when the window loses its emulated focus, about a second after your last input. Take a focus lease before the click that opens one, and release it after the pick:

```sh
hyprctl hyprmasq lease "$addr" 60000 agent
```

**Clipboard.** What a driven app copies goes to a separate agent clipboard, never the user's, and a paste through `hyprmasq-input` pastes only that. To paste your own text, set it as hex, then send the app's paste shortcut (`ctrl+shift+v` in terminals):

```sh
hyprctl hyprmasq clipboard set "$(printf '%s' "$text" | od -An -tx1 -v | tr -d ' \n')"
hyprmasq-input --socket "$socket" keys ctrl+v
```

`hyprctl hyprmasq clipboard` then says whether the paste took all of it.

**New windows** that input opens (dialogs, file choosers) land on the driven window's workspace, floating and without the user's focus. Find them as the addresses in `hyprctl -j clients` that were not there before your input, then open a socket on each. Compare addresses rather than `pid`: a dialog from another process, such as a portal file chooser, has its own `pid` and may open on the user's workspace.

**X11 apps** work, with menus as windows of their own and no lease, and they share the user's X clipboard: a paste there can paste the user's own clipboard. Prefer an app's Wayland mode when it has one.

## hyprmasq-input

`hyprmasq-input --socket "$socket" ACTION…` checks every action against the window and the keymap before sending anything, sends them in order at a hand's pace, and exits 0 once the plugin delivered all of them. Exit 2 (bad arguments, untypable text) and 3 (refused) mean nothing was sent; exit 1 means some input may have arrived, so shoot before retrying. `--json` prints the outcome.

| Action | Effect |
| --- | --- |
| `move X Y` then `click [left\|right\|middle [COUNT [MODS]]]` | Click, such as `click left 2` or `click left 1 ctrl` |
| `text 'TEXT'` | Type TEXT literally |
| `type 'TEXT'` | Type with tags: `<enter>`, `<tab>`, `<down:5>`, `<shortcut:ctrl+l>`, `<wait:300>`; `\<` is a literal `<` |
| `keys CHORD [REPEAT]` | Press a chord, such as `keys ctrl+shift+t` or `keys enter` |
| `wheel DX DY` | Scroll whole notches; positive DY scrolls down |
| `path 2 X1 Y1 X2 Y2` | Drag from one point to the other |
| `hold CHORD MS` | Hold keys for MS |

## Reading state

`hyprctl -j <command>` returns JSON; `hyprctl --help` lists the commands. `hyprctl binds -j` shows the user's own shortcuts and launch commands.

**Coordinates** of the desktop are global layout pixels: logical, the physical pixels divided by the monitor's scale. All monitors tile one shared plane, so the origin can be negative.

- Monitor `x`, `y` is its top-left corner on the plane. Logical size is `width/scale` × `height/scale`, swapped when `transform` is odd.
- Client `at` and `size` are already logical and global.
- A client is drawn only when its workspace is a monitor's `activeWorkspace` or `specialWorkspace`. hyprmasq screenshots and input work on the others too.

## Looking at the user's screen

A hyprmasq screenshot shows one window's own content. To see what the user sees, with bars, launchers and every window, capture a monitor with `grim -s 1 -o <name> "$scratch/screen.png"` (`-s 1` makes one image pixel one logical pixel). If `grim` is missing, ask the user to install it. hyprmasq input reaches only windows: bars, launchers and notifications show up here but cannot be clicked or typed into, so ask the user to do those steps. Screenshots catch everything shown, including private messages and credentials: keep them in your scratch directory and describe only what the task needs.

## Arranging windows and monitors

This branch moves the user's own view, so do it only for a task that asks for it. Dispatch with `hyprctl dispatch '<hl.dsp expression>'`. List every dispatcher with:

```sh
hyprctl repl 'local o={} for k,v in pairs(hl.dsp) do if type(v)=="table" then for k2 in pairs(v) do o[#o+1]=k.."."..k2 end else o[#o+1]=k end end table.sort(o) return table.concat(o," ")'
```

The `hl.bind` lines in `~/.config/hypr/hyprland.lua` are working examples of each dispatcher's arguments. A dispatch with the wrong arguments errors with the shape it expects. `hyprctl dispatch` prints `ok` even for many wrong arguments, so read back the state the dispatch should have changed.

Target windows with `window = "address:0x…"`: it names exactly one window, where `class:<regex>` and `title:<regex>` can match the wrong one.

| Goal | Expression |
| --- | --- |
| Focus a window | `hl.dsp.focus({ window = "address:0x…" })` |
| Switch workspace | `hl.dsp.focus({ workspace = 3 })` |
| Move a window to a workspace | `hl.dsp.window.move({ workspace = 3, window = "address:0x…", follow = false })` |

To hand a window you drove to the user, move it to their monitor's `activeWorkspace` id.
