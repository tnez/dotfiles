"""Offline smoke test and disposable home for the macOS Neovim profile."""
import json
import os
from pathlib import Path
import shutil
import subprocess as sp
import tempfile

ROOT = Path(__file__).resolve().parents[1]


def prepare_editor(home):
    # Resolve the real binary before replacing HOME (mise shims need it).
    binary = sp.check_output([
        'nvim', '--headless', '-u', 'NONE', '-i', 'NONE',
        '+lua io.write(vim.v.progpath)', '+qa',
    ], text=True, timeout=10)
    config = home / '.config/nvim'
    shutil.copytree(ROOT / 'nvim/dot-config/nvim', config)
    data = Path(os.getenv('XDG_DATA_HOME', Path.home() / '.local/share'))
    opt = Path('nvim/site/pack/core/opt')
    lock = json.loads((config / 'nvim-pack-lock.json').read_text())
    for name, plugin in lock['plugins'].items():
        src = data / opt / name
        if not src.is_dir():
            raise SystemExit(f'BLOCKED: install pinned plugin: {name}')
        rev = sp.check_output(['git', '-C', src, 'rev-parse', 'HEAD'],
                              text=True).strip()
        assert rev == plugin['rev'], f'Unexpected revision for {name}'
        shutil.copytree(src, home / '.local/share' / opt / name)
    return binary


if __name__ == '__main__':
    with tempfile.TemporaryDirectory() as tmp:
        home = Path(tmp)
        binary = prepare_editor(home)
        work = home / 'work'
        work.mkdir()
        draft = work / 'real file.md'
        source = ('# Title\n\n## Next\n\n'
                  'Read [the guide](https://example.org).\nMore prose.\n')
        draft.write_text(source)
        env = dict(HOME=tmp, PATH=os.environ['PATH'], TERM='xterm-256color',
                   GIT_ALLOW_PROTOCOL='file')
        sp.run([binary, '--headless', '--cmd', 'set columns=145 lines=38',
                '-c', 'luafile ' + str(ROOT / 'tests/nvim.lua'), draft.name],
               cwd=work, env=env, check=True, timeout=10)
        assert draft.read_text() == source
        print('ok - Neovim daily profile, real file, Markdown and themes')
