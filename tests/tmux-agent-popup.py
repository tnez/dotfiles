#!/usr/bin/env python3
"""Exercise real popup keypresses on an isolated server; never call a model."""
import fcntl
import json
import os
from pathlib import Path
import pty
import re
import shlex
import shutil
import struct
import subprocess
import sys
import tempfile
import termios
import threading
import time

ROOT = Path(__file__).resolve().parent.parent
for tool in ('tmux', 'stow', 'bash'):
    if not shutil.which(tool):
        raise SystemExit(f'BLOCKED: {tool} is unavailable')


def wait_for(predicate, description):
    deadline = time.monotonic() + 10
    while time.monotonic() < deadline:
        if predicate():
            return
        time.sleep(0.03)
    raise AssertionError(description)


def background_at(output, label):
    """Read the background SGR at a contiguous label in the tmux PTY output."""
    position = output.rfind(label)
    assert position >= 0, f'{label!r} was not rendered'
    background = 'default'
    for match in re.finditer(rb'\x1b\[([0-9;]*)m', output[:position]):
        codes = [int(code or b'0') for code in match[1].split(b';')]
        index = 0
        while index < len(codes):
            code = codes[index]
            if code in (38, 48) and index + 1 < len(codes):
                size = 3 if codes[index + 1] == 5 else 5
                if code == 48:
                    background = tuple(codes[index:index + size])
                index += size
                continue
            if code in (0, 49):
                background = 'default'
            elif 40 <= code <= 47 or 100 <= code <= 107:
                background = code
            index += 1
    return background


