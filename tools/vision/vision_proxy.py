#!/usr/bin/env python3
"""Zero-CUDA-leak subprocess supervisor for dsv41-vision (vision_encoder.py).

Keeps the TCP framing endpoint alive permanently in a ~12 MiB pure-Python parent
(never imports torch or initializes CUDA). Health pings ({"ping": true}) are
answered immediately without starting a GPU child. On the first real image or
video request, spawns vision_encoder.py on a private loopback port and proxies
framed requests/replies. After --idle-unload-s seconds of inactivity with zero
in-flight requests, terminates the child process so the OS reclaims 100% of the
PyTorch + NVIDIA CUDA driver context (~1.2 GiB on GB10).
"""

import argparse
import json
import os
import signal
import socket
import socketserver
import struct
import subprocess
import sys
import threading
import time


def log(*parts):
    print("[vision_proxy]", *parts, flush=True)


def recv_exact(sock, n):
    buf = bytearray()
    while len(buf) < n:
        chunk = sock.recv(n - len(buf))
        if not chunk:
            raise ConnectionError("eof")
        buf.extend(chunk)
    return bytes(buf)


def send_frame(sock, payload: bytes):
    sock.sendall(struct.pack("<I", len(payload)) + payload)


def recv_reply(sock):
    (hdr_len,) = struct.unpack("<I", recv_exact(sock, 4))
    hdr = recv_exact(sock, hdr_len)
    (blob_len,) = struct.unpack("<Q", recv_exact(sock, 8))
    blob = recv_exact(sock, blob_len) if blob_len else b""
    return hdr, blob


class WorkerManager:
    def __init__(self, child_port: int, idle_unload_s: float, child_args: list[str]):
        self.child_port = child_port
        self.idle_unload_s = idle_unload_s
        self.child_args = child_args
        self.lock = threading.Lock()
        self.proc = None
        self.inflight = 0
        self.last_used = 0.0
        self._stop = threading.Event()
        if idle_unload_s > 0:
            threading.Thread(target=self._reaper_loop, daemon=True).start()

    def _ping_child(self, timeout=1.0) -> bool:
        try:
            with socket.create_connection(("127.0.0.1", self.child_port), timeout=timeout) as s:
                s.settimeout(timeout)
                send_frame(s, b'{"ping":true}')
                hdr, _ = recv_reply(s)
                return json.loads(hdr).get("ok") is True
        except Exception:
            return False

    def _kill_locked(self, reason: str):
        p = self.proc
        if p is None:
            return
        self.proc = None
        if p.poll() is None:
            log(f"stopping GPU worker pid={p.pid} ({reason})")
            try:
                p.terminate()
                p.wait(timeout=6.0)
            except subprocess.TimeoutExpired:
                log(f"killing unresponsive GPU worker pid={p.pid}")
                p.kill()
                p.wait(timeout=5.0)
        log("GPU worker stopped; CUDA context freed by OS")

    def _ensure_started_locked(self):
        if self.proc is not None and self.proc.poll() is None:
            return
        self.proc = None
        encoder = os.path.join(os.path.dirname(os.path.abspath(__file__)), "vision_encoder.py")
        cmd = [
            sys.executable, "-u", encoder,
            "--host", "127.0.0.1",
            "--port", str(self.child_port),
            "--idle-unload-s", "0",
            *self.child_args,
        ]
        log(f"spawning GPU worker on 127.0.0.1:{self.child_port}")
        t0 = time.monotonic()
        self.proc = subprocess.Popen(cmd)
        deadline = t0 + 45.0
        while time.monotonic() < deadline:
            if self.proc.poll() is not None:
                rc = self.proc.returncode
                self.proc = None
                raise RuntimeError(f"vision_encoder exited during startup (rc={rc})")
            if self._ping_child(timeout=1.0):
                log(f"GPU worker pid={self.proc.pid} ready in {time.monotonic() - t0:.2f}s")
                return
            time.sleep(0.15)
        self._kill_locked("startup timeout")
        raise RuntimeError("vision_encoder timed out starting")

    def forward(self, raw_req: bytes):
        with self.lock:
            self._ensure_started_locked()
            self.inflight += 1
            self.last_used = time.monotonic()
        try:
            with socket.create_connection(("127.0.0.1", self.child_port), timeout=15.0) as cs:
                cs.settimeout(300.0)
                send_frame(cs, raw_req)
                return recv_reply(cs)
        finally:
            with self.lock:
                self.inflight -= 1
                self.last_used = time.monotonic()

    def _reaper_loop(self):
        while not self._stop.wait(10.0):
            with self.lock:
                if (
                    self.proc is not None
                    and self.inflight == 0
                    and (time.monotonic() - self.last_used) >= self.idle_unload_s
                ):
                    self._kill_locked(f"idle {self.idle_unload_s:.0f}s")

    def shutdown(self):
        self._stop.set()
        with self.lock:
            self._kill_locked("proxy shutdown")


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--host", default="0.0.0.0")
    p.add_argument("--port", type=int, default=18950)
    p.add_argument("--idle-unload-s", type=float, default=60.0)
    args, passthrough = p.parse_known_args()

    child_port = args.port - 1 if args.port >= 65535 else args.port + 1
    mgr = WorkerManager(child_port, args.idle_unload_s, passthrough)

    class Handler(socketserver.BaseRequestHandler):
        def handle(self):
            s = self.request
            while True:
                try:
                    (n,) = struct.unpack("<I", recv_exact(s, 4))
                except ConnectionError:
                    return
                if n > (256 << 20):
                    return
                try:
                    raw = recv_exact(s, n)
                    req = json.loads(raw)
                except Exception:
                    return
                if req == {"ping": True}:
                    pong = b'{"ok":true}'
                    s.sendall(struct.pack("<I", len(pong)) + pong + struct.pack("<Q", 0))
                    continue
                try:
                    hdr, blob = mgr.forward(raw)
                    s.sendall(struct.pack("<I", len(hdr)) + hdr + struct.pack("<Q", len(blob)))
                    if blob:
                        s.sendall(blob)
                except Exception as e:
                    log("forward error:", repr(e))
                    err = json.dumps({"ok": False, "error": f"vision worker error: {e}"}).encode("utf-8")
                    s.sendall(struct.pack("<I", len(err)) + err + struct.pack("<Q", 0))

    class Server(socketserver.ThreadingMixIn, socketserver.TCPServer):
        allow_reuse_address = True
        daemon_threads = True
        request_queue_size = 64

    srv = Server((args.host, args.port), Handler)
    def _sig(_signum, _frame):
        threading.Thread(target=srv.shutdown, daemon=True).start()
    signal.signal(signal.SIGTERM, _sig)
    signal.signal(signal.SIGINT, _sig)
    log(f"listening on {args.host}:{args.port} (idle_unload_s={args.idle_unload_s}, child_port={child_port})")
    try:
        srv.serve_forever()
    finally:
        mgr.shutdown()


if __name__ == "__main__":
    main()
