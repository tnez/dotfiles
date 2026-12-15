# Neovim Next

An opt-in macOS arm64 experiment, not a dotfiles module. No Stow, package
manager, project trust or agent session is required. Run these commands
from `experiments/neovim-next` in a trusted checkout.

## Prepare once

Requires Git, Bash and the official Neovim 0.13.0 macOS arm64 release.
Obtain the inputs explicitly (network access, no credentials required):

```sh
mkdir inputs
curl -fL https://github.com/neovim/neovim/releases/download/v0.13.0/nvim-macos-arm64.tar.gz \
  -o inputs/nvim-macos-arm64.tar.gz
git clone https://github.com/folke/tokyonight.nvim inputs/tokyonight.nvim
git clone https://github.com/rose-pine/neovim inputs/rose-pine
./prepare
./run
```

Alternatively, use `./prepare /absolute/path/to/archive /absolute/plugin/root`
with existing Git checkouts named as in `plugins.lock`. Preparation checks
the archive SHA-256 and exports the listed files from exact Git commits,
not the working trees. No downloads during startup. The terminal background
selects TokyoNight Storm or Rosé Pine Dawn.

The launcher sets a private HOME, XDG paths and NVIM_APPNAME, disables ShaDa,
and opens a **copy** of the sample. It does not reload or migrate an old
profile. Run `./check` with the same absolute input paths as `./prepare`
(or the default inputs) to test a disposable copy. Save locally with `:w` and quit with `:qa`. This is not a sandbox:
the working directory is inside the checkout. Keep secrets out. Inputs and
`.local/` are ignored, not backed up. To rebuild, quit the experiment and
move the entire existing `.local/` to a safe location first. Keep drafts
before cleaning the checkout. Normal `nvim` is unaffected.

## Writing and reading

Markdown opens in an approximately 80-column window. `:Page` toggles full
width without reflowing the document. Extra editor splits disable centering.
Use `j` / `k` for display lines, counts for logical lines and `kj` to return
to Normal mode. Jump between headings with `[[` / `]]`. Toggle the native
outline with `gO`, Enter to jump, `q` inside the outline to close it. The
outline moves below the text in terminals narrower than 100 columns.
