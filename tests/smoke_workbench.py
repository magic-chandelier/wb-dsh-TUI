#!/usr/bin/env python3
"""Mouse-launch and TTY handoff regression for the dsh-TUI Workbench app."""
import fcntl
import os
import pty
import select
import shutil
import struct
import tempfile
import termios
import time
import sys
import json
import hashlib

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
WB = os.path.abspath(sys.argv[1])
PLUGIN_SOURCE = os.path.join(ROOT, "plugin")


def read_until(fd, data, needle, timeout=7):
    end = time.time() + timeout
    while time.time() < end and needle not in data:
        ready, _, _ = select.select([fd], [], [], 0.12)
        if ready:
            try:
                data.extend(os.read(fd, 65536))
            except OSError:
                break
    if needle not in data:
        raise SystemExit(f"missing {needle!r}\n{bytes(data[-7000:])!r}")


def mouse(fd, x, y):
    os.write(fd, f"\x1b[<0;{x};{y}M".encode())


with tempfile.TemporaryDirectory(prefix="wb-dsh-tui-smoke-") as tmp:
    home = os.path.join(tmp, "home")
    workspace = os.path.join(tmp, "workspace")
    runtime_bin = os.path.join(home, ".local", "share", "workbench", "dsh-tui-runtime", "node_modules", ".bin")
    plugin_dest = os.path.join(home, ".local", "share", "workbench", "plugins", "dsh-tui")
    os.makedirs(os.path.join(home, ".config", "workbench"), exist_ok=True)
    os.makedirs(workspace, exist_ok=True)
    os.makedirs(runtime_bin, exist_ok=True)
    with open(os.path.join(home, ".config", "workbench", "config"), "w", encoding="utf-8") as f:
        f.write("language=en\nlinux_profile=generic\n")
    shutil.copytree(PLUGIN_SOURCE, plugin_dest)

    fake_tui = os.path.join(runtime_bin, "dsh-tui")
    with open(fake_tui, "w", encoding="utf-8") as f:
        f.write(r'''#!/usr/bin/env python3
import os, sys, termios
if not (os.isatty(0) and os.isatty(1)):
    raise SystemExit(20)
if os.tcgetpgrp(0) != os.getpgrp():
    raise SystemExit(21)
if os.getcwd() != os.environ.get("EXPECT_WORKSPACE"):
    raise SystemExit(22)
old = termios.tcgetattr(0)
raw = termios.tcgetattr(0)
raw[3] &= ~(termios.ICANON | termios.ECHO)
raw[6][termios.VMIN] = 1
raw[6][termios.VTIME] = 0
termios.tcsetattr(0, termios.TCSAFLUSH, raw)
try:
    print("DSH-TUI-FAKE-READY", flush=True)
    key = os.read(0, 1)
finally:
    termios.tcsetattr(0, termios.TCSAFLUSH, old)
if key != b"q":
    raise SystemExit(23)
''')
    os.chmod(fake_tui, 0o755)

    # Relocate the entire Workbench data directory, as on a separate data disk.
    alias = os.path.join(home, ".local", "share", "workbench")
    target = os.path.join(tmp, "data", "workbench")
    os.makedirs(os.path.dirname(target))
    os.rename(alias, target)
    os.symlink(target, alias)

    # Mock package layout and manifest/lock verification; no upstream code or network.
    runtime = os.path.dirname(os.path.dirname(runtime_bin))
    manifest = json.load(open(os.path.join(PLUGIN_SOURCE, 'runtime', 'package.json')))
    packages = {'': {'dependencies': manifest['dependencies']}}
    for name, version in manifest['dependencies'].items():
        cmd = name.split('/')[-1]
        package = os.path.join(runtime, 'node_modules', name)
        os.makedirs(package, exist_ok=True)
        executable = os.path.join(package, 'cli')
        if cmd == 'dsh-tui':
            os.rename(fake_tui, executable)
        else:
            with open(executable, 'w') as f:
                f.write('#!/bin/sh\nexit 0\n')
            os.chmod(executable, 0o755)
        os.symlink(os.path.relpath(executable, runtime_bin), os.path.join(runtime_bin, cmd))
        with open(os.path.join(package, 'package.json'), 'w') as f:
            json.dump({'name':name, 'version':version,'bin':{cmd:'cli'}},f)
        packages['node_modules/'+name]={'version':version,'resolved':'https://registry.npmjs.org/'+name+'/-/pkg.tgz','integrity':'sha512-'+('A'*86)+'=='}
    with open(os.path.join(runtime,'package.json'),'w') as f:
        json.dump({'name':'workbench-dsh-tui-runtime','version':manifest.get('version','1.0.6'),'dependencies':manifest['dependencies']},f)
    lock = json.dumps({'lockfileVersion':3,'packages':packages}).encode()
    with open(os.path.join(runtime,'package-lock.json'),'wb') as f: f.write(lock)
    with open(os.path.join(runtime,'.workbench-lock-sha256'),'w') as f: f.write(hashlib.sha256(lock).hexdigest()+'\n')
    # Test host has Node 22; fake only the engine version predicate and run the real verifier.
    shimdir = os.path.join(tmp,'shim'); os.makedirs(shimdir)
    fake_node = os.path.join(shimdir,'node')
    real_node = shutil.which('node')
    with open(fake_node,'w') as f: f.write('#!/bin/sh\n[ "${1-}" = "-e" ] && exit 0\nexec "'+real_node+'" "$@"\n')
    os.chmod(fake_node,0o755)

    pid, fd = pty.fork()
    if pid == 0:
        os.chdir(workspace)
        env = os.environ.copy()
        env.update(
            HOME=home,
            LANG="C",
            LC_ALL="C",
            TERM="xterm-256color",
            XDG_DATA_HOME=os.path.join(home,".local","share"),
            PATH=shimdir+os.pathsep+env["PATH"],
            EXPECT_WORKSPACE=workspace,
        )
        os.execve(WB, [WB], env)

    fcntl.ioctl(fd, termios.TIOCSWINSZ, struct.pack("HHHH", 38, 118, 0, 0))
    data = bytearray()
    try:
        read_until(fd, data, b"Desktop")
        # Applications is the third desktop row when an app plugin is installed.
        mouse(fd, 10, 8)
        data.clear()
        read_until(fd, data, b"Workbench", timeout=5)
        read_until(fd, data, b"dsh-TUI AI Assistant")
        # Click the first application. Workbench should hand the TTY to the app.
        mouse(fd, 10, 5)
        data.clear()
        read_until(fd, data, b"DSH-TUI-FAKE-READY", timeout=5)
        os.write(fd, b"q")
        data.clear()
        read_until(fd, data, b"Applications", timeout=5)
        # The app exited cleanly and Workbench reclaimed the terminal.
        os.write(fd, b"q")
        data.clear()
        read_until(fd, data, b"Desktop", timeout=5)
        os.write(fd, b"q")
        end = time.time() + 5
        while time.time() < end:
            got, status = os.waitpid(pid, os.WNOHANG)
            if got == pid:
                if not os.WIFEXITED(status) or os.WEXITSTATUS(status) != 0:
                    raise SystemExit(f"Workbench exited abnormally: {status}")
                break
            time.sleep(0.05)
        else:
            raise SystemExit("Workbench did not exit after dsh-TUI mouse-launch smoke test")
    finally:
        try:
            os.close(fd)
        except OSError:
            pass

print("DSH-TUI WORKBENCH MOUSE + TTY HANDOFF PASS")
