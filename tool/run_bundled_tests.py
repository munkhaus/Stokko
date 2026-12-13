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

WIDGET_MARKERS_RE = re.compile(r"\b(testWidgets|pumpWidget)\b")

# Markers that disqualify a widget test file from sharing an isolate with other widget tests.
WIDGET_UNSAFE_MARKERS_RE = re.compile(
    r"\b("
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
    r"HttpOverrides\.global|"
    r"setMockMethodCallHandler|"
    r"TestDefaultBinaryMessengerBinding|"
    r"FlutterError\.onError|"
    r"ensureSemantics|"
    r"meetsGuideline|"
    r"rootBundle|"
    r"DefaultAssetBundle|"
    r"AssetImage"
    r")\b"
    r"|^@(?:Tags|TestOn|Timeout)\b"
    r"|\bmain\s*\([^)]*\)\s*async\b",
    re.MULTILINE,
)

# Only tests calling Flutter's AssetBundle/FontLoader APIs require the unit_test_assets bundle.
ASSET_MARKERS_RE = re.compile(
    r"\b(rootBundle|DefaultAssetBundle|AssetImage|FontLoader|loadAuditFonts)\b",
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


def classify_test_file(repo_root: Path, rel_path: str) -> tuple[str, bool]:
    """Return (kind, needs_assets) where kind is 'unit', 'widget', or 'standalone'."""
    if rel_path.startswith(EXCLUDED_DIRS):
        return "standalone", True
    txt = (repo_root / rel_path).read_text(encoding="utf-8", errors="ignore")
    needs_assets = bool(ASSET_MARKERS_RE.search(txt))
    if not STANDALONE_MARKERS_RE.search(txt):
        return "unit", needs_assets
    if WIDGET_MARKERS_RE.search(txt) and not WIDGET_UNSAFE_MARKERS_RE.search(txt) and not needs_assets:
        return "widget", False
    return "standalone", needs_assets


def is_standalone_test(repo_root: Path, rel_path: str) -> bool:
    kind, _ = classify_test_file(repo_root, rel_path)
    return kind == "standalone"


def _write_bundle_group(
    repo_root: Path,
    bundle_dir: Path,
    files: list[str],
    concurrency: int,
    prefix: str,
    is_widget_bundle: bool,
    min_per_bundle: int = 3,
) -> list[str]:
    if len(files) < min_per_bundle:
        return []

    num_bundles = min(max(1, concurrency), max(1, len(files) // min_per_bundle))
    buckets: list[list[str]] = [[] for _ in range(num_bundles)]
    sized = sorted(files, key=lambda r: (repo_root / r).stat().st_size, reverse=True)
    for idx, rel in enumerate(sized):
        buckets[idx % num_bundles].append(rel)

    generated: list[str] = []
    for b_idx, bucket in enumerate(buckets):
        if not bucket:
            continue
        b_path = bundle_dir / f"_{prefix}_{b_idx}_test.dart"
        imports = ["import 'package:flutter_test/flutter_test.dart';"]
        groups: list[str] = []
        for f_idx, target_rel in enumerate(sorted(bucket)):
            rel_import = os.path.relpath(repo_root / target_rel, bundle_dir).replace("\\", "/")
            imports.append(f"import '{rel_import}' as t{f_idx};")
            escaped = target_rel.replace("'", r"\'")
            if is_widget_bundle:
                groups.append(
                    f"  group('{escaped}', () {{\n"
                    f"    tearDown(_resetTestView);\n"
                    f"    t{f_idx}.main();\n"
                    f"  }});"
                )
            else:
                groups.append(f"  group('{escaped}', t{f_idx}.main);")

        helper_block = (
            [
                "",
                "void _resetTestView() {",
                "  final views = TestWidgetsFlutterBinding.instance.platformDispatcher.views;",
                "  if (views.isNotEmpty) {",
                "    views.first.reset();",
                "  }",
                "}",
            ]
            if is_widget_bundle
            else []
        )

        b_path.write_text("\n".join([*imports, *helper_block, "", "void main() {", *groups, "}", ""]), encoding="utf-8")
        generated.append(b_path.relative_to(repo_root).as_posix())

    return generated


def build_bundles(
    repo_root: Path,
    bundleable_unit: list[str],
    bundleable_widget: list[str],
    concurrency: int,
    min_per_bundle: int = 3,
) -> tuple[Path, list[str], list[str]]:
    bundle_dir = repo_root / "test" / ".test_bundles" / f"run_{os.getpid()}"
    if bundle_dir.exists():
        shutil.rmtree(bundle_dir, ignore_errors=True)
    bundle_dir.mkdir(parents=True, exist_ok=True)

    generated: list[str] = []
    leftovers: list[str] = []

    if len(bundleable_unit) >= min_per_bundle:
        generated.extend(
            _write_bundle_group(
                repo_root, bundle_dir, bundleable_unit, concurrency, "bundled_unit", False, min_per_bundle
            )
        )
    else:
        leftovers.extend(bundleable_unit)

    if len(bundleable_widget) >= min_per_bundle:
        generated.extend(
            _write_bundle_group(
                repo_root, bundle_dir, bundleable_widget, concurrency, "bundled_widget", True, min_per_bundle
            )
        )
    else:
        leftovers.extend(bundleable_widget)

    return bundle_dir, generated, leftovers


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
    parser.add_argument("--with-test-assets", action="store_true", help="Force Flutter unit_test_assets build")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--fail-first-only", action="store_true")
    parser.add_argument("--exclude-tags", "-x", default="")
    parser.add_argument("--tags", "-t", default="")
    parser.add_argument("--name", "-n", default="")
    parser.add_argument("--plain-name", "-N", default="")
    args, extra_flutter_args = parser.parse_known_args()

    repo_root = Path(__file__).resolve().parent.parent
    fail_mem = repo_root / "build" / ".last_failed_tests.txt"
    force_assets = (
        args.with_test_assets
        or os.environ.get("FACTORY_WITH_TEST_ASSETS") == "1"
        or "--test-assets" in extra_flutter_args
        or "--no-test-assets" in extra_flutter_args
    )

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
        if not force_assets and not any(classify_test_file(repo_root, f)[1] for f in remembered):
            ff_cmd.append("--no-test-assets")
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

    non_define_extra = [a for a in extra_flutter_args if not a.startswith("--dart-define")]

    pure_dart: list[str] = []
    flutter_files: list[str] = []
    for f in files:
        txt = (repo_root / f).read_text(encoding="utf-8", errors="ignore")
        if (
            "package:test/test.dart" in txt
            and "package:flutter_test/flutter_test.dart" not in txt
            and "package:flutter/" not in txt
            and "package:material_ui/" not in txt
            and "package:cupertino_ui/" not in txt
            and not args.tags
            and not args.exclude_tags
            and not non_define_extra
        ):
            pure_dart.append(f)
        else:
            flutter_files.append(f)

    if pure_dart:
        dart_cmd = ["dart", "test", f"--concurrency={max(1, args.concurrency)}"]
        if args.name:
            dart_cmd.extend(["--name", args.name])
        if args.plain_name:
            dart_cmd.extend(["--plain-name", args.plain_name])
        dart_cmd.extend(pure_dart)
        print(
            f"[bundled_tests] ⚡ Pure-Dart fast path: {len(pure_dart)} suite(s) via `dart test` "
            f"(0 Flutter engine boot, concurrency={args.concurrency})"
        )
        if args.dry_run:
            print(" ".join(dart_cmd))
        else:
            rc = _run_and_track_failures(dart_cmd, repo_root, pure_dart, record_failures=True)
            if rc != 0:
                return rc

    if not flutter_files:
        return 0

    files = flutter_files
    standalone: list[str] = []
    bundleable_unit: list[str] = []
    bundleable_widget: list[str] = []
    any_needs_assets = False

    for f in files:
        kind, needs_assets = classify_test_file(repo_root, f)
        if needs_assets:
            any_needs_assets = True
        if kind == "unit":
            bundleable_unit.append(f)
        elif kind == "widget":
            bundleable_widget.append(f)
        else:
            standalone.append(f)

    skip_assets = not force_assets and not any_needs_assets
    no_bundle = args.no_bundle or os.environ.get("FACTORY_NO_BUNDLE") == "1" or len(files) < 3

    pkg_cfg = repo_root / ".dart_tool" / "package_config.json"
    pub_yaml = repo_root / "pubspec.yaml"
    pub_lock = repo_root / "pubspec.lock"
    auto_no_pub = (
        args.no_pub
        or (
            pkg_cfg.exists()
            and pub_yaml.exists()
            and pub_lock.exists()
            and pkg_cfg.stat().st_mtime >= pub_yaml.stat().st_mtime
            and pkg_cfg.stat().st_mtime >= pub_lock.stat().st_mtime
        )
    )

    cmd = ["flutter", "test"]
    if auto_no_pub:
        cmd.append("--no-pub")
    if skip_assets:
        cmd.append("--no-test-assets")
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

    assets_note = ", --no-test-assets" if skip_assets else ""

    if no_bundle or (len(bundleable_unit) < 3 and len(bundleable_widget) < 3):
        cmd.extend(files)
        print(f"[bundled_tests] Direct run ({len(files)} file(s), concurrency={args.concurrency}{assets_note})")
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
        bundle_dir, generated, leftovers = build_bundles(
            repo_root, bundleable_unit, bundleable_widget, args.concurrency
        )
        isolated = [*leftovers, *standalone]
        all_targets = [*generated, *isolated]
        cmd.extend(all_targets)
        bundled_count = len(files) - len(isolated)
        print(
            f"[bundled_tests] Running {len(files)} suites via {len(generated)} bundle(s) "
            f"({bundled_count} suites: {len(bundleable_unit)} unit, {len(bundleable_widget)} widget) + "
            f"{len(isolated)} isolated file(s) (isolates {len(files)} -> {len(all_targets)}{assets_note})"
        )
        if args.dry_run:
            print(" ".join(cmd))
            return 0
        return _run_and_track_failures(cmd, repo_root, files, record_failures=True)
    finally:
        _cleanup()


if __name__ == "__main__":
    sys.exit(main())
