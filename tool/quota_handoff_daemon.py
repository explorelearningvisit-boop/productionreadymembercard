#!/usr/bin/env python3
"""Zero-Token Quota Handoff Checkpoint & Termux Wakeup Daemon.

Sanctioned multi-agent continuity manager:
- Saves compact session checkpoints (`.antigem/swarm_checkpoints/LIVE_HANDOFF.json`)
  before context fills or when Antigravity quota drops <= 10%.
- Never bypasses Google OAuth/account locks; instead notifies the user via
  `termux-notification` when an account swap or quota reset is ready (>= 50%),
  and routes background continuation tasks to healthy Codex / OpenCode / OpenRouter
  models per `docs/MODEL_ROUTING_POLICY.json`.
"""
from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
import time
from pathlib import Path
from typing import Any

REPO_ROOT = Path(__file__).resolve().parents[1]
TOOL_DIR = Path(__file__).resolve().parent
if str(TOOL_DIR) not in sys.path:
    sys.path.insert(0, str(TOOL_DIR))

import provider_quota_guard as pqg  # noqa: E402

HANDOFF_PATH = REPO_ROOT / ".antigem" / "swarm_checkpoints" / "LIVE_HANDOFF.json"
DEFAULT_BRAIN_ROOT = Path.home() / ".gemini" / "antigravity-ide" / "brain"
DEFAULT_SKILLS_DIR = Path.home() / ".gemini" / "antigravity" / "skills"
BLOAT_WARN_BYTES = 450 * 1024
BLOAT_CRITICAL_BYTES = 900 * 1024


def _git_head() -> str:
    try:
        return subprocess.check_output(
            ["git", "log", "-n", "1", "--oneline"],
            cwd=REPO_ROOT,
            stderr=subprocess.DEVNULL,
            text=True,
        ).strip()
    except Exception:
        return "unknown"


def save_handoff(
    *,
    goal: str,
    completed: list[str],
    next_steps: list[str],
    active_account: str = "",
    active_chat_note: str = "",
) -> dict[str, Any]:
    HANDOFF_PATH.parent.mkdir(parents=True, exist_ok=True)
    route = pqg.select_best_provider("code_fix")
    payload = {
        "savedAtUtc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "gitHead": _git_head(),
        "goal": goal,
        "completed": completed[-8:],
        "nextSteps": next_steps[:8],
        "activeAccount": active_account,
        "activeChatNote": active_chat_note,
        "recommendedFallback": {
            "provider": route.get("selectedProvider"),
            "agent": route.get("selectedAgent"),
            "model": route.get("selectedModel"),
            "handoffRequired": route.get("handoffRequired", False),
        },
    }
    HANDOFF_PATH.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    return payload


def load_handoff() -> dict[str, Any]:
    if not HANDOFF_PATH.exists():
        return {"ok": False, "message": "No LIVE_HANDOFF.json saved yet"}
    return json.loads(HANDOFF_PATH.read_text(encoding="utf-8"))


def inspect_session_bloat(
    *,
    brain_root: Path | None = None,
    skills_dir: Path | None = None,
    warn_bytes: int = BLOAT_WARN_BYTES,
    critical_bytes: int = BLOAT_CRITICAL_BYTES,
) -> dict[str, Any]:
    """Detect oversized active Antigravity transcripts, image bloat, or over-linked skills."""
    broot = brain_root or DEFAULT_BRAIN_ROOT
    sdir = skills_dir or DEFAULT_SKILLS_DIR
    latest_path: Path | None = None
    latest_mtime = -1.0
    latest_bytes = 0
    largest_bytes = 0
    conv_id = ""
    img_count = 0

    if broot.exists():
        for tfile in broot.glob("*/.system_generated/logs/transcript.jsonl"):
            try:
                st = tfile.stat()
            except OSError:
                continue
            if st.st_size > largest_bytes:
                largest_bytes = st.st_size
            if st.st_mtime > latest_mtime:
                latest_mtime = st.st_mtime
                latest_path = tfile
                latest_bytes = st.st_size
                conv_dir = tfile.parent.parent.parent
                conv_id = conv_dir.name
                uploads_dir = conv_dir / ".user_uploaded"
                if uploads_dir.is_dir():
                    img_count = sum(1 for p in uploads_dir.iterdir() if p.is_file())

    skill_count = 0
    if sdir.is_dir():
        skill_count = sum(1 for p in sdir.iterdir() if not p.name.startswith("."))

    recs: list[str] = []
    if latest_bytes >= critical_bytes:
        status = "critical_bloat"
        recs.append("Rotate immediately: save LIVE_HANDOFF.json and start a fresh lightweight chat.")
    elif latest_bytes >= warn_bytes:
        status = "rotate_recommended"
        recs.append("Transcript >450 KB: rotate via LIVE_HANDOFF.json to cut per-turn token burn.")
    else:
        status = "healthy"

    if img_count >= 8:
        recs.append(f"{img_count} images sit in this thread (re-billed on high turns); move to a fresh chat.")
    if skill_count > 60:
        recs.append(f"{skill_count} active skill links exceed prompt budget; run setup-cloud-antigem-deps.sh.")
    if status == "healthy" and not recs:
        recs.append("Keep routine checks on Flash / opencode/hy4-flash-free / 0-token Python.")

    return {
        "status": status,
        "rotateRecommended": status != "healthy",
        "activeConversationId": conv_id,
        "activeTranscriptPath": str(latest_path) if latest_path else "",
        "activeTranscriptBytes": latest_bytes,
        "largestTranscriptBytes": largest_bytes,
        "imageAttachmentCount": img_count,
        "skillCount": skill_count,
        "recommendations": recs,
    }