with tempfile.TemporaryDirectory(prefix='agent-popup-') as directory:
    temp = Path(directory)
    home = temp / "home with 'quotes; $dollars"
    home.mkdir()
    custom_xdg = os.environ.get('TMUX_TEST_XDG') == '1'
    config_home = home / ('custom config' if custom_xdg else '.config')
    config = config_home / 'tmux'
    config.mkdir(parents=True)
    user_config = config / 'tmux.conf'
    user_config.write_text('unmanaged config\n')
    unrelated = config / 'local.conf'
    unrelated.write_text('machine-owned\n')
    helper = config / 'agent-popup'
    helper.write_text('unmanaged helper\n')
    env = {k: v for k, v in os.environ.items()
           if k not in ('TMUX', 'TMUX_PANE', 'XDG_CONFIG_HOME', 'ZDOTDIR',
                        'XDG_STATE_HOME', 'PI_CODING_AGENT_DIR')}
    env.update(HOME=str(home), SHELL='/bin/sh', TERM='xterm-256color',
               TMUX_TMPDIR=str(temp))
    if custom_xdg:
        env['XDG_CONFIG_HOME'] = str(config_home)
    elif os.environ.get('TMUX_TEST_XDG') == 'empty':
        env['XDG_CONFIG_HOME'] = ''

    def stow(action, success=True):
        args = ([shutil.which('stow'),
                 '--dir=' + str(ROOT / 'tmux/dot-config'),
                 '--target=' + str(config)] if custom_xdg else
                [shutil.which('stow'), '--dir=' + str(ROOT),
                 '--target=' + str(home), '--dotfiles',
                 '--ignore=^AGENT[.]md$'])
        result = subprocess.run(args + [action, 'tmux'], env=env,
                                capture_output=True, text=True, timeout=15)
        assert (result.returncode == 0) == success, result.stderr

    stow('--stow', success=False)
    assert helper.read_text() == 'unmanaged helper\n'
    assert user_config.read_text() == 'unmanaged config\n'
    helper.unlink()
    stow('--stow', success=False)
    assert user_config.read_text() == 'unmanaged config\n'
    user_config.unlink()
    stow('--stow')
    stow('--restow')
    assert helper.resolve() == ROOT / 'tmux/dot-config/tmux/agent-popup'
    assert user_config.resolve() == ROOT / 'tmux/dot-config/tmux/tmux.conf'
    assert not (home / '.tmux.conf').exists()
    assert unrelated.read_text() == 'machine-owned\n'
    print('ok - Stow conflict, initial stow, restow and exact helper targets')

    bin_dir = home / 'bin'
    bin_dir.mkdir()
    for tool in ('tmux', 'bash', 'cksum', 'mkdir', 'env', 'uname',
                 'sleep', 'perl', 'dirname'):
        executable = shutil.which(tool)
        if not executable:
            raise SystemExit(f'BLOCKED: {tool} is unavailable')
        (bin_dir / tool).symlink_to(executable)
    # A fake Pi records its process, arguments and inputs. It does not simulate
    # Pi internals: /new below proves input forwarding, not Pi's implementation.
    fake = bin_dir / 'pi'
    fake.write_text(f'''#!{shutil.which('python3')}
import json
import os
from pathlib import Path
import sys
import time
home = Path.home()
with (home / 'launches.jsonl').open('a') as file:
    file.write(json.dumps(dict(pid=os.getpid(), cwd=os.getcwd(),
                               args=sys.argv[1:])) + '\\n')
sys.stderr = (home / 'fake-stderr').open('a', buffering=1)
print('FAKE PI READY', flush=True)
for line in sys.stdin:
    text = line.rstrip('\\n')
    if text == 'work':
        time.sleep(0.3)
    with (home / 'inputs.jsonl').open('a') as file:
        file.write(json.dumps(text) + '\\n')
    print('REPLY ' + text, flush=True)
    if text == 'quit':
        break
''')
    fake.chmod(0o755)
    # No system Pi fallback, even on hosts that install Pi into /usr/bin.
    env['PATH'] = str(bin_dir)
    socket = str(temp / f'tmux-{os.getuid()}' / 'default')
    target = 'SCOUT'
    startup = [str(helper), '--startup']
    if sys.platform == 'darwin':
        # Reproduce Ghostty's macOS shell wrapper without opening the app.
        (home / '.zprofile').write_text(
            f'export PATH={shlex.quote(str(bin_dir))}\n')
        ghostty = ROOT / 'ghostty/dot-config/ghostty/config'
        command, = [line.partition('shell:')[2]
                    for line in ghostty.read_text().splitlines()
                    if line.startswith('initial-command = shell:')]
        startup = ['/bin/bash', '--noprofile', '--norc', '-c',
                   f'exec -l {command}']
    clients = []
    helpers = []
    terminal_output = bytearray()

    def tmux(*args):
        return subprocess.check_output(
            [str(bin_dir / 'tmux'), '-S', socket, *args], env=env,
            text=True, timeout=5).strip()

    def records(name):
        path = home / name
        return [json.loads(line) for line in path.read_text().splitlines()] \
            if path.exists() else []

    def attached():
        return tmux('list-clients', '-t', target, '-F', '#{client_name}')

    def popup_sizes():
        return sorted(tmux('list-clients', '-t', target, '-F',
                           '#{client_width}x#{client_height}').splitlines())

    def attach(session, width=160, command=None):
        master, slave = pty.openpty()
        fcntl.ioctl(slave, termios.TIOCSWINSZ,
                    struct.pack('HHHH', 40, width, 0, 0))
        if command is None:
            command = [str(bin_dir / 'tmux'), '-S', socket, 'attach',
                       '-t', session]
        process = subprocess.Popen(command, env=env, stdin=slave,
                                   stdout=slave, stderr=slave)
        clients.append((process, master, slave))

        def drain():
            try:
                while chunk := os.read(master, 65536):
                    terminal_output.extend(chunk)
                    del terminal_output[:-32768]
            except OSError:
                pass

        threading.Thread(target=drain, daemon=True).start()
        tty = os.ttyname(slave)

        def client_ready():
            result = subprocess.run(
                [str(bin_dir / 'tmux'), '-S', socket, 'list-clients', '-F',
                 '#{client_name}|#{session_name}'], env=env,
                capture_output=True, text=True, timeout=5)
            return f'{tty}|{session}' in result.stdout.splitlines()

        wait_for(client_ready, f'outer client attaches to {session}')
        return master, tty

    def press(master, text):
        os.write(master, text)

    try:
        # No -f or existing server: Ghostty's launcher ensures HOME and SCOUT.
        _, home_client = attach('HOME', command=startup)
        wait_for(lambda: len(records('launches.jsonl')) == 1,
                 'startup warms Pi')
        assert tmux('list-sessions', '-F', '#{session_name}') == 'HOME\nSCOUT'
        assert not attached()  # Starting Ghostty does not show the popup.
        assert tmux('display-message', '-p', '-t', 'HOME:',
                    '#{pane_current_path}') == str(home.resolve())
        assert not tmux('show-options', '-qv', '-t', target,
                        '@dotfiles-agent-origin')
        home_identity = tmux('display-message', '-p', '-t', 'HOME:',
                             '#{session_id}|#{pane_id}|#{pane_pid}')
        _, second_home_client = attach('HOME', command=startup)
        assert tmux('display-message', '-p', '-t', 'HOME:',
                    '#{session_id}|#{pane_id}|#{pane_pid}') == home_identity
        assert len(records('launches.jsonl')) == 1
        for tty in (home_client, second_home_client):
            tmux('detach-client', '-t', tty)
        print('ok - startup attaches HOME and warms one SCOUT; '
              'reopening reuses both without opening a popup')

        project = home / 'project with spaces; $(touch SHOULD-NOT-EXIST)'
        project.mkdir()
        pane = tmux('new-session', '-d', '-P',
                    '-F', '#{pane_id}', '-s', 'first', '-c', str(project),
                    'sleep', '120')
        tmux('set-option', '-g', 'default-shell', '/bin/sh')
        tmux('set-option', '-g', 'detach-on-destroy', 'off')
        tmux('set-window-option', '-g', 'remain-on-exit', 'on')
        tmux('set-environment', '-g', 'PATH', env['PATH'])
        assert tmux('show-options', '-gqv', 'prefix') == 'C-Space'
        assert str(user_config) in tmux('display-message', '-p',
                                       '#{config_files}')
        tmux('source-file', str(user_config))
        master, client = attach('first')
        before = tmux('display-message', '-p', '#{pid}|#{pane_id}')
        tmux('set-option', '-g', 'prefix', 'C-z')
        press(master, b'\x02q')
        wait_for(lambda: tmux('show-options', '-gqv', 'prefix') == 'C-Space',
                 'prefix q reloads the discovered XDG config')
        assert tmux('display-message', '-p', '#{pid}|#{pane_id}') == before
        assert tmux('list-sessions', '-F', '#{session_name}') == \
            'HOME\nSCOUT\nfirst'
        assert len(records('launches.jsonl')) == 1
        print('ok - native XDG discovery and real reload preserve the pane')
        # Scout must not inherit host popup backgrounds or change their values.
        popup_styles = {
            'popup-style': 'bg=colour201,fg=colour15',
            'popup-border-style': 'bg=colour196,fg=colour15',
        }
        for option, value in popup_styles.items():
            tmux('set-option', '-g', option, value)
        press(master, b'\x02a')
        wait_for(lambda: attached(), 'prefix a shows the prewarmed Pi')
        assert len(records('launches.jsonl')) == 1
        title = b'Scout | prefix+a: hide | /new: reset'
        wait_for(lambda: title in terminal_output,
                 'Scout popup title is rendered')
        wait_for(lambda: b'FAKE PI READY' in terminal_output,
                 'Pi content is rendered through the nested client')
        output = bytes(terminal_output)
        for label in (title, b'FAKE PI READY'):
            background = background_at(output, label)
            assert background == 'default', (label, background)
        for option, value in popup_styles.items():
            assert tmux('show-options', '-gqv', option) == value
        print('ok - popup body and border use the terminal default background; '
              'global popup styles are preserved')
        launch = records('launches.jsonl')[0]
        agent_pane = tmux('display-message', '-p', '-t', target, '#{pane_id}')
        agent_identity = tmux('display-message', '-p', '-t', target,
                              '#{pid}|#{session_id}|#{pane_id}|#{pane_pid}')
        origin = tmux('show-options', '-qv', '-t', target,
                      '@dotfiles-agent-origin')
        assert f'Pane: {pane}' in origin and str(project) in origin
        assert f'Client: {client}' in origin
        assert launch['cwd'] == str(home.resolve())
        args = launch['args']
        assert args[0:2] == ['--continue', '--session-dir']
        assert '/tmux-agent/' in args[2]
        assert args[3] == '--append-system-prompt'
        assert "'=SCOUT' @dotfiles-agent-origin" in args[4]
        assert len(args) == 5  # No initial user turn or forced model/trust.
        assert tmux('show-options', '-v', '-t', target, 'status') == 'off'
        assert tmux('show-options', '-v', '-t', target,
                    'detach-on-destroy') == 'on'
        assert tmux('show-options', '-gqv', 'detach-on-destroy') == 'off'

        # A partial line belongs to Pi's terminal, not the popup client.
        press(master, b'unsent draft')
        press(master, b'\x02a')
        wait_for(lambda: not attached(), 'same binding hides popup')
        assert f'{client}|first' in tmux(
            'list-clients', '-F', '#{client_name}|#{session_name}')
        assert tmux('display-message', '-p', '-t', 'first:',
                    '#{pane_id}') == pane
        tmux('set-option', '-g', 'prefix', 'C-z')
        press(master, b'\x02q')
        wait_for(lambda: tmux('show-options', '-gqv', 'prefix') == 'C-Space',
                 'reload completes while concierge is hidden')
        assert tmux('display-message', '-p', '-t', target,
                    '#{pid}|#{session_id}|#{pane_id}|#{pane_pid}') \
            == agent_identity
        assert len(records('launches.jsonl')) == 1
        press(master, b'\x00a')  # Primary Ctrl-Space prefix works too.
        wait_for(lambda: attached(), 'primary prefix reopens popup')
        press(master, b'\r')
        wait_for(lambda: 'unsent draft' in records('inputs.jsonl'),
                 'draft survives hide and reopen')

        press(master, b'work\r\x02a')
        wait_for(lambda: not attached(), 'hide while agent is working')
        wait_for(lambda: 'work' in records('inputs.jsonl'),
                 'work completes while hidden')
        assert len(records('launches.jsonl')) == 1
        print('ok - both prefixes toggle; '
              'process, draft and work survive hiding')

        other_pane = tmux('new-session', '-d', '-P', '-F', '#{pane_id}',
                          '-s', 'second', '-c', str(home), 'sleep', '120')
        tmux('switch-client', '-c', client, '-t', 'second')
        press(master, b'\x02a')
        wait_for(lambda: attached(), 'summon from another session')
        origin = tmux('show-options', '-qv', '-t', target,
                      '@dotfiles-agent-origin')
        assert f'Pane: {other_pane}' in origin and 'Session: second ' in origin
        subprocess.run([str(helper), '--warm', socket], env=env, check=True,
                       timeout=5)
        assert tmux('show-options', '-qv', '-t', target,
                    '@dotfiles-agent-origin') == origin
        assert tmux('display-message', '-p', '-t', target,
                    '#{pane_id}') == agent_pane
        assert len(records('launches.jsonl')) == 1
        press(master, b'/new\r')
        wait_for(lambda: '/new' in records('inputs.jsonl'),
                 '/new reaches Pi without interception')
        print('ok - shared across sessions; '
              'fresh origin and /new input forwarding')

        other_master, other_client = attach('first', width=100)
        press(other_master, b'\x02a')
        wait_for(lambda: len(attached().splitlines()) == 2,
                 'second outer client opens the same Pi session')
        # Each popup uses its own outer client dimensions. Borders take two
        # cells: 120x34 on the wide client, 85x34 on the narrow one.
        sizes = popup_sizes()
        assert sizes == ['118x32', '83x32'], sizes
        print('ok - popup width caps at 120, scales on narrow clients; '
              'height stays at 85%')
        assert len(records('launches.jsonl')) == 1
        origin = tmux('show-options', '-qv', '-t', target,
                      '@dotfiles-agent-origin')
        assert f'Client: {other_client}' in origin
        press(other_master, b'\x02a')
        wait_for(lambda: len(attached().splitlines()) == 1,
                 'hide detaches only the invoking popup client')
        press(master, b'\x02a')
        wait_for(lambda: not attached(), 'first popup also hides')
        print('ok - multiple clients share one process; latest summon wins')

        # Explicit exit recreates Pi using the same dedicated history, without
        # depending on the host's remain-on-exit setting.
        press(master, b'\x02a')
        wait_for(lambda: attached(), 'reopen before explicit agent exit')
        press(master, b'quit\r')
        wait_for(lambda: target not in tmux(
            'list-sessions', '-F', '#{session_name}').splitlines(),
            'agent exit removes the owned session')
        wait_for(lambda: len(tmux('list-clients').splitlines()) == 2,
                 'agent exit detaches the popup instead of switching sessions')
        press(master, b'\x02a')
        wait_for(lambda: len(records('launches.jsonl')) == 2,
                 'explicit exit can relaunch Pi')
        wait_for(lambda: attached(), 'new popup attaches after exit')
        assert records('launches.jsonl')[1]['args'][2] == args[2]
        press(master, b'\x02a')
        wait_for(lambda: not attached(), 'relaunched popup hides')
        print('ok - explicit exit relaunches '
              'with the same continuation directory')

        # Direct worktree execution must not depend on an installed home link.
        tmux('kill-session', '-t', target)
        helper.unlink()
        direct = subprocess.Popen([
            str(ROOT / 'tmux/dot-config/tmux/agent-popup'),
            socket, client, other_pane,
        ], env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        helpers.append(direct)
        wait_for(lambda: len(records('launches.jsonl')) == 3,
                 'direct helper launches without a home link')
        wait_for(lambda: attached(), 'direct helper opens the same popup')
        press(master, b'\x02a')
        wait_for(lambda: not attached(), 'direct helper popup hides')
        _, stderr = direct.communicate(timeout=5)
        assert direct.returncode == 0, stderr
        stow('--restow')
        print('ok - direct helper execution needs no home-directory link')

        # A live legacy session keeps both its name and its running process.
        tmux('kill-session', '-t', target)
        legacy = 'dotfiles-agent'
        legacy_pane = tmux('new-session', '-d', '-P', '-F', '#{pane_id}',
                           '-s', legacy, 'sleep', '120')
        tmux('set-option', '-t', legacy, '@dotfiles-agent-popup', '1')
        legacy_pid = tmux('display-message', '-p', '-t', legacy_pane,
                          '#{pane_pid}')
        subprocess.run([str(helper), '--warm', socket], env=env, check=True,
                       timeout=5)
        press(master, b'\x02a')
        wait_for(lambda: tmux('list-clients', '-t', legacy),
                 'summon attaches to the owned legacy session')
        assert tmux('display-message', '-p', '-t', legacy,
                    '#{pane_id}|#{pane_pid}') == f'{legacy_pane}|{legacy_pid}'
        assert target not in tmux('list-sessions', '-F',
                                  '#{session_name}').splitlines()
        assert len(records('launches.jsonl')) == 3
        press(master, b'\x02a')
        wait_for(lambda: not tmux('list-clients', '-t', legacy),
                 'legacy popup hides normally')
        tmux('kill-session', '-t', legacy)
        press(master, b'\x02a')
        wait_for(lambda: len(records('launches.jsonl')) == 4,
                 'the next launch after legacy exit uses SCOUT')
        wait_for(lambda: attached(), 'new-name Scout attaches')
        assert records('launches.jsonl')[3]['args'][2] == args[2]
        press(master, b'\x02a')
        wait_for(lambda: not attached(), 'new-name Scout hides')
        print('ok - owned legacy session survives upgrade; '
              'next launch uses SCOUT and the same history')

        # A reserved-name collision must not adopt/modify another session.
        tmux('kill-session', '-t', target)
        collision = tmux('new-session', '-d', '-P', '-F', '#{pane_id}',
                         '-s', target, 'sleep', '120')
        result = subprocess.run([str(helper), socket, client, other_pane],
                                env=env, capture_output=True, text=True,
                                timeout=5)
        assert result.returncode == 1 and 'not ours' in result.stderr
        assert tmux('display-message', '-p', '-t', target,
                    '#{pane_id}') == collision
        assert not tmux('show-options', '-qv', '-t', target,
                        '@dotfiles-agent-popup')
        tmux('kill-session', '-t', target)
        result = subprocess.run([str(helper), socket, client, '%999999'],
                                env=env, capture_output=True, text=True,
                                timeout=5)
        assert result.returncode == 1 and 'origin pane' in result.stderr
        fake.unlink()
        result = subprocess.run([str(helper), socket, client, other_pane],
                                env=env, capture_output=True, text=True,
                                timeout=5)
        assert result.returncode == 1 and 'pi is unavailable' in result.stderr
        _, home_client = attach('HOME', command=startup)
        assert tmux('display-message', '-p', '-t', 'HOME:',
                    '#{session_id}|#{pane_id}|#{pane_pid}') == home_identity
        tmux('detach-client', '-t', home_client)
        assert tmux('list-sessions', '-F', '#{session_name}') == \
            'HOME\nfirst\nsecond'
        # Failure must release the creation lock.
        tmux('wait-for', '-L', 'dotfiles-agent-popup')
        tmux('wait-for', '-U', 'dotfiles-agent-popup')
        assert not (home / 'SHOULD-NOT-EXIST').exists()
        print('ok - collision, stale-origin and missing-Pi '
              'failures preserve state')
    except Exception:
        print('Synthetic terminal output:',
              repr(terminal_output[-4096:].decode(errors='replace')))
        if (home / 'fake-stderr').exists():
            print('Fake stderr:', (home / 'fake-stderr').read_text())
        raise
    finally:
        subprocess.run([str(bin_dir / 'tmux'), '-S', socket, 'kill-server'],
                       env=env, stdout=subprocess.DEVNULL,
                       stderr=subprocess.DEVNULL)
        for process in helpers:
            process.wait(timeout=5)
        for process, master, slave in clients:
            process.wait(timeout=5)
            os.close(slave)
            os.close(master)

    stow('--delete')
    assert not helper.exists() and not helper.is_symlink()
    assert not user_config.exists() and not user_config.is_symlink()
    assert not (home / '.tmux.conf').is_symlink()
    assert unrelated.read_text() == 'machine-owned\n'
    assert (home / 'launches.jsonl').exists()
    print('ok - unstow preserves unrelated config and machine-owned state')
