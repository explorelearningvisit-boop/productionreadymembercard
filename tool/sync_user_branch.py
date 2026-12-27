#!/usr/bin/env python3
"""
Creates/updates the lightweight End-User `user-member-app` branch from the
current verified Owner Studio branch (`grok/purple-neon-member-dashboard`).

What it preserves cleanly:
- Complete Member Intelligence Dashboard UI, active themes (`Neon Leather Cyber`,
  `Frosted Crystal Obsidian`, `Aurora Tinted Frost`, `Training Floor Graphite`),
  charts, calendar, notifications, gate QR pass, and Nutrition & Wellness store.

What it removes ONLY on `user-member-app` to drastically shrink APK size:
- Interactive Studio Toolbar, AI Copilot, PhotoLab, Rive/Video, Vector Studio,
  and ONNX/LiteRT/ML Kit native C++ bloat (`pubspec.yaml` & Gradle dep).
- `assets/material_pack/inbox/PulseVault/owner_reference_batch/` (~45 MB),
  `assets/studio_reference_themes/` (~5.7 MB), unreferenced gallery/stock dumps,
  and non-core font files beyond `PlusJakartaSans`.
"""
from __future__ import annotations

import argparse
import os
import re
import shutil
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

STUDIO_HEAVY_DEPS = {
    "pro_image_editor",
    "native_cutout",
    "flutter_onnxruntime",
    "flutter_litert",
    "path_editor",
    "full_svg_flutter",
    "lucide_icons_flutter",
    "rive",
    "video_ultra_player",
}

REMOVE_STUDIO_DART_FILES = [
    "lib/studio_editor/external_workspace_sheet.dart",
    "lib/studio_editor/mlkit_subject_segmenter.dart",
    "lib/studio_editor/penpot_token_bridge.dart",
    "lib/studio_editor/pro_photo_editor_bridge.dart",
    "lib/studio_editor/studio_bridge_lint.dart",
    "lib/studio_editor/studio_canva_export_sheet.dart",
    "lib/studio_editor/studio_codegen.dart",
    "lib/studio_editor/studio_collab.dart",
    "lib/studio_editor/studio_format_exporter.dart",
    "lib/studio_editor/studio_motion_mesh_panel.dart",
    "lib/studio_editor/studio_onnx_ai_engine.dart",
    "lib/studio_editor/studio_open_directory.dart",
    "lib/studio_editor/studio_pro_ide_workspace.dart",
    "lib/studio_editor/studio_ref_kits_panel.dart",
    "lib/studio_editor/studio_svg_lottie_hub.dart",
    "lib/studio_editor/studio_vector_path_studio.dart",
    "lib/studio_editor/studio_video_timeline_panel.dart",
]

SHIM_MAP = {
    "tool/user_edition_shims/studio_editor_shim.dart.tpl": "lib/studio_editor/studio_editor.dart",
    "tool/user_edition_shims/studio_widgets_shim.dart.tpl": "lib/studio_editor/studio_widgets.dart",
    "tool/user_edition_shims/image_studio_editor_shim.dart.tpl": "lib/studio_editor/image_studio_editor.dart",
    "tool/user_edition_shims/studio_ai_copilot_shim.dart.tpl": "lib/studio_editor/studio_ai_copilot.dart",
}


def run(cmd: list[str], cwd: Path) -> str:
    res = subprocess.run(cmd, cwd=cwd, text=True, capture_output=True)
    if res.returncode != 0:
        raise RuntimeError(f"Command failed ({cmd}): {res.stderr or res.stdout}")
    return res.stdout.strip()


