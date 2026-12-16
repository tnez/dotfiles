#!/bin/bash
# Full retained package layout in a disposable home, never a live activation.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
command -v stow >/dev/null
REPO_ROOT=$ROOT
# shellcheck source=../lib/dotfiles/modules.sh
. "$ROOT/lib/dotfiles/modules.sh"
selected=$(list_modules omarchy | cut -d '|' -f 1 | paste -sd ' ' -)
test "$selected" = 'agents cliamp codex dev gh-dash git omarchy pi tmux yazi'
for platform in darwin omarchy; do
  list_modules "$platform" | grep '^gh-dash|no-folding|darwin omarchy|' \
    >/dev/null
  list_modules "$platform" | grep '^yazi|no-folding|darwin omarchy|' \
    >/dev/null
  list_modules "$platform" | grep '^dev|no-folding|darwin omarchy|' \
    >/dev/null
done
printf 'ok - shared modules selected; Omarchy excludes macOS shells and Neovim\n'
python3 - "$ROOT" <<'PY'
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import tomllib

root = Path(sys.argv[1])
with tempfile.TemporaryDirectory(prefix='dotfiles-portable-') as temp:
    temp = Path(temp)
    repo, home = temp / 'repo', temp / 'home'
    repo.mkdir()
    home.mkdir()
    environment = {**os.environ, 'HOME': str(home)}
    packages = sorted(p.parent.name for p in root.glob('*/AGENT.md'))
    for package in packages:
        shutil.copytree(root / package, repo / package, symlinks=True)
    unmanaged = ('.pi/agent/auth.json', '.pi/agent/settings.json',
                 '.codex/config.toml',
                 '.agents/skills/dottie/SKILL.md', '.config/nvim-local/file',
                 '.config/herdr/config.toml', '.config/cliamp/config.toml',
                 '.config/cliamp/profiles/mux/history.toml',
                 '.config/gh-dash/local.yml',
                 '.config/yazi/package.toml',
                 '.config/yazi/plugins/toggle-pane.yazi/main.lua')
    for relative in unmanaged:
        path = home / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text('unmanaged\n')

    def stow(package, action='--restow', success=True):
        args = ['stow', '--dir=' + str(repo), '--target=' + str(home),
                '--dotfiles', '--ignore=^(AGENT[.]md|README.*|[.]gitignore|'
                'knowledge-base-skill-adapter)$', action]
        if package in ('agents', 'codex', 'dev', 'gh-dash', 'pi', 'yazi'):
            args.append('--no-folding')
        result = subprocess.run(args + [package], env=environment,
                                capture_output=True, text=True)
        assert (result.returncode == 0) == success, result.stderr

    # A new managed target may not overwrite an unmanaged file.
    conflict = home / '.bashrc'
    conflict.write_text('keep me\n')
    stow('bash', '--simulate', success=False)
    assert conflict.read_text() == 'keep me\n'
    conflict.unlink()
    dash = home / '.config/gh-dash/config.yml'
    dash.write_text('keep my dashboard\n')
    stow('gh-dash', '--simulate', success=False)
    assert dash.read_text() == 'keep my dashboard\n'
    dash.unlink()
    stow('gh-dash', '--stow')
    assert dash.is_symlink() and not dash.parent.is_symlink()
    yazi_keymap = home / '.config/yazi/keymap.toml'
    yazi_keymap.write_text('keep my keymap\n')
    stow('yazi', '--simulate', success=False)
    assert yazi_keymap.read_text() == 'keep my keymap\n'
    yazi_keymap.unlink()
    stow('yazi', '--stow')
    assert not (home / '.config').is_symlink()
    assert not (home / '.config/yazi').is_symlink()
    for package in packages:
        declaration = (repo / package / 'AGENT.md').read_text()
        if 'stow none\n' in declaration:
            continue
        stow(package)
        stow(package)
    assert not (home / 'AGENT.md').exists()
    assert not (home / 'README.md').exists()
    pi_settings = home / '.pi/agent/settings.json'
    assert not pi_settings.is_symlink()
    assert pi_settings.read_text() == 'unmanaged\n'
    # Agent components are materialized separately, never Stow-activated.
    for relative in ('AGENTS.md', '.codex/AGENTS.md', '.pi/agent/AGENTS.md',
                     '.pi/agent/keybindings.json'):
        assert not (home / relative).exists()
    assert 'TNEZDEV_KNOWLEDGE_BASE_ROOT' in (
        repo / 'agents/AGENTS.md').read_text()
    for path in (repo / 'pi/dot-pi/agent').glob('*.json'):
        json.loads(path.read_text())
    with (repo / 'codex/dot-codex/config.base.toml').open('rb') as file:
        config = tomllib.load(file)
    assert config['approval_policy'] == 'on-request'
    assert config['sandbox_mode'] == 'workspace-write'
    with yazi_keymap.open('rb') as file:
        keymap = tomllib.load(file)
    assert keymap['mgr']['prepend_keymap'] == [{
        'on': 'T', 'run': 'plugin toggle-pane max-preview',
        'desc': 'Maximize or restore preview',
    }]
    assert 'ya pkg add yazi-rs/plugins:toggle-pane' in yazi_keymap.read_text()
    with (home / '.config/yazi/yazi.toml').open('rb') as file:
        tomllib.load(file)
    print('ok - Yazi TOML, preview keymap and unmanaged conflict safety')
    # Validate every retained Stow leaf's exact resolved target.
    for package in packages:
        if 'stow none\n' in (repo / package / 'AGENT.md').read_text():
            continue
        for source in (repo / package).rglob('*'):
            if source.is_dir() or source.name in (
                'AGENT.md', 'README.md', '.gitignore',
                'knowledge-base-skill-adapter'):
                continue
            relative = source.relative_to(repo / package)
            if package == 'omarchy' and str(relative) == 'dot-local/bin/dev':
                continue  # retained compatibility source, ignored by Stow
            if not relative.parts[0].startswith('dot-'):
                continue
            target = home.joinpath(*(
                '.' + part[4:] if part.startswith('dot-') else part
                for part in relative.parts))
            assert target.resolve() == source.resolve(), (target, source)
    assert (home / '.codex/config.toml').read_text() == 'unmanaged\n'
    assert (home / '.local/bin/dev').resolve() == (
        repo / 'dev/dot-local/bin/dev').resolve()
    assert not (home / '.local/bin').is_symlink()
    print('ok - retained packages restow; agent files are not Stow targets')
    for package in reversed(packages):
        if 'stow none\n' not in (repo / package / 'AGENT.md').read_text():
            stow(package, '--delete')
    for relative in unmanaged:
        assert (home / relative).read_text() == 'unmanaged\n'
    assert not (home / '.pi/agent/AGENTS.md').is_symlink()
    assert not dash.exists() and not dash.is_symlink()
    assert not yazi_keymap.exists() and not yazi_keymap.is_symlink()
    assert not (home / '.config/yazi/yazi.toml').exists()
    print('ok - unstow preserves unmanaged state, Dottie and retired configs')
PY
