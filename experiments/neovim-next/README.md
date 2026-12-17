# Neovim Next

The [daily macOS profile](../../nvim/README.md) now uses the writing setup.
This remains an opt-in macOS arm64 demo, not a dotfiles module. No Stow, package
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
git clone https://github.com/folke/which-key.nvim inputs/which-key.nvim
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

## Keys and panes

In Normal mode pause after Space, `g`, `[` or `]` for which-key hints.
Space ? shows bindings. Space p toggles page width and Space o toggles
the Markdown outline.

Ctrl-H/J/K/L moves left/down/up/right within Neovim. In a native Rex
pane, the launcher passes the resolved CLI path, server and block ID.
At an editor edge the same keys ask Rex to focus the next pane without
starting a server. Elsewhere they stop at the edge. No multiplexer is
required. To verify in Rex, use the [Rex bindings](../../rex/AGENT.md#keys)
and try Ctrl-L twice from the left of a Neovim vertical split with another
Rex pane to the right. Follow with Ctrl-H twice to return.

## A guided detour: the missing paragraph

Leave a sentence unsaved. Space t (`:Tour`) opens a separate tab with
an annotated location list. Follow `]l` and `[l` from the review guide
through the key binding to the regression test. Use Space h (`:TourNote`)
to preview the current stop or the selected list row. Move to dismiss the
note. `:tabclose` returns you to the draft and its own outline.

This is a fixed lesson, not a running agent or a live Git review. Preparation
copies the three legacy Diffview fixtures from `examples/`. Stops are located by
text when the tour opens; do not edit these snapshots during the exercise.
No plugin or model is needed to render a note.
