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
| Space or `s` | Open the Rex session picker |
| `,` | Open the command palette |
| `q` | Reload Rex configuration |
| Ctrl-Space | Send a literal Ctrl-Space to the terminal |

Without a prefix, **Ctrl-H/J/K/L** focus left/down/up/right. These replace
shell editing shortcuts (e.g. Ctrl-L to clear). When the foreground process
is Neovim, tmux or SSH, Rex sends the original key through instead. In a
local Neovim normal-mode split, the editor moves between windows first,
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

## Kitty Browser

With local `kb` in the foreground, start in navigation mode:

| Key | Action |
| --- | --- |
| `j` / `k` | Down / Up arrow |
| Shift-J / Shift-K | Scroll the page down / up by half the current viewport |
| `f` | Label visible links; type the label to follow, Esc to cancel |
| Ctrl-D / Ctrl-U | Page down / up (full pages) |
| `g` / `G` | Home / End |
| `/` | Find; type a query, Enter advances, Esc closes Find |
| `n` / `N` | Next / previous match |
| `o` | Edit address; Enter accepts, Esc cancels |
| `i` / Esc | Type normally / return to navigation |

Hints use lowercase `asdfghjkl`. Type the remaining letters as the labels
narrow. Hints expire after 15 seconds and disappear on scroll, resize or
click. They cover visible HTTP(S) links in the main document, not downloads,
frames or shadow roots. Some sites block scripted clicks. Shift-J/K scroll
the main page, not a nested scrolling panel.

These three shortcuts use `kb list` and `kb ctl -i ID eval`. For a browser
running from `~/.local/bin/kb`, Rex uses that known location directly;
other installs must be on the server's PATH. Never run arbitrary paths
reported by a pane. Require an exact pane match, not the default browser.
The overlay is temporary and runs in the page, without installing an extension.

Rex sees the foreground process, not browser focus. After clicking a text
field, press `i` before typing. Esc also reaches the browser; if a field
keeps focus, click the page body to scroll instead of moving the caret.
Ctrl-F, Cmd-F and Cmd-L also enable typing. Ctrl-L is still pane navigation.
Typing mode belongs to the pane and browser process and resets on config
reload. No browser extension, wrapper or additional Stow link is needed.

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
  Rex server with the [daily Neovim profile](../nvim/README.md) and its
  pinned packages installed. This does not drive the macOS GUI.
- Run `lua tests/rex-browser.lua` from the repo root to check browser key
  routing with a fake terminal. Run `node tests/rex-hints.mjs` to exercise
  the embedded JavaScript with a fixture DOM. Manually check `f`, Esc,
  following a label and Shift-J/K on an ordinary article before relying
  on them. Do not launch Chromium in a disposable HOME
  for automated tests: macOS can prompt for a missing login keychain.
  For a manual check in an existing browser, try scrolling, searching and
  typing literal `jk` in a field; verify a shell pane still types normally.
- Smoke check in a spare Rex tab: split right, focus left, zoom twice, open
  the session picker. If a sequence is shadowed, check client-local shortcut
  overrides and macOS input shortcuts before changing the shared config.
- To retire, simulate unstow first, remove only the verified owned link with
  approval, restore any prior config, and reload. Don't close sessions or
  remove other Rex files.
