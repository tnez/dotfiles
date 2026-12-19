# Neovim on macOS

Run `nvim`, `nvim .` or `nvim path/to/file.md`. Git and the shell use the
same ordinary `nvim` command. This is the minimal Neovim Next writing profile,
not the [isolated demo](../experiments/neovim-next/README.md): no sample file,
private HOME, working-directory change or guided Diffview tour. Omarchy keeps
its separate LazyVim setup.

## Use

- Insert mode: `kj` returns to Normal. Pause after Space, `g`, `[` or `]` for
  which-key hints. Space ? lists mappings.
- In Normal mode, press `g` then `Space` and type part of any visible word. Press
  its Flash label to jump, or Enter for the current match. Esc cancels and
  Ctrl-O jumps back. Only the current window participates; native search
  and character motions are unchanged.
- Markdown: Space p or `:Page` toggles the centered 80-column view without
  reformatting. Extra splits disable centering. Use `j` and `k` for display
  lines, counts for logical lines, and `[[` / `]]` for headings.
- In Markdown, press `Space r` in Normal mode to toggle between editing
  (literal markup, the default) and reading. In reading view,
  `[the guide](https://example.org)` displays as **the guide**. Press `Enter`
  on the label to open the link. Elsewhere, including in editing view, `Enter`
  moves down as usual. `gx` still works in both views.
  Neovim also hides some formatting markers when reading.
  Insert and Visual mode reveal the current line. This changes only the view,
  not the file or page width.
- Space o or `gO` toggles the native Markdown outline. Enter jumps, `q` closes.
  It moves below the document in narrow terminals.
- Ctrl-H/J/K/L moves between splits and, at an edge, between native Rex panes.
  In tmux use Ctrl-W followed by h/j/k/l for editor splits. No smart-splits,
  Herdr, AI, LSP, Diffview or other former Lazy integrations are configured.
- The terminal background selects TokyoNight Storm or Rosé Pine Dawn.

## Setup and verification

Use Neovim 0.13.0. Check `nvim --version` in the shell you actually use.
If the Homebrew binary is older, an explicit machine-local choice is
`mise use --global neovim@0.13.0`. This sets a personal default, not a
project override or a dotfiles-managed mise manifest.

Stow owns `~/.config/nvim` via [the macOS package](dot-config/nvim).
Existing directory links pick up edits on the next launch. On a new host,
follow the [dotfiles setup](../README.md) first. On first launch, review
the native `vim.pack` install prompt for the pinned GitHub plugins. Git
and network access are needed for missing packages. Installed packages
live under the Neovim data directory in `site/pack/core/opt`, not in Lazy.
Review `:packupdate` changes and the generated `nvim-pack-lock.json` together;
use `:packupdate ++lockfile` to reconcile existing packages to reviewed pins.

From the repository root, run `python3 tests/nvim.py` and, with Rex installed,
`python3 tests/rex-navigation.py`. Both use temporary homes and copies of the
installed pinned packages. Also check `nvim .`, `nvim README.md` and a Git
editor launch in your usual shell.

## Rollback

Preserve newer edits first. Restore the previous version of the entire
`nvim/` package from Git, including its Lazy lockfile, then reopen the editor.
If you added a personal mise selection only for this switch, remove just
that Neovim entry to fall back to Homebrew, or restore the previous selection.
Verify `nvim --version`. Git does not restore machine-local versions, plugin
checkouts or editor state. Do not delete those directories during migration.
