"""Exercise client.key on a private Rex server with real Neovim splits."""
import json
import os
from pathlib import Path
import subprocess as sp
import tempfile
import time

from nvim import ROOT, prepare_editor


def wait(predicate, description):
    deadline = time.monotonic() + 5
    while time.monotonic() < deadline:
        if predicate():
            return
        time.sleep(0.05)
    raise AssertionError(description)


with tempfile.TemporaryDirectory(dir='/tmp', prefix='rex-nav-') as tmp:
    home = Path(tmp)
    sock = str(home / 'rex.sock')
    env = dict(PATH=os.environ['PATH'], HOME=tmp, SHELL='/bin/sh',
               TERM='xterm-256color', REX_SERVER=sock)
    binary = prepare_editor(home)

    def rex(*args):
        return sp.check_output(['rex', '--autostart=false', '-S', sock, *args],
                               env=env, text=True, timeout=8).strip()

    server = sp.Popen(['rex', 'server', 'run', '--listen', sock,
                       '--log-level', 'warn', '--state-dir', tmp,
                       '--restore=false', '--config',
                       ROOT / 'rex/dot-config/rex/init.lua'], env=env)
    try:
        wait(lambda: Path(sock).is_socket(), 'fixture server startup')
        assert json.loads(rex('api', 'call', 'server.status'))['pid'] == server.pid
        bindings = json.loads(rex('keymap', '--json'))['bindings']

        def leader(key):
            return next(b.get('action') for b in bindings
                        if b['keys'] == ['ctrl+space', key])

        assert leader(',') == 'client.palette.toggle'
        assert leader('space') == 'session.switch'
        assert leader('s') == 'session.switch'
        assert leader('ctrl+space') == 'pane.send_key'
        print('ok - Rex palette and session picker sequences')

        for layout, split, forward, back in [('vsplit', 'right', 'l', 'h'),
                                             ('split', 'below', 'j', 'k')]:
            rpc = str(home / layout)
            sid = rex('new', '--shell=none', '--env', 'REX_SERVER=' + sock,
                      '--', binary, '-i', 'NONE',
                      '--listen', rpc, '-c', layout, '-c', 'wincmd ' + back)

            def focused():
                view = json.loads(rex('api', 'call', '-s', sid, 'session.view'))
                return view['windows'][0]['focused_block_id']

            def win():
                if not Path(rpc).is_socket():
                    return ''
                return sp.check_output([binary, '--server', rpc, '--remote-expr',
                                        'winnr()'], env=env, text=True, timeout=3).strip()

            def key(letter):
                event = dict(key='key_' + letter, mods='ctrl', consumed_mods='',
                             text='', unshifted_codepoint=ord(letter),
                             composing=False, action='press')
                return json.loads(rex('api', 'call', '-s', sid, 'client.key',
                                      json.dumps({'key': event})))['handled']

            editor = focused()
            rex('split', '-s', sid, '--split', split, '--focus=false',
                '--shell=none', '--', '/bin/sh', '-i')
            wait(lambda: win() == '1', 'Neovim startup')
            assert not key(forward)
            wait(lambda: win() == '2' and focused() == editor, 'internal split')
            assert not key(forward)
            wait(lambda: focused() != editor, 'Neovim edge to Rex')
            assert key(back)
            wait(lambda: focused() == editor, 'Rex to Neovim')
            assert not key(back)
            wait(lambda: win() == '1', 'back to first editor split')
            print('ok - Ctrl-' + forward + '/' + back + ' across editor and Rex')
    finally:
        server.terminate()
        server.wait(timeout=8)
