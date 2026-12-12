#!/usr/bin/env python3
"""Multi-Core Safe Flutter Test Bundler + Fail-First Memory for Consumer App Factory apps.

1. Groups stateless unit, domain, and guard tests into balanced worker bundles
   (`M <= concurrency`) to eliminate per-file `flutter_tester` startup overhead while
   running `testWidgets`/SQLite/FFI/binding-init suites as isolated standalone files.
2. Persists failing `test/..._test.dart` paths in `build/.last_failed_tests.txt`
   so `--fail-first-only` re-verifies broken tests in ~2-4s BEFORE full analysis.
"""

from __future__ import annotations

import argparse
import os
import re
import shutil
import signal
import subprocess
import sys
from pathlib import Path

STANDALONE_MARKERS_RE = re.compile(
    r"\b("
    r"pumpWidget|"
    r"testWidgets|"
    r"FontLoader|"
    r"loadAuditFonts|"
    r"AppPreferences|"
    r"SharedPreferences|"
    r"sqfliteFfiInit|"
    r"sqflite_common_ffi|"
    r"DatabaseHelper|"
    r"CiWidgetTestEnv|"
    r"TestWidgetsFlutterBinding\.ensureInitialized|"
    r"IntegrationTestWidgetsFlutterBinding|"
    r"HttpOverrides\.global"
    r")\b"
    r"|^@(?:Tags|TestOn|Timeout)\b"
    r"|\bmain\s*\([^)]*\)\s*async\b",
    re.MULTILINE,
)

EXCLUDED_DIRS = ("test/ui_audit/", "test/benchmarks/", "test/sim/", "test/.test_bundles/")
TEST_REL_PATH_RE = re.compile(r"(test/(?!\.test_bundles/)[A-Za-z0-9_./-]+_test\.dart)")


def collect_test_files(repo_root: Path, targets: list[str]) -> list[str]:
    collected: set[str] = set()
    for raw in targets:
        t = raw.strip().rstrip("/")
        if not t:
            continue
        p = repo_root / t
        if p.is_file() and t.endswith("_test.dart"):
            rel = p.relative_to(repo_root).as_posix()
            if not rel.startswith(EXCLUDED_DIRS):
                collected.add(rel)
        elif p.is_dir():
            for child in sorted(p.rglob("*_test.dart")):
                rel = child.relative_to(repo_root).as_posix()
                if not rel.startswith(EXCLUDED_DIRS):
                    collected.add(rel)
    return sorted(collected)


def is_standalone_test(repo_root: Path, rel_path: str) -> bool:
    if rel_path.startswith(EXCLUDED_DIRS):
        return True
    txt = (repo_root / rel_path).read_text(encoding="utf-8", errors="ignore")
    return bool(STANDALONE_MARKERS_RE.search(txt))


