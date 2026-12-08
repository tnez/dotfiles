# Rex on macOS

<!-- dotfiles-module
version 1
platform darwin
stow no-folding
-->

Rex runs the sessions; don't nest tmux or start Ghostty's HOME/SCOUT launcher
by default. Rex's sidebar and session picker can then show each workspace and
its activity directly. To use Scout, attach to your existing tmux session in
one Rex terminal and use tmux's secondary prefix, **Ctrl-B**, then **a**.

## Keys

Press **Ctrl-Space**, release, then press:

| Key | Rex action |
| --- | --- |
| `-` / `/` | Split below / to the right |
| Arrow | Focus the neighboring Rex pane |
| `z` | Zoom or unzoom the pane |
| `e` | Enter resize mode: `h/j/k/l` move the Rex divider left/down/up/right; Esc exits |
| `v` | Enter Rex copy mode (also Cmd-Shift-C) |
| `c` / `n` / `r` | New tab / next tab / rename tab |
| `s` | Open the Rex session picker |
| `q` | Reload Rex configuration |
| Space | Open the command palette |
| Ctrl-Space | Send a literal Ctrl-Space to the terminal |

Without a prefix, **Ctrl-H/J/K/L** focus left/down/up/right. These replace
shell editing shortcuts (e.g. Ctrl-L to clear). When the foreground process
is Neovim, tmux or SSH, Rex sends the original key through instead. In a
local Neovim normal-mode split, smart-splits moves within the editor first,
then hands off to Rex at an edge. Inside tmux, tmux keeps that role; over
plain SSH the remote application owns the keys. Prefix + arrow always moves
between Rex panes. Option-H/J/K/L are unchanged.

Resize mode acts on the outer Rex split, even when Neovim is focused. Use
`h/j/k/l` repeatedly without the prefix. Other typing is ignored until Esc.

In copy mode, move with `h/j/k/l` or search with `/`. Press `v` to start a
character selection (`V` for lines), extend it, and press `y` to copy to the
macOS clipboard and exit. Paste with Cmd-V, or cancel before yanking with Esc.
Inside an attached tmux, Ctrl-B then `v` still opens tmux's own copy mode.

Use Rex's own copy, paste and close actions; don't recreate tmux's copy
buffer, status bar, or immediate kill shortcuts. Rex's normal Command
shortcuts remain available if macOS claims Ctrl-Space for input switching.

## Appearance is a client preference

In Rex Settings → **Terminal → Typography**, choose **JetBrains Mono, 14 pt**.
Under **Themes → Import Theme**, import `TokyoNight Storm` and `Rose Pine Dawn`
from `/Applications/Ghostty.app/Contents/Resources/ghostty/themes/`.
Select the former for Dark Mode and the latter for Light Mode, then choose
**Interface → Appearance → Auto** to follow macOS. Keep Rex's native window
controls and sidebar rather than copying Ghostty's undecorated window.
These are [Mac settings](https://www.superlogical.com/rex/docs/reference/mac-settings),
not server-side Lua settings.

## Ownership, checks and recovery

Install/update Rex separately. Stow owns only `~/.config/rex/init.lua`
on the Mac server, not the enclosing directory or client preferences.
If the server uses `REX_CONFIG` or a nondefault `XDG_CONFIG_HOME`, confirm
the effective path first. Never adopt an existing regular config.

- Check the candidate without applying it:
  `rex config check rex/dot-config/rex/init.lua` from the repo root.
- Review `./dotfiles doctor` and `./dotfiles plan` before approved activation
  from the canonical checkout. Once linked, run `rex config check` there on
  the server host and `rex config reload` when ready; no restart is needed.
- Run `python3 tests/rex-navigation.py` to exercise all four keys on a private
  Rex server with real Neovim splits. This does not drive the macOS GUI.
- Smoke check in a spare Rex tab: split right, focus left, zoom twice, open
  the session picker. If a sequence is shadowed, check client-local shortcut
  overrides and macOS input shortcuts before changing the shared config.
- To retire, simulate unstow first, remove only the verified owned link with
  approval, restore any prior config, and reload. Don't close sessions or
  remove other Rex files.