def find_used_member_assets(repo: Path) -> set[str]:
    """Scan all non-studio member UI code & theme catalog for real asset paths."""
    scan_dirs = [
        repo / "lib" / "screens",
        repo / "lib" / "widgets",
        repo / "lib" / "data",
        repo / "lib" / "theme",
        repo / "lib" / "services",
        repo / "lib" / "studio_editor" / "studio_models.dart",
        repo / "assets" / "studio_default_design.json",
        repo / "assets" / "owner_snapshot_spec.json",
    ]
    used: set[str] = set()
    asset_re = re.compile(r"assets/[A-Za-z0-9_./-]+")
    rel_pv_re = re.compile(r"\$assetFile|[A-Za-z0-9_-]+\.(?:png|webp|jpg|jpeg)")

    for target in scan_dirs:
        files = [target] if target.is_file() else list(target.rglob("*.dart")) + list(target.rglob("*.json"))
        for f in files:
            text = f.read_text(encoding="utf-8", errors="ignore")
            for m in asset_re.findall(text):
                used.add(m.rstrip("'\",);"))
            # Also handle module_dashboard_views `'28_protinex_tub.webp'` shorthand
            if f.name in {"module_dashboard_views.dart", "dashboard_campaigns.dart"}:
                for m in rel_pv_re.findall(text):
                    if not m.startswith("assets/"):
                        used.add(f"assets/material_pack/inbox/PulseVault/{m}")

    # Explicitly keep any asset referenced by bundled studio_default_design.json
    # or owner_snapshot_spec.json (even lightweight owner batch backgrounds).
    spec_used: set[str] = set()
    for spec_name in ("studio_default_design.json", "owner_snapshot_spec.json"):
        spec_file = repo / "assets" / spec_name
        if spec_file.is_file():
            spec_text = spec_file.read_text(encoding="utf-8", errors="ignore")
            spec_used.update(m.rstrip("'\",);") for m in asset_re.findall(spec_text) if not m.endswith("/"))

    # Remove studio-only directories from used set unless explicitly active in spec
    return {
        p for p in used
        if (p in spec_used or ("owner_reference_batch" not in p and "studio_reference_themes" not in p))
        and not p.endswith("/")
    }


