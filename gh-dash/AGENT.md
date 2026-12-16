# GitHub dashboard

<!-- dotfiles-module
version 1
platform darwin
platform omarchy
stow no-folding
-->

## Use

Try the dashboard from the repository root before linking it:

```sh
gh dash --config "$PWD/gh-dash/dot-config/gh-dash/config.yml"
```

Use `h`/`l` for sections, `j`/`k` for rows, `p` for a preview, `d` for a
PR diff, `s` for issues and notifications, and `R` to refresh all sections.

Review, Assigned and Mentions follow the signed-in account across GitHub.
Use a review request for code review and a direct mention for a decision.
Authorship alone is not a handoff. The project views cover `tnezdev` across
repositories, even when launched from a project directory. Approved shows
open approvals, not merge readiness. Landed covers the past week.

## Ownership and checks

- Stow owns only `~/.config/gh-dash/config.yml`. Keep the directory real.
  Leave GitHub auth, local overrides and extension installation or upgrades
  to the host. Check `gh auth status` and `gh dash --version` locally.
- Run `bash tests/portable.sh`, `./dotfiles doctor` and `./dotfiles plan`.
  If a generated or custom config already exists, compare it first. Stop
  on conflicts; never adopt or replace it automatically.
- After review, use the normal primary-checkout lifecycle on macOS. Omarchy
  requires separate manual approval. Restart `gh dash` after updates. If
  sections differ, check `.gh-dash.yml`, `GH_DASH_CONFIG` and `XDG_CONFIG_HOME`.
- To roll back, unstow only `gh-dash` before removing its source and restore
  any previous local config. No tmux configuration or session changes needed.