def build_bundles(repo_root: Path, bundleable: list[str], concurrency: int, min_per_bundle: int = 3) -> tuple[Path, list[str]]:
    bundle_dir = repo_root / "test" / ".test_bundles"
    if bundle_dir.exists():
        shutil.rmtree(bundle_dir, ignore_errors=True)
    bundle_dir.mkdir(parents=True, exist_ok=True)

    num_bundles = min(max(1, concurrency), max(1, len(bundleable) // min_per_bundle))
    buckets: list[list[str]] = [[] for _ in range(num_bundles)]
    sized = sorted(bundleable, key=lambda r: (repo_root / r).stat().st_size, reverse=True)
    for idx, rel in enumerate(sized):
        buckets[idx % num_bundles].append(rel)

    generated: list[str] = []
    for b_idx, bucket in enumerate(buckets):
        if not bucket:
            continue
        b_path = bundle_dir / f"_bundled_suite_{b_idx}_test.dart"
        imports = ["import 'package:flutter_test/flutter_test.dart';"]
        groups = []
        for f_idx, target_rel in enumerate(sorted(bucket)):
            rel_import = os.path.relpath(repo_root / target_rel, bundle_dir).replace("\\", "/")
            imports.append(f"import '{rel_import}' as t{f_idx};")
            escaped = target_rel.replace("'", r"\'")
            groups.append(f"  group('{escaped}', t{f_idx}.main);")
        b_path.write_text("\n".join([*imports, "", "void main() {", *groups, "}", ""]), encoding="utf-8")
        generated.append(b_path.relative_to(repo_root).as_posix())

    return bundle_dir, generated


def _run_and_track_failures(
    cmd: list[str],
    repo_root: Path,
    candidate_files: list[str],
    record_failures: bool,
) -> int:
    fail_mem = repo_root / "build" / ".last_failed_tests.txt"
    if not record_failures or os.environ.get("CI") == "true":
        return subprocess.run(cmd, cwd=repo_root).returncode

    failed_suites: set[str] = set()
    proc = subprocess.Popen(
        cmd,
        cwd=repo_root,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        bufsize=1,
    )
    assert proc.stdout is not None
    for line in proc.stdout:
        sys.stdout.write(line)
        sys.stdout.flush()
        if "[E]" in line or "Failed to load " in line:
            for match in TEST_REL_PATH_RE.findall(line):
                if (repo_root / match).exists():
                    failed_suites.add(match)

    rc = proc.wait()
    if rc == 0:
        fail_mem.unlink(missing_ok=True)
    else:
        to_save = sorted(failed_suites) if failed_suites else candidate_files[:12]
        if to_save:
            fail_mem.parent.mkdir(parents=True, exist_ok=True)
            fail_mem.write_text("\n".join(to_save) + "\n", encoding="utf-8")
    return rc


def main() -> int:
    parser = argparse.ArgumentParser(description="Run Flutter tests with multi-core safe bundling & Fail-First memory.")
    parser.add_argument("targets", nargs="*")
    parser.add_argument("--concurrency", type=int, default=4)
    parser.add_argument("--no-pub", action="store_true")
    parser.add_argument("--no-bundle", action="store_true")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--fail-first-only", action="store_true")
    parser.add_argument("--exclude-tags", "-x", default="")
    parser.add_argument("--tags", "-t", default="")
    parser.add_argument("--name", "-n", default="")
    parser.add_argument("--plain-name", "-N", default="")
    args, extra_flutter_args = parser.parse_known_args()

    repo_root = Path(__file__).resolve().parent.parent
    fail_mem = repo_root / "build" / ".last_failed_tests.txt"

    if args.fail_first_only:
        if not fail_mem.exists():
            return 0
        remembered = [
            ln.strip()
            for ln in fail_mem.read_text(encoding="utf-8", errors="ignore").splitlines()
            if ln.strip() and (repo_root / ln.strip()).exists()
        ]
        if not remembered:
            fail_mem.unlink(missing_ok=True)
            return 0
        print(f"[fail-first] ⚡ Re-running {len(remembered)} previously failed test suite(s) first...")
        ff_cmd = ["flutter", "test"]
        if args.no_pub:
            ff_cmd.append("--no-pub")
        ff_cmd.append(f"--concurrency={min(max(1, args.concurrency), len(remembered))}")
        ff_cmd.extend(remembered)
        if args.dry_run:
            print(" ".join(ff_cmd))
            return 0
        rc = subprocess.run(ff_cmd, cwd=repo_root).returncode
        if rc == 0:
            fail_mem.unlink(missing_ok=True)
            print("[fail-first] ✅ Previously failed suite(s) now PASS! Continuing...")
        return rc

    if not args.targets:
        print("[bundled_tests] No matching test files to run.")
        return 0

    files = collect_test_files(repo_root, args.targets)
    if not files:
        print("[bundled_tests] No matching test files to run.")
        return 0

    cmd = ["flutter", "test"]
    if args.no_pub:
        cmd.append("--no-pub")
    cmd.append(f"--concurrency={max(1, args.concurrency)}")
    if args.exclude_tags:
        cmd.extend(["--exclude-tags", args.exclude_tags])
    if args.tags:
        cmd.extend(["--tags", args.tags])
    if args.name:
        cmd.extend(["--name", args.name])
    if args.plain_name:
        cmd.extend(["--plain-name", args.plain_name])
    cmd.extend(extra_flutter_args)

    if args.no_bundle or os.environ.get("FACTORY_NO_BUNDLE") == "1" or len(files) < 5:
        cmd.extend(files)
        if args.dry_run:
            print(" ".join(cmd))
            return 0
        return _run_and_track_failures(cmd, repo_root, files, record_failures=True)

    standalone = [f for f in files if is_standalone_test(repo_root, f)]
    bundleable = [f for f in files if f not in set(standalone)]

    if len(bundleable) < 3:
        cmd.extend(files)
        if args.dry_run:
            print(" ".join(cmd))
            return 0
        return _run_and_track_failures(cmd, repo_root, files, record_failures=True)

    bundle_dir: Path | None = None

    def _cleanup(*_sig: object) -> None:
        if bundle_dir and bundle_dir.exists():
            shutil.rmtree(bundle_dir, ignore_errors=True)

    signal.signal(signal.SIGINT, lambda s, f: (_cleanup(), sys.exit(130)))
    signal.signal(signal.SIGTERM, lambda s, f: (_cleanup(), sys.exit(143)))

    try:
        bundle_dir, generated = build_bundles(repo_root, bundleable, args.concurrency)
        all_targets = [*generated, *standalone]
        cmd.extend(all_targets)
        print(
            f"[bundled_tests] Running {len(files)} suites via {len(generated)} bundle(s) + "
            f"{len(standalone)} isolated file(s) (isolates {len(files)} -> {len(all_targets)})"
        )
        if args.dry_run:
            print(" ".join(cmd))
            return 0
        return _run_and_track_failures(cmd, repo_root, files, record_failures=True)
    finally:
        _cleanup()


if __name__ == "__main__":
    sys.exit(main())
