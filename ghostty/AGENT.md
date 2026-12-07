# Ghostty component

<!-- dotfiles-module
version 1
platform darwin
stow standard
-->

## Desired state

Stow owns `~/.config/ghostty/config` on macOS. Keep JetBrains Mono at 14pt,
zero window padding, and no window decorations. Use TokyoNight Storm when
macOS is dark and Rose Pine Dawn when it is light; Ghostty follows the desktop
appearance automatically through the paired `theme` setting.

On application launch, Ghostty's first terminal opens the tmux **HOME**
session and warms **SCOUT** without displaying the popup. New terminals in the
same Ghostty launch still open the normal shell. The first terminal runs the
Stow-owned tmux helper through a login zsh so macOS can find Homebrew tools and
Pi in the normal profile. Ghostty adds the outer `exec` itself on macOS; do
not add another at the start of `initial-command`. If the helper or tmux
startup fails, that terminal falls back to interactive zsh. Missing Pi alone
does not block **HOME**.

This is only a Ghostty startup preference, not a Login Item or LaunchAgent.
It does not apply to Omarchy. See [the tmux component](../tmux/AGENT.md) for
session lifecycle and the introduction of the **SCOUT** name.

## Operations and health

- Install Ghostty 1.2 or newer separately; this component does not provision
  the application.
- Review `./dotfiles doctor` and `./dotfiles plan` before approved activation
  from the canonical primary checkout. An existing link to this package becomes
  valid as soon as its source is restored; no restow is needed in that case.
- Run `bash tests/ghostty.sh` for isolated ownership and Stow checks.
- With Ghostty installed, run `ghostty +validate-config` and
  `ghostty +show-config` to validate the effective configuration, including any
  machine-local overrides. Both named themes must be installed.
- Reload Ghostty's configuration with Cmd+Shift+, after editing. Open a new
  window if decorations do not update; verify light/dark switching manually.
  Disabling decorations also disables native macOS tabs.
- To verify the startup command, quit and relaunch Ghostty when you are ready:
  its first terminal should show **HOME** and `prefix+a` should show Scout.
  Check that a later window is a normal shell. No tmux reload or server restart
  is needed. The popup suite exercises the initial command on a private tmux
  server with fake Pi; it does not drive the running Ghostty app.

## Ownership and recovery

Preserve the regular config at
`~/Library/Application Support/com.mitchellh.ghostty/config`; it is machine-owned
and can override these preferences. Do not adopt, replace, or delete it. Inspect
its relevant settings if effective preferences differ from this package.

To restore the previous first-terminal behavior, remove `initial-command`
and relaunch Ghostty. This does not stop **HOME**, **SCOUT**, or other sessions.

To retire this package, inspect exact link ownership and simulate unstow from
its original primary checkout before any approved removal. Retire owned links
before deleting sources; preserve unrelated regular files. See
`docs/retirement.md` for recovery safeguards.
