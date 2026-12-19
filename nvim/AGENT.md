# Nvim component

<!-- dotfiles-module
version 1
platform darwin
stow standard
-->

Stow owns `dot-config/nvim` on macOS. Keep the normal `nvim` command,
working directory and standard data paths. Omarchy's LazyVim is separate.
The [README](README.md) covers Neovim 0.13, native packages, keys and recovery.
Homebrew remains in the macOS inventory; respect machine-local mise choices.

Keep Flash opt-in via Normal-mode `g Space` in the current window only.
Leave native search and character motions alone.

Keep Markdown literal by default. Use native concealment for the Markdown-only
`Space r` reading toggle, independent of `Space p` page width. Delegate Enter
to `gx` only on links in reading view; preserve native Enter elsewhere.

Keep the daily profile minimal. The fixed tour, fixture snapshots and
isolated launcher belong in `experiments/neovim-next`, not this package.
Do not load legacy Lazy plugins or delete their checkouts, state or
unmanaged files. Review native package changes and the lockfile together.

Run `./dotfiles doctor` and `./dotfiles plan` before approved activation
from the canonical primary. Inspect exact links: an existing directory
link is already live and does not require restowing. Run
`python3 tests/nvim.py` and `python3 tests/rex-navigation.py` with the
pinned packages installed. Verify splits before Rex handoff; do not route
nested tmux or Herdr navigation to Rex.
