#!/usr/bin/env python3
"""Drive an OpenWrt VM over its QEMU serial unix socket.
Usage: serial.py <sock> wait-boot [timeout]
       serial.py <sock> run '<shell command>' [timeout]
Each command's output is framed by unique markers; exit status is returned."""
import socket, sys, time, uuid, re

def conn(path):
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM); s.connect(path); s.settimeout(0.5); return s

def read_until(s, pat, timeout):
    buf, end = b"", time.time() + timeout
    while time.time() < end:
        try:
            d = s.recv(65536)
            if d: buf += d
        except socket.timeout:
            pass
        m = re.search(pat, buf, re.S)
        if m: return buf, m
    raise TimeoutError(buf.decode(errors="replace")[-2000:])

def main():
    path, cmd = sys.argv[1], sys.argv[2]
    s = conn(path)
    if cmd == "wait-boot":
        t = float(sys.argv[3]) if len(sys.argv) > 3 else 300
        end = time.time() + t
        while time.time() < end:
            s.sendall(b"\r")
            try:
                read_until(s, rb"root@[^:]+:[^#]*# ", 5); print("BOOTED"); return 0
            except TimeoutError:
                pass
        print("TIMEOUT"); return 1
    if cmd == "run":
        sh, t = sys.argv[3], float(sys.argv[4]) if len(sys.argv) > 4 else 60
        tag = uuid.uuid4().hex[:8]
        s.sendall(b"\r"); time.sleep(0.3)
        try: s.recv(65536)
        except socket.timeout: pass
        line = f"echo B{tag}; ( {sh} ) 2>&1; echo E{tag} $?\r"
        s.sendall(line.encode())
        # Output may be empty, so the body between the markers is optional.
        buf, m = read_until(s, rf"\nB{tag}\r?\n(.*?)\r?\n?E{tag} (\d+)".encode(), t)
        out = m.group(1).decode(errors="replace").replace("\r", "")
        if out: sys.stdout.write(out.rstrip("\n") + "\n")
        return int(m.group(2))
    if cmd == "push":
        # push <local file> <remote path>: send line by line via a quoted heredoc
        src, dst = sys.argv[3], sys.argv[4]
        s.sendall(b"\x03\r"); time.sleep(0.5)
        s.sendall(f"cat > {dst} <<'OMU_EOF'\r".encode()); time.sleep(0.2)
        for line in open(src).read().splitlines():
            s.sendall(line.encode() + b"\r"); time.sleep(0.05)
        s.sendall(b"OMU_EOF\r"); time.sleep(0.5)
        tag = uuid.uuid4().hex[:8]
        s.sendall(f"echo B{tag}; md5sum {dst}; echo E{tag} $?\r".encode())
        buf, m = read_until(s, rf"\nB{tag}\r?\n(.*)\nE{tag} (\d+)".encode(), 20)
        print(m.group(1).decode(errors="replace").strip()); return int(m.group(2))
    return 2

sys.exit(main())