def check_handoff_status() -> dict[str, Any]:
    matrix = pqg.get_health_matrix()
    rows = {r["providerId"]: r for r in (matrix.get("providers") or [])}
    agy = rows.get("antigem_gemini") or {}
    agy_pct = float(agy.get("pctRemaining") or 0.0)
    needs_handoff = agy_pct <= 30.0
    bloat = inspect_session_bloat()

    best_code = pqg.select_best_provider("code_fix")
    best_vision = pqg.select_best_provider("vision_inspect")
    best_think = pqg.select_best_provider("deep_thinking")
    return {
        "ok": True,
        "antigravityPct": agy_pct,
        "handoffRequired": needs_handoff,
        "readyForResume": agy_pct >= 50.0,
        "sessionBloat": bloat,
        "nextRoutes": {
            "deep_thinking": best_think.get("selectedModel"),
            "code_fix": best_code.get("selectedModel"),
            "vision_inspect": best_vision.get("selectedModel"),
        },
        "handoffFile": str(HANDOFF_PATH.relative_to(REPO_ROOT)),
    }


def _notify_termux(title: str, content: str) -> None:
    notif = shutil.which("termux-notification")
    if notif:
        try:
            subprocess.run(
                [notif, "--id", "badgym_quota_watch", "--title", title, "--content", content],
                stdin=subprocess.DEVNULL,
                capture_output=True,
                timeout=5,
            )
            return
        except Exception:
            pass
    ws_db = REPO_ROOT / ".workstation" / "workstation.db"
    if ws_db.exists():
        try:
            import sqlite3
            with sqlite3.connect(str(ws_db), timeout=5) as conn:
                conn.execute(
                    "INSERT INTO events (ts, category, level, message) VALUES (?, ?, ?, ?)",
                    (time.time(), "quota_handoff", "warn", f"{title}: {content}"[:280]),
                )
                conn.commit()
        except Exception:
            pass


def watch_loop(*, interval_sec: int = 60, max_cycles: int = 120) -> int:
    """Zero-token Termux/Monitor loop watching quota & session bloat."""
    last_bloat_alert_ts = 0.0
    for _ in range(max_cycles):
        status = check_handoff_status()
        bloat = status.get("sessionBloat") or {}
        if status["handoffRequired"]:
            _notify_termux(
                "BAD GYM Quota <=30%",
                f"Switch Antigravity account in UI or continue on {status['nextRoutes']['code_fix']}",
            )
        elif bloat.get("rotateRecommended") and (time.time() - last_bloat_alert_ts >= 600):
            last_bloat_alert_ts = time.time()
            kb = int(bloat.get("activeTranscriptBytes", 0) // 1024)
            _notify_termux(
                f"BAD GYM Bloat ({kb} KB)",
                "Start fresh Flash/OpenCode chat using .antigem/swarm_checkpoints/LIVE_HANDOFF.json",
            )
        elif status["readyForResume"] and HANDOFF_PATH.exists():
            _notify_termux(
                "BAD GYM Antigravity Ready (>=50%)",
                f"Quota {status['antigravityPct']}% ready — resume from LIVE_HANDOFF.json",
            )
            return 0
        time.sleep(max(5, interval_sec))
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description="Sanctioned Quota Handoff & Termux Wakeup")
    ap.add_argument("--status", action="store_true")
    ap.add_argument("--check-bloat", action="store_true")
    ap.add_argument("--load", action="store_true")
    ap.add_argument("--save", action="store_true")
    ap.add_argument("--goal", default="")
    ap.add_argument("--completed", action="append", default=[])
    ap.add_argument("--next", dest="next_steps", action="append", default=[])
    ap.add_argument("--account", default="")
    ap.add_argument("--watch", action="store_true")
    ap.add_argument("--interval", type=int, default=60)
    ap.add_argument("--max-cycles", type=int, default=120)
    args = ap.parse_args()

    if args.check_bloat:
        print(json.dumps(inspect_session_bloat(), indent=2, ensure_ascii=False))
        return 0

    if args.save:
        print(
            json.dumps(
                save_handoff(
                    goal=args.goal or "Active BAD GYM task",
                    completed=args.completed,
                    next_steps=args.next_steps,
                    active_account=args.account,
                ),
                indent=2,
                ensure_ascii=False,
            )
        )
        return 0
    if args.load:
        print(json.dumps(load_handoff(), indent=2, ensure_ascii=False))
        return 0
    if args.watch:
        return watch_loop(interval_sec=args.interval, max_cycles=args.max_cycles)
    print(json.dumps(check_handoff_status(), indent=2, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
