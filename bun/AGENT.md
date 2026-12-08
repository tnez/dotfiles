# Bun component

<!-- dotfiles-module
version 1
platform darwin
stow standard
-->

## Desired state

This component owns only `bunfig.toml`, the Bun CLI configuration activated
with GNU Stow on `darwin` hosts. It does not own the Bun runtime or its
version.

## Operations

- Install or update configuration with `dotfiles apply` from the canonical
  primary checkout after reviewing `dotfiles plan`.
- Check declaration, target, and link health with `dotfiles doctor` and
  `dotfiles plan`.
- Manage the Bun runtime with mise. Declare project-specific versions in
  each project's `mise.toml`; keep the chosen global runtime version in
  machine-local mise configuration. Do not add Bun or `oven-sh/bun` to the
  shared `brew/Brewfile` or add a shared global runtime version manifest.

## Agent guidance

Preserve unmanaged files and machine-local state. Read any colocated README
and inspect the target application’s current configuration before changing
this component. Do not infer consent for destructive migration or package
trust decisions.
