#!/usr/bin/env python3
"""Warm Resident Dart Analysis Server Daemon (`dart language-server --protocol=analyzer`).

Turns repeated 20-66s cold `flutter analyze` runs during local & AI-agent development
into ~80-350ms incremental checks by keeping Dart's official Analysis Server warm in RAM
over a per-repo Unix domain socket (`build/.analyze_daemon.sock`).

- Automatically falls back to `flutter analyze --no-pub --fatal-infos --fatal-warnings`
  in 1-shot CI containers (`CI=true`) or if the daemon encounters any RPC error.
- Automatically shuts down after 30 minutes of inactivity so zero orphan processes leak.

Usage:
  python3 tool/analyze_daemon.py check [optional_scoped_files...]
  python3 tool/analyze_daemon.py status
  python3 tool/analyze_daemon.py stop
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import shutil
import signal
import socket
import subprocess
import sys
import threading
import time
from pathlib import Path

IDLE_TIMEOUT_SEC = 1800  # 30 minutes
EXCLUDED_SUBSTRINGS = ("/.dart_tool/", "/build/", "/ios/Pods/", "/test/.test_bundles/", "/packages/")


def _socket_paths(repo_root: Path) -> tuple[Path, Path]:
    # Linux sun_path max length is 108 bytes — place socket in /tmp keyed by repo hash!
    digest = hashlib.sha1(str(repo_root.resolve()).encode("utf-8")).hexdigest()[:12]
    sock_path = Path(f"/tmp/dart_analyze_daemon_{digest}.sock")
    pid_path = Path(f"/tmp/dart_analyze_daemon_{digest}.pid")
    return sock_path, pid_path


def _fallback_flutter_analyze(repo_root: Path, files: list[str]) -> int:
    cmd = ["flutter", "analyze"]
    pkg_cfg = repo_root / ".dart_tool" / "package_config.json"
    pubspec = repo_root / "pubspec.yaml"
    if pkg_cfg.exists() and pubspec.exists() and pkg_cfg.stat().st_mtime >= pubspec.stat().st_mtime:
        cmd.append("--no-pub")
    cmd.extend(["--fatal-infos", "--fatal-warnings", *files])
    return subprocess.run(cmd, cwd=repo_root).returncode


def _scan_dart_mtimes(repo_root: Path) -> dict[str, tuple[int, int]]:
    snap: dict[str, tuple[int, int]] = {}
    for sub in ("lib", "test", "tool", "integration_test"):
        base = repo_root / sub
        if not base.exists():
            continue
        for p in base.rglob("*.dart"):
            ap = str(p.resolve())
            if "/.test_bundles/" in ap or "/build/" in ap or "/.dart_tool/" in ap:
                continue
            try:
                st = p.stat()
                snap[ap] = (st.st_mtime_ns, st.st_size)
            except OSError:
                continue
    return snap


class AnalyzerDaemonServer:
    def __init__(self, repo_root: Path, sock_path: Path, pid_path: Path) -> None:
        self.repo_root = repo_root.resolve()
        self.sock_path = sock_path
        self.pid_path = pid_path
        self.cond = threading.Condition()
        self.errors_by_file: dict[str, list[dict]] = {}
        self.pending_responses: dict[str, dict] = {}
        self.is_analyzing = True
        self.initial_done = False
        self.alive = True
        self.req_seq = 10
        self.last_activity = time.monotonic()
        self.file_snapshot = _scan_dart_mtimes(self.repo_root)
        self.boot_done = threading.Event()
        self.boot_error: str | None = None

        dart_bin = shutil.which("dart")
        if not dart_bin:
            flutter_bin = shutil.which("flutter")
            if flutter_bin:
                candidate = Path(flutter_bin).resolve().parent / "dart"
                if candidate.exists():
                    dart_bin = str(candidate)
        if not dart_bin:
            raise RuntimeError("dart binary not found on PATH")

        self.proc = subprocess.Popen(
            [dart_bin, "language-server", "--protocol=analyzer", "--client-id=fast-check-daemon"],
            cwd=self.repo_root,
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            text=True,
            bufsize=1,
        )

    def _next_id(self) -> str:
        self.req_seq += 1
        return str(self.req_seq)

    def _send(self, method: str, params: dict | None = None) -> str:
        req_id = self._next_id()
        payload: dict[str, object] = {"id": req_id, "method": method}
        if params is not None:
            payload["params"] = params
        assert self.proc.stdin is not None
        self.proc.stdin.write(json.dumps(payload) + "\n")
        self.proc.stdin.flush()
        return req_id

    def _send_and_wait(self, method: str, params: dict | None = None, timeout: float = 120.0) -> dict:
        req_id = self._send(method, params)
        deadline = time.monotonic() + timeout
        with self.cond:
            while req_id not in self.pending_responses and self.alive:
                rem = deadline - time.monotonic()
                if rem <= 0:
                    raise TimeoutError(f"Timeout waiting for {method} (id={req_id})")
                self.cond.wait(timeout=min(rem, 0.5))
            return self.pending_responses.pop(req_id, {})

    def _reader_loop(self) -> None:
        assert self.proc.stdout is not None
        try:
            for raw in self.proc.stdout:
                ln = raw.strip()
                if not ln:
                    continue
                try:
                    msg = json.loads(ln)
                except json.JSONDecodeError:
                    continue

                with self.cond:
                    if "id" in msg:
                        self.pending_responses[str(msg["id"])] = msg
                        self.cond.notify_all()
                        continue

                    ev = msg.get("event")
                    params = msg.get("params") or {}
                    if ev == "analysis.errors":
                        fpath = params.get("file", "")
                        errs = params.get("errors") or []
                        # Filter out TODO comments (standard `flutter analyze` ignores TODOs by default)
                        real_errs = [e for e in errs if e.get("type") != "TODO"]
                        if real_errs:
                            self.errors_by_file[fpath] = real_errs
                        else:
                            self.errors_by_file.pop(fpath, None)
                    elif ev == "analysis.flushResults":
                        for fpath in params.get("files") or []:
                            self.errors_by_file.pop(fpath, None)
                    elif ev == "server.status":
                        analysis = params.get("analysis")
                        if isinstance(analysis, dict) and "isAnalyzing" in analysis:
                            self.is_analyzing = bool(analysis["isAnalyzing"])
                            if not self.is_analyzing:
                                self.initial_done = True
                            self.cond.notify_all()
        finally:
            with self.cond:
                self.alive = False
                self.cond.notify_all()

    def start(self) -> None:
        t = threading.Thread(target=self._reader_loop, daemon=True)
        t.start()
        self._send_and_wait("server.setSubscriptions", {"subscriptions": ["STATUS"]}, timeout=30.0)
        excluded = [
            str(self.repo_root / "build"),
            str(self.repo_root / "ios" / "Pods"),
            str(self.repo_root / "test" / ".test_bundles"),
        ]
        self._send_and_wait(
            "analysis.setAnalysisRoots",
            {"included": [str(self.repo_root)], "excluded": excluded},
            timeout=120.0,
        )

    def wait_until_settled(self, timeout: float = 180.0) -> None:
        deadline = time.monotonic() + timeout
        with self.cond:
            while self.alive and (not self.initial_done or self.is_analyzing):
                rem = deadline - time.monotonic()
                if rem <= 0:
                    raise TimeoutError("Timed out waiting for Dart analysis server to settle")
                self.cond.wait(timeout=min(rem, 0.25))
        # Short 40ms quiet window so any in-flight analysis.errors lines arrive
        time.sleep(0.04)
        with self.cond:
            while self.alive and self.is_analyzing:
                rem = deadline - time.monotonic()
                if rem <= 0:
                    break
                self.cond.wait(timeout=min(rem, 0.1))

    def sync_modified_files(self) -> int:
        new_snap = _scan_dart_mtimes(self.repo_root)
        changed = [f for f, meta in new_snap.items() if self.file_snapshot.get(f) != meta]
        deleted = [f for f in self.file_snapshot if f not in new_snap]
        self.file_snapshot = new_snap

        for d in deleted:
            self.errors_by_file.pop(d, None)

        if not changed and not deleted:
            return 0

        if len(changed) + len(deleted) > 40:
            with self.cond:
                self.is_analyzing = True
            self._send_and_wait("analysis.reanalyze", timeout=30.0)
            return len(changed) + len(deleted)

        # Incremental overlay pulse forces instant delta re-analysis of touched files + importers!
        add_map = {}
        remove_map = {}
        for f in changed:
            try:
                txt = Path(f).read_text(encoding="utf-8", errors="ignore")
                add_map[f] = {"type": "add", "content": txt}
                remove_map[f] = {"type": "remove"}
            except OSError:
                continue
        if add_map:
            self._send_and_wait("analysis.updateContent", {"files": add_map}, timeout=30.0)
            self._send_and_wait("analysis.updateContent", {"files": remove_map}, timeout=30.0)
            # Barrier on first changed file guarantees errors table is flushed
            first_file = next(iter(add_map))
            resp = self._send_and_wait("analysis.getErrors", {"file": first_file}, timeout=60.0)
            errs = [e for e in (resp.get("result", {}).get("errors") or []) if e.get("type") != "TODO"]
            with self.cond:
                if errs:
                    self.errors_by_file[first_file] = errs
                else:
                    self.errors_by_file.pop(first_file, None)

        return len(changed) + len(deleted)

    def _boot_server(self) -> None:
        try:
            self.start()
        except Exception as exc:  # noqa: BLE001
            self.boot_error = str(exc)
        finally:
            self.boot_done.set()

    def check(self, scoped_files: list[str]) -> dict:
        t0 = time.perf_counter()
        self.last_activity = time.monotonic()
        if not self.boot_done.wait(timeout=120.0) or self.boot_error:
            return {"fallback": True, "error": self.boot_error or "boot_timeout"}
        self.wait_until_settled()
        delta_count = self.sync_modified_files()
        if delta_count > 0:
            self.wait_until_settled()

        scoped_abs = {str((self.repo_root / f).resolve()) for f in scoped_files} if scoped_files else None

        issues: list[str] = []
        with self.cond:
            items = sorted(self.errors_by_file.items())

        for fpath, errs in items:
            norm = fpath.replace("\\", "/")
            if any(ex in norm for ex in EXCLUDED_SUBSTRINGS):
                continue
            if scoped_abs is not None and str(Path(fpath).resolve()) not in scoped_abs:
                continue
            try:
                rel = Path(fpath).resolve().relative_to(self.repo_root).as_posix()
            except ValueError:
                rel = fpath
            for e in errs:
                sev = str(e.get("severity", "INFO")).lower()
                loc = e.get("location") or {}
                line = loc.get("startLine", 1)
                col = loc.get("startColumn", 1)
                msg = str(e.get("message", "")).rstrip(".")
                code = e.get("code", "lint")
                issues.append(f"  {sev} • {msg} • {rel}:{line}:{col} • {code}")

        elapsed_ms = round((time.perf_counter() - t0) * 1000, 1)
        return {
            "ok": len(issues) == 0,
            "issue_count": len(issues),
            "issues": issues,
            "delta_files": delta_count,
            "elapsed_ms": elapsed_ms,
        }

    def serve_forever(self) -> None:
        if self.sock_path.exists():
            self.sock_path.unlink(missing_ok=True)
        self.pid_path.write_text(str(os.getpid()), encoding="utf-8")

        srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        srv.bind(str(self.sock_path))
        srv.listen(8)
        srv.settimeout(5.0)

        def _shutdown(*_args: object) -> None:
            self.alive = False

        signal.signal(signal.SIGTERM, _shutdown)
        signal.signal(signal.SIGINT, _shutdown)

        try:
            threading.Thread(target=self._boot_server, daemon=True).start()
            while self.alive and self.proc.poll() is None:
                if time.monotonic() - self.last_activity > IDLE_TIMEOUT_SEC:
                    break
                try:
                    conn, _ = srv.accept()
                except socket.timeout:
                    continue
                with conn:
                    data = b""
                    while not data.endswith(b"\n"):
                        chunk = conn.recv(65536)
                        if not chunk:
                            break
                        data += chunk
                    if not data:
                        continue
                    req = json.loads(data.decode("utf-8"))
                    cmd = req.get("cmd", "check")
                    if cmd == "stop":
                        conn.sendall((json.dumps({"ok": True, "stopped": True}) + "\n").encode("utf-8"))
                        break
                    if cmd == "status":
                        conn.sendall(
                            (
                                json.dumps(
                                    {
                                        "ok": True,
                                        "pid": os.getpid(),
                                        "boot_done": self.boot_done.is_set(),
                                        "boot_error": self.boot_error,
                                        "initial_done": self.initial_done,
                                        "is_analyzing": self.is_analyzing,
                                        "tracked_files": len(self.file_snapshot),
                                        "files_with_issues": len(self.errors_by_file),
                                    }
                                )
                                + "\n"
                            ).encode("utf-8")
                        )
                        continue
                    res = self.check(req.get("files") or [])
                    conn.sendall((json.dumps(res) + "\n").encode("utf-8"))
        finally:
            srv.close()
            self.sock_path.unlink(missing_ok=True)
            self.pid_path.unlink(missing_ok=True)
            if self.proc.poll() is None:
                self.proc.terminate()


def _rpc(sock_path: Path, payload: dict, timeout: float = 200.0) -> dict | None:
    if not sock_path.exists():
        return None
    try:
        with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as s:
            s.settimeout(timeout)
            s.connect(str(sock_path))
            s.sendall((json.dumps(payload) + "\n").encode("utf-8"))
            buf = b""
            while not buf.endswith(b"\n"):
                chunk = s.recv(65536)
                if not chunk:
                    break
                buf += chunk
            return json.loads(buf.decode("utf-8")) if buf else None
    except OSError:
        return None


def _ensure_daemon_started(repo_root: Path, sock_path: Path) -> bool:
    if _rpc(sock_path, {"cmd": "status"}, timeout=2.0) is not None:
        return True
    sock_path.unlink(missing_ok=True)
    subprocess.Popen(
        [sys.executable, str(Path(__file__).resolve()), "_serve"],
        cwd=repo_root,
        stdin=subprocess.DEVNULL,
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        start_new_session=True,
    )
    for _ in range(80):
        time.sleep(0.1)
        if _rpc(sock_path, {"cmd": "status"}, timeout=2.0) is not None:
            return True
    return False


def main() -> int:
    parser = argparse.ArgumentParser(description="Warm Resident Dart Analysis Server Daemon.")
    parser.add_argument("action", nargs="?", default="check", choices=("check", "status", "stop", "warm", "_serve"))
    parser.add_argument("files", nargs="*")
    parser.add_argument("--no-daemon", action="store_true")
    args = parser.parse_args()

    repo_root = Path(__file__).resolve().parent.parent
    sock_path, pid_path = _socket_paths(repo_root)

    if args.action == "_serve":
        server = AnalyzerDaemonServer(repo_root, sock_path, pid_path)
        server.serve_forever()
        return 0

    if args.action == "stop":
        res = _rpc(sock_path, {"cmd": "stop"}, timeout=5.0)
        print("[analyze_daemon] Stopped." if res else "[analyze_daemon] Not running.")
        return 0

    if args.action == "status":
        res = _rpc(sock_path, {"cmd": "status"}, timeout=5.0)
        print(json.dumps(res or {"ok": False, "running": False}, indent=2))
        return 0

    if args.action == "warm":
        ok = _ensure_daemon_started(repo_root, sock_path)
        print("[analyze_daemon] Warming in background..." if ok else "[analyze_daemon] Failed to start.")
        return 0 if ok else 1

    # action == "check"
    if args.no_daemon or os.environ.get("CI") == "true" or os.environ.get("ANALYZE_NO_DAEMON") == "1":
        return _fallback_flutter_analyze(repo_root, args.files)

    pkg_cfg = repo_root / ".dart_tool" / "package_config.json"
    pubspec = repo_root / "pubspec.yaml"
    if not pkg_cfg.exists() or (pubspec.exists() and pubspec.stat().st_mtime > pkg_cfg.stat().st_mtime):
        subprocess.run(["flutter", "pub", "get"], cwd=repo_root, check=False)

    if not _ensure_daemon_started(repo_root, sock_path):
        return _fallback_flutter_analyze(repo_root, args.files)

    res = _rpc(sock_path, {"cmd": "check", "files": args.files}, timeout=240.0)
    if res is None or res.get("fallback"):
        return _fallback_flutter_analyze(repo_root, args.files)

    scope_label = f"{len(args.files)} scoped file(s)" if args.files else "full workspace"
    if res.get("ok"):
        print(
            f"[analyze_daemon] ✅ No issues found! ({scope_label}, {res.get('delta_files', 0)} modified, "
            f"{res.get('elapsed_ms')} ms via warm Dart Analysis Server)"
        )
        return 0

    print(f"[analyze_daemon] ❌ {res.get('issue_count')} issue(s) found ({res.get('elapsed_ms')} ms):", file=sys.stderr)
    for line in res.get("issues") or []:
        print(line, file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main())