def transform_pubspec(pubspec_path: Path, kept_assets: list[str]) -> None:
    lines = pubspec_path.read_text(encoding="utf-8").splitlines()
    out: list[str] = []
    skip_section: str | None = None
    i = 0
    while i < len(lines):
        line = lines[i]
        stripped = line.strip()

        # Skip heavy native/studio packages
        pkg_match = re.match(r"^  ([a-zA-Z0-9_]+):", line)
        if pkg_match and pkg_match.group(1) in STUDIO_HEAVY_DEPS:
            i += 1
            while i < len(lines) and (lines[i].startswith("    ") or lines[i].strip() == ""):
                i += 1
            continue

        if stripped == "assets:":
            out.append(line)
            out.append("    - assets/studio_default_design.json")
            out.append("    - assets/owner_snapshot_spec.json")
            for a in sorted(kept_assets):
                out.append(f"    - {a}")
            i += 1
            while i < len(lines) and (lines[i].startswith("    -") or lines[i].strip().startswith("#") or lines[i].strip() == ""):
                i += 1
            continue

        if stripped == "fonts:":
            out.append(line)
            out.extend([
                "    - family: PlusJakartaSans",
                "      fonts:",
                "        - asset: assets/fonts/PlusJakartaSans-Regular.ttf",
                "          weight: 400",
                "        - asset: assets/fonts/PlusJakartaSans-Medium.ttf",
                "          weight: 500",
                "        - asset: assets/fonts/PlusJakartaSans-SemiBold.ttf",
                "          weight: 600",
                "        - asset: assets/fonts/PlusJakartaSans-Bold.ttf",
                "          weight: 700",
                "        - asset: assets/fonts/PlusJakartaSans-ExtraBold.ttf",
                "          weight: 800",
            ])
            break

        out.append(line)
        i += 1

    pubspec_path.write_text("\n".join(out) + "\n", encoding="utf-8")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--branch", default="user-member-app")
    parser.add_argument("--push", action="store_true")
    parser.add_argument("--out-dir", help="Export worktree directory (default: temporary worktree)")
    args = parser.parse_args()

    source_sha = run(["git", "rev-parse", "--short", "HEAD"], ROOT)
    work_dir = Path(args.out_dir) if args.out_dir else Path(tempfile.mkdtemp(prefix="badgym-user-"))

    # Copy current tracked workspace cleanly into temporary git worktree on branch
    if work_dir.exists() and not args.out_dir:
        shutil.rmtree(work_dir)
    shutil.copytree(
        ROOT,
        work_dir,
        ignore=shutil.ignore_patterns(".git", "build", ".dart_tool", ".antigem", "__pycache__", "runner_hud_android"),
    )

    # 1. Flip compile-time default to User Edition (`true`)
    edition_file = work_dir / "lib" / "app_edition.dart"
    edition_file.write_text(
        edition_file.read_text(encoding="utf-8").replace(
            "defaultValue: false", "defaultValue: true"
        ),
        encoding="utf-8",
    )

    # 2. Replace heavy Studio files with lightweight pass-through shims
    for src_rel, dst_rel in SHIM_MAP.items():
        shutil.copyfile(ROOT / src_rel, work_dir / dst_rel)

    for rel in REMOVE_STUDIO_DART_FILES:
        p = work_dir / rel
        if p.exists():
            p.unlink()

    # Remove ML Kit segmentation dependency, give User Edition a distinct
    # side-by-side applicationId (`.user`) so both Studio + User can coexist
    # on one Android phone, and stub Studio-only ML Kit channels.
    gradle_path = work_dir / "android" / "app" / "build.gradle.kts"
    gradle_text = gradle_path.read_text(encoding="utf-8")
    gradle_text = gradle_text.replace(
        'applicationId = "com.badgym.bad_gym_member_intelligence"',
        'applicationId = "com.badgym.bad_gym_member_intelligence.user"',
    )
    gradle_text = re.sub(
        r'\s*implementation\("com\.google\.android\.gms:play-services-mlkit-subject-segmentation:[^"]+"\)\s*',
        "\n",
        gradle_text,
    )
    gradle_path.write_text(gradle_text, encoding="utf-8")

    manifest_path = work_dir / "android" / "app" / "src" / "main" / "AndroidManifest.xml"
    manifest_text = manifest_path.read_text(encoding="utf-8")
    manifest_text = manifest_text.replace(
        'android:label="BAD GYM Studio"',
        'android:label="BAD GYM User"',
    ).replace(
        'android:label="BAD GYM"',
        'android:label="BAD GYM User"',
    ).replace(
        "com.badgym.bad_gym_member_intelligence.ACTION_",
        "com.badgym.bad_gym_member_intelligence.user.ACTION_",
    )
    manifest_path.write_text(manifest_text, encoding="utf-8")

    alert_kt = (
        work_dir
        / "android"
        / "app"
        / "src"
        / "main"
        / "kotlin"
        / "com"
        / "badgym"
        / "bad_gym_member_intelligence"
        / "AiAlertEngine.kt"
    )
    if alert_kt.exists():
        alert_kt.write_text(
            alert_kt.read_text(encoding="utf-8").replace(
                "com.badgym.bad_gym_member_intelligence.ACTION_",
                "com.badgym.bad_gym_member_intelligence.user.ACTION_",
            ),
            encoding="utf-8",
        )

    main_kt = (
        work_dir
        / "android"
        / "app"
        / "src"
        / "main"
        / "kotlin"
        / "com"
        / "badgym"
        / "bad_gym_member_intelligence"
        / "MainActivity.kt"
    )
    kt_text = main_kt.read_text(encoding="utf-8")
    for imp in [
        "import com.google.mlkit.vision.common.InputImage\n",
        "import com.google.mlkit.vision.segmentation.subject.SubjectSegmentation\n",
        "import com.google.mlkit.vision.segmentation.subject.SubjectSegmenterOptions\n",
    ]:
        kt_text = kt_text.replace(imp, "")
    kt_text = kt_text.replace(
        '"isAvailable" -> result.success(true)',
        '"isAvailable" -> result.success(false)',
    )
    kt_text = re.sub(
        r"  private fun runMlKitForeground\(bytes: ByteArray, result: MethodChannel\.Result\) \{.*?\n  private fun runEncodeImage\(",
        (
            "  private fun runMlKitForeground(bytes: ByteArray, result: MethodChannel.Result) {\n"
            '    result.error("UNAVAILABLE", "ML Kit segmentation is Studio-only", null)\n'
            "  }\n\n"
            "  private fun runMlKitMultiSubjects(bytes: ByteArray, result: MethodChannel.Result) {\n"
            '    result.error("UNAVAILABLE", "ML Kit segmentation is Studio-only", null)\n'
            "  }\n\n"
            "  private fun runEncodeImage("
        ),
        kt_text,
        flags=re.DOTALL,
    )
    main_kt.write_text(kt_text, encoding="utf-8")

    # 3. Trim unused Studio assets (`owner_reference_batch/`, `studio_reference_themes/`, unused fonts/Vault files)
    used_assets = find_used_member_assets(work_dir)
    kept_assets: list[str] = []
    pv_root = work_dir / "assets" / "material_pack" / "inbox" / "PulseVault"
    for f in list(pv_root.rglob("*")):
        if not f.is_file():
            continue
        rel = f.relative_to(work_dir).as_posix()
        if rel in used_assets:
            kept_assets.append(rel)
        else:
            f.unlink()

    # Remove empty dirs inside PulseVault & studio-only asset folders
    for d in sorted(pv_root.rglob("*"), reverse=True):
        if d.is_dir() and not any(d.iterdir()):
            d.rmdir()
    for studio_dir in [
        work_dir / "assets" / "studio_reference_themes",
        work_dir / "assets" / "design_system",
        work_dir / "assets" / "member_card",
    ]:
        if studio_dir.exists():
            shutil.rmtree(studio_dir)

    fonts_dir = work_dir / "assets" / "fonts"
    if fonts_dir.exists():
        for ff in list(fonts_dir.iterdir()):
            if ff.is_file() and not ff.name.startswith("PlusJakartaSans-"):
                ff.unlink()

    transform_pubspec(work_dir / "pubspec.yaml", kept_assets)

    # 4. Keep focused User-Edition tests (`widget_test.dart` uses `kIsUserEdition` cleanly)
    for studio_only_test in [
        "test/layout_debug_inspector_test.dart",
        "test/render_qa_screenshots_test.dart",
    ]:
        tp = work_dir / studio_only_test
        if tp.exists():
            tp.unlink()

    # 5. Commit onto orphan/clean `user-member-app` branch in main repo using git index/worktree
    # Check if branch exists on remote or locally
    print(f"[sync-user] Prepared User Member Edition snapshot in {work_dir}")
    print(f"[sync-user] Kept {len(kept_assets)} active UI assets (dropped owner_reference_batch, studio_reference_themes, and heavy native SDKs).")

    # Build clean git history on args.branch using an isolated temporary index
    # outside work_dir so ROOT/.git/index is never touched and no index artifact leaks.
    git_dir = ROOT / ".git"
    env = dict(os.environ, GIT_DIR=str(git_dir), GIT_WORK_TREE=str(work_dir))
    existing = subprocess.run(
        ["git", "--git-dir", str(git_dir), "rev-parse", "--verify", f"refs/heads/{args.branch}"],
        capture_output=True, text=True,
    )
    parent_sha = existing.stdout.strip() if existing.returncode == 0 else None

    fd, tmp_index_path = tempfile.mkstemp(prefix="badgym-user-idx-")
    os.close(fd)
    os.unlink(tmp_index_path)
    try:
        env["GIT_INDEX_FILE"] = tmp_index_path
        subprocess.run(["git", "add", "-A"], cwd=work_dir, env=env, check=True)
        tree_sha = subprocess.run(
            ["git", "write-tree"],
            cwd=work_dir, env=env, check=True, text=True, capture_output=True,
        ).stdout.strip()
    finally:
        if os.path.exists(tmp_index_path):
            os.unlink(tmp_index_path)

    commit_msg = f"user-member-app: Sync lightweight User Edition from Studio {source_sha}"
    commit_cmd = ["git", "commit-tree", tree_sha, "-m", commit_msg]
    if parent_sha:
        commit_cmd.extend(["-p", parent_sha])
    new_sha = subprocess.run(commit_cmd, cwd=work_dir, env=env, check=True, text=True, capture_output=True).stdout.strip()
    subprocess.run(
        ["git", "--git-dir", str(git_dir), "update-ref", f"refs/heads/{args.branch}", new_sha],
        check=True,
    )
    print(f"[sync-user] Updated local branch '{args.branch}' -> {new_sha[:7]} (from {source_sha})")
    if args.out_dir:
        print(f"[sync-user] Export directory retained for verification: {work_dir}")
    else:
        shutil.rmtree(work_dir, ignore_errors=True)
    if args.push:
        subprocess.run(
            ["git", "--git-dir", str(git_dir), "push", "origin", f"{args.branch}:{args.branch}"],
            check=True,
        )
        print(f"[sync-user] Pushed origin/{args.branch} cleanly!")


if __name__ == "__main__":
    main()
