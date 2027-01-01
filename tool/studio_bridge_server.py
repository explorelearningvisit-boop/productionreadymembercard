#!/usr/bin/env python3
"""AntiGem Local Termux & Wi-Fi Multi-Phone Bridge for BAD GYM (`127.0.0.1:8765`).

v5 Features:
- Chunked + Content-Length safe POST reader (fixes HTTP 400 from Dart HttpClient)
- Single persistent named OpenCode session (`BAD GYM · AntiGem Live Copilot`)
- Rolling non-destructive compressed context files in `.antigem/studio_context_history/`
- Zero-token instant replies for greetings/status checks (<10ms, zero timeout/token burn)
- Rated & ranked AI model catalog (`rating`, `speed`, `tier`, `badge`, `authReady`)
- Live code scan/push (`/code-task`), art fine-tune (`/image-task`), & auto APK build (`/build-apk`)
"""

import argparse
import base64
import hashlib
import hmac
import json
import os
import re
import secrets
import shutil
import socket
import struct
import subprocess
import tempfile
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
WS_GUID = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"
PERSISTENT_SESSION_TITLE = "BAD GYM · AntiGem Live Copilot"

CONTEXT_DIR = Path.home() / ".antigem" / "studio_context_history"
SESSION_META_FILE = Path.home() / ".antigem" / "studio_copilot_session.json"

_ROOMS_LOCK = threading.Lock()
_ROOMS: dict[str, set[socket.socket]] = {}
_ROOM_HISTORY: dict[str, list[str]] = {}

_JOBS_LOCK = threading.Lock()
_JOBS: dict[str, dict] = {}

_CTX_LOCK = threading.Lock()
_SESSION_LOCK = threading.Lock()

_MODEL_CACHE_LOCK = threading.Lock()
_MODEL_CACHE: dict = {"ts": 0.0, "models": []}


def _token_file_path() -> Path:
    tmp_dir = os.environ.get("TMPDIR") or tempfile.gettempdir()
    return Path(tmp_dir) / "badgym_bridge_token"


def _write_bridge_token_file(tok: str) -> Path:
    tp = _token_file_path()
    try:
        tp.parent.mkdir(parents=True, exist_ok=True)
        tp.write_text(tok, encoding="utf-8")
        os.chmod(tp, 0o600)
    except OSError:
        pass
    return tp


BRIDGE_SESSION_TOKEN: str = secrets.token_urlsafe(24)
_write_bridge_token_file(BRIDGE_SESSION_TOKEN)


def is_authorized_request(
    client_ip: str,
    auth_header: str | None,
    *,
    require_token: bool | None = None,
    expected_token: str | None = None,
) -> bool:
    """Enforces constant-time Bearer token check for non-loopback clients or BADGYM_BRIDGE_REQUIRE_TOKEN=1."""
    ip = (client_ip or "").strip().lower()
    is_loopback = ip in ("127.0.0.1", "::1", "::ffff:127.0.0.1", "localhost")
    must_auth = (not is_loopback) or (
        require_token
        if require_token is not None
        else os.environ.get("BADGYM_BRIDGE_REQUIRE_TOKEN", "") == "1"
    )
    if not must_auth:
        return True
    hdr = (auth_header or "").strip()
    if not hdr.lower().startswith("bearer "):
        return False
    provided = hdr[7:].strip()
    target = expected_token if expected_token is not None else BRIDGE_SESSION_TOKEN
    if not provided or not target:
        return False
    return hmac.compare_digest(provided.encode("utf-8"), target.encode("utf-8"))

CURATED_FLAGSHIP_MODELS = [
    {
        "id": "google/gemini-4-hydrogen",
        "name": "Gemini 4 Hydrogen",
        "agent": "antigem",
        "cliTool": "opencode",
        "effort": "high",
        "supportsThinking": True,
        "rating": 9.9,
        "badge": "#1 Top Flagship",
        "speed": "Deep",
        "costTier": "Pro · Low Tok",
        "selected": True,
    },
    {
        "id": "google/gemini-3.8-flash",
        "name": "Gemini 3.8 Flash Vision",
        "agent": "antigem",
        "cliTool": "opencode",
        "effort": "medium",
        "supportsThinking": True,
        "rating": 9.7,
        "badge": "#2 Visual Pro",
        "speed": "Fast",
        "costTier": "Pro · Vision",
        "selected": False,
    },
    {
        "id": "google/gemini-3.8-flash",
        "name": "Gemini 3.8 Flash",
        "agent": "gemini",
        "cliTool": "opencode",
        "effort": "medium",
        "supportsThinking": True,
        "rating": 9.5,
        "badge": "#3 Balanced",
        "speed": "Fast",
        "costTier": "Low Tok",
        "selected": False,
    },
    {
        "id": "google/gemini-4-neon",
        "name": "Gemini 4 Neon",
        "agent": "antigem",
        "cliTool": "opencode",
        "effort": "medium",
        "supportsThinking": True,
        "rating": 9.4,
        "badge": "Neon UI",
        "speed": "Fast",
        "costTier": "Pro",
        "selected": False,
    },
    {
        "id": "openai/gpt-6-astra-ultrafast",
        "name": "GPT-6 Astra Ultrafast",
        "agent": "opencode",
        "cliTool": "opencode",
        "effort": "low",
        "supportsThinking": False,
        "rating": 9.3,
        "badge": "Turbo #1",
        "speed": "Turbo",
        "costTier": "Low Tok",
        "selected": False,
    },
    {
        "id": "gpt-6-luna",
        "name": "Codex GPT-6 Luna",
        "agent": "codex",
        "cliTool": "codex",
        "effort": "high",
        "supportsThinking": True,
        "rating": 9.6,
        "badge": "Top Code",
        "speed": "Deep",
        "costTier": "Codex Free",
        "selected": False,
    },
    {
        "id": "opencode/nemotron-3.5-super-vl-free",
        "name": "NVIDIA Nemotron 3.5 Super VL",
        "agent": "opencode",
        "cliTool": "opencode",
        "effort": "high",
        "supportsThinking": True,
        "rating": 9.7,
        "badge": "Free Vision+Act",
        "speed": "Fast",
        "costTier": "Free VLM",
        "selected": False,
    },
    {
        "id": "opencode/nemotron-3.5-lightning-free",
        "name": "NVIDIA Nemotron 3.5 Lightning",
        "agent": "opencode",
        "cliTool": "opencode",
        "effort": "medium",
        "supportsThinking": True,
        "rating": 9.5,
        "badge": "Turbo Free",
        "speed": "Turbo",
        "costTier": "Free",
        "selected": False,
    },
    {
        "id": "opencode/deepseek-v4.1-flash-free",
        "name": "DeepSeek V4.1 Flash",
        "agent": "opencode",
        "cliTool": "opencode",
        "effort": "medium",
        "supportsThinking": True,
        "rating": 9.4,
        "badge": "Free Top",
        "speed": "Fast",
        "costTier": "Free",
        "selected": False,
    },
    {
        "id": "opencode/muse-ember-1.1-free",
        "name": "Muse Ember 1.1",
        "agent": "opencode",
        "cliTool": "opencode",
        "effort": "medium",
        "supportsThinking": True,
        "rating": 9.1,
        "badge": "Free UI",
        "speed": "Fast",
        "costTier": "Free",
        "selected": False,
    },
    {
        "id": "google/gemini-3.1-pro-preview",
        "name": "Gemini 3.1 Pro",
        "agent": "gemini",
        "cliTool": "opencode",
        "effort": "high",
        "supportsThinking": True,
        "rating": 9.2,
        "badge": "Legacy Pro",
        "speed": "Deep",
        "costTier": "Pro",
        "selected": False,
    },
    {
        "id": "default",
        "name": "Claude Opus 5.5",
        "agent": "claude",
        "cliTool": "claude",
        "effort": "high",
        "supportsThinking": True,
        "rating": 9.8,
        "badge": "Auth Req",
        "speed": "Deep",
        "costTier": "Claude Login",
        "selected": False,
    },
]


def _tool_env_path() -> str:
    home_local = Path.home() / ".local" / "bin"
    npm_global = Path.home() / ".npm-global" / "bin"
    return f"{home_local}:{npm_global}:{os.environ.get('PATH', '')}"


def _find_tool_bin(name: str) -> str | None:
    return shutil.which(name, path=_tool_env_path())


def _detect_cli_tools() -> dict[str, bool]:
    return {
        "opencode": _find_tool_bin("opencode") is not None,
        "agy": _find_tool_bin("agy") is not None,
        "claude": _find_tool_bin("claude") is not None,
        "codex": _find_tool_bin("codex") is not None,
        "gh": _find_tool_bin("gh") is not None,
        "git": _find_tool_bin("git") is not None,
    }


def _detect_auth_readiness() -> dict[str, bool]:
    import pluggable_vision_agent as _pva

    codex_auth = (Path.home() / ".codex" / "auth.json").exists()
    claude_creds = (Path.home() / ".claude" / ".credentials.json").exists()
    has_openrouter = len(_pva.load_openrouter_keys()) > 0
    return {
        "opencode": _find_tool_bin("opencode") is not None,
        "openrouter": has_openrouter,
        "codex": _find_tool_bin("codex") is not None and codex_auth,
        "claude": claude_creds,
        "agy": True,  # Active via current AntiGem account session telemetry
    }


def _discover_live_models(force: bool = False) -> list[dict]:
    now = time.time()
    with _MODEL_CACHE_LOCK:
        if not force and _MODEL_CACHE["models"] and (now - _MODEL_CACHE["ts"]) < 60:
            return list(_MODEL_CACHE["models"])

    discovered = [dict(item) for item in CURATED_FLAGSHIP_MODELS]
    seen_ids = {item["id"] for item in discovered}

    opencode_bin = _find_tool_bin("opencode")
    if opencode_bin:
        try:
            proc = subprocess.run(
                [opencode_bin, "models"],
                cwd=str(REPO_ROOT),
                capture_output=True,
                text=True,
                timeout=12,
            )
            if proc.returncode == 0:
                for line in proc.stdout.splitlines():
                    mid = line.strip()
                    if not mid or "/" not in mid or mid in seen_ids:
                        continue
                    seen_ids.add(mid)
                    provider, tail = mid.split("/", 1)
                    pretty = tail.replace("-", " ").title()
                    is_fast = any(k in tail for k in ("ultrafast", "fast", "flash", "lite"))
                    is_free = "free" in tail or provider == "opencode"
                    rating = 9.0 if "gemini-4" in tail else (8.9 if "gpt-6" in tail else 8.7)
                    discovered.append(
                        {
                            "id": mid,
                            "name": pretty,
                            "agent": "antigem" if provider == "google" else "opencode",
                            "cliTool": "opencode",
                            "effort": "low" if is_fast else "high",
                            "supportsThinking": "ultrafast" not in tail and "lite" not in tail,
                            "rating": rating,
                            "badge": "Turbo" if "ultrafast" in tail else ("Free" if is_free else "Catalog"),
                            "speed": "Fast" if is_fast else "Deep",
                            "costTier": "Free" if is_free else "Pro",
                            "selected": False,
                        }
                    )
        except (subprocess.SubprocessError, OSError):
            pass

    discovered.sort(key=lambda m: float(m.get("rating", 8.5)), reverse=True)
    with _MODEL_CACHE_LOCK:
        _MODEL_CACHE["ts"] = time.time()
        _MODEL_CACHE["models"] = list(discovered)
    return discovered


def _lookup_persistent_session_id() -> str:
    with _SESSION_LOCK:
        if SESSION_META_FILE.exists():
            try:
                data = json.loads(SESSION_META_FILE.read_text(encoding="utf-8"))
                sid = str(data.get("sessionId") or "").strip()
                if sid.startswith("ses_"):
                    return sid
            except (json.JSONDecodeError, OSError):
                pass

        opencode_bin = _find_tool_bin("opencode")
        if opencode_bin:
            try:
                proc = subprocess.run(
                    [opencode_bin, "session", "list"],
                    cwd=str(REPO_ROOT),
                    capture_output=True,
                    text=True,
                    timeout=10,
                )
                if proc.returncode == 0:
                    for line in proc.stdout.splitlines():
                        if PERSISTENT_SESSION_TITLE in line and line.strip().startswith("ses_"):
                            sid = line.strip().split()[0]
                            SESSION_META_FILE.parent.mkdir(parents=True, exist_ok=True)
                            SESSION_META_FILE.write_text(
                                json.dumps({"sessionId": sid, "title": PERSISTENT_SESSION_TITLE}, indent=2),
                                encoding="utf-8",
                            )
                            return sid
            except (subprocess.SubprocessError, OSError):
                pass
    return ""


def _save_persistent_session_from_list() -> str:
    opencode_bin = _find_tool_bin("opencode")
    if not opencode_bin:
        return ""
    try:
        proc = subprocess.run(
            [opencode_bin, "session", "list"],
            cwd=str(REPO_ROOT),
            capture_output=True,
            text=True,
            timeout=10,
        )
        if proc.returncode == 0:
            for line in proc.stdout.splitlines():
                if PERSISTENT_SESSION_TITLE in line and line.strip().startswith("ses_"):
                    sid = line.strip().split()[0]
                    with _SESSION_LOCK:
                        SESSION_META_FILE.parent.mkdir(parents=True, exist_ok=True)
                        SESSION_META_FILE.write_text(
                            json.dumps({"sessionId": sid, "title": PERSISTENT_SESSION_TITLE}, indent=2),
                            encoding="utf-8",
                        )
                    return sid
    except (subprocess.SubprocessError, OSError):
        pass
    return ""


def _record_and_compress_context(target_id: str, prompt: str, summary: str, ops_count: int) -> dict:
    """Append-only rolling context ledger: keeps recent 3 turns + compresses
    older turns into timestamped markdown files so history never deletes and
    context stays tiny (<400 tokens)."""
    with _CTX_LOCK:
        CONTEXT_DIR.mkdir(parents=True, exist_ok=True)
        active_file = CONTEXT_DIR / "active_context.json"
        master_file = CONTEXT_DIR / "master_compressed_context.md"

        turns: list[dict] = []
        if active_file.exists():
            try:
                raw = json.loads(active_file.read_text(encoding="utf-8"))
                if isinstance(raw, list):
                    turns = raw
            except (json.JSONDecodeError, OSError):
                turns = []

        turns.append(
            {
                "ts": time.strftime("%Y-%m-%d %H:%M:%S"),
                "target": target_id,
                "prompt": prompt[:160],
                "summary": summary[:160],
                "ops": ops_count,
            }
        )

        # Roll oldest chunk into permanent compressed file when active turns > 8
        if len(turns) > 8:
            archived = turns[:-3]
            turns = turns[-3:]
            archive_name = f"ctx_{time.strftime('%Y%m%d_%H%M%S')}.md"
            archive_lines = [f"# BAD GYM Compressed Context ({time.strftime('%Y-%m-%d %H:%M')})"]
            for t in archived:
                archive_lines.append(f"- [{t['ts']}] `{t['target']}`: {t['prompt']} -> {t['summary']} ({t['ops']} ops)")
            (CONTEXT_DIR / archive_name).write_text("\n".join(archive_lines) + "\n", encoding="utf-8")

            prev_master = master_file.read_text(encoding="utf-8") if master_file.exists() else ""
            compact_tail = "\n".join(archive_lines[1:])
            combined = (prev_master + "\n" + compact_tail).strip().splitlines()[-18:]
            master_file.write_text("# Master Compressed Dashboard Memory\n" + "\n".join(combined) + "\n", encoding="utf-8")

        active_file.write_text(json.dumps(turns, indent=2), encoding="utf-8")
        master_text = master_file.read_text(encoding="utf-8") if master_file.exists() else ""

        # Also mirror non-empty milestones into docs/AI_LIVING_CONTEXT.md so any AI reads live work history
        if ops_count > 0:
            living_file = REPO_ROOT / "docs" / "AI_LIVING_CONTEXT.md"
            marker = "<!-- AUTO_LIVE_LOG -->"
            if living_file.exists():
                try:
                    raw_living = living_file.read_text(encoding="utf-8")
                    if marker in raw_living:
                        head_part, tail_part = raw_living.split(marker, 1)
                        tail_lines = [ln for ln in tail_part.strip().splitlines() if ln.strip()]
                        tail_lines.append(
                            f"- [{time.strftime('%Y-%m-%d %H:%M')}] `{target_id}`: {prompt[:90]} -> {summary[:90]} ({ops_count} ops)"
                        )
                        tail_lines = tail_lines[-15:]
                        living_file.write_text(
                            head_part.rstrip() + "\n" + marker + "\n" + "\n".join(tail_lines) + "\n",
                            encoding="utf-8",
                        )
                except OSError:
                    pass

        archive_count = len(list(CONTEXT_DIR.glob("ctx_*.md")))
        return {
            "activeTurns": len(turns),
            "archivedFiles": archive_count,
            "compressedTokens": max(0, (len(master_text) + active_file.stat().st_size) // 4),
            "masterSnippet": "\n".join(master_text.splitlines()[-8:]),
        }


def _read_compressed_snippet() -> tuple[str, int, int]:
    CONTEXT_DIR.mkdir(parents=True, exist_ok=True)
    master_file = CONTEXT_DIR / "master_compressed_context.md"
    active_file = CONTEXT_DIR / "active_context.json"
    master_text = master_file.read_text(encoding="utf-8") if master_file.exists() else ""
    active_text = active_file.read_text(encoding="utf-8") if active_file.exists() else "[]"
    archive_count = len(list(CONTEXT_DIR.glob("ctx_*.md")))
    tok = max(0, (len(master_text) + len(active_text)) // 4)
    snippet = "\n".join(master_text.splitlines()[-6:])
    return snippet, archive_count, tok


def _read_pubspec_version() -> str:
    pubspec = REPO_ROOT / "pubspec.yaml"
    if not pubspec.exists():
        return "unknown"
    for line in pubspec.read_text(encoding="utf-8", errors="ignore").splitlines():
        if line.strip().startswith("version:"):
            return line.split(":", 1)[1].strip()
    return "unknown"


def _bump_pubspec_build() -> tuple[str, str]:
    pubspec = REPO_ROOT / "pubspec.yaml"
    raw = pubspec.read_text(encoding="utf-8")
    m = re.search(r"^(version:\s*)([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)\s*$", raw, re.MULTILINE)
    if not m:
        raise ValueError("Could not parse semver+build line in pubspec.yaml")
    old_ver = f"{m.group(2)}+{m.group(3)}"
    new_build = int(m.group(3)) + 1
    new_ver = f"{m.group(2)}+{new_build}"
    updated = raw[: m.start()] + f"{m.group(1)}{new_ver}" + raw[m.end() :]
    pubspec.write_text(updated, encoding="utf-8")
    return old_ver, new_ver


def _read_memory_stats() -> dict:
    mem_root = Path.home() / ".antigem" / "memory"
    proj_dir = mem_root / "projects" / "bad-gym-cce8fd3e"
    global_dir = mem_root / "global"
    files = []
    total_bytes = 0
    for d in (global_dir, proj_dir, CONTEXT_DIR):
        if d.is_dir():
            for p in sorted(d.glob("*.md")):
                sz = p.stat().st_size
                total_bytes += sz
                files.append(f"{d.name}/{p.name}")
    _, archive_count, comp_tok = _read_compressed_snippet()
    return {
        "fileCount": len(files),
        "totalBytes": total_bytes,
        "approxTokens": max(0, total_bytes // 4),
        "archivedContextFiles": archive_count,
        "compressedContextTokens": comp_tok,
        "files": files[:16],
    }


def _read_telemetry(*, fast: bool = False) -> dict:
    branch = "grok/purple-neon-member-dashboard"
    head_sha = ""
    try:
        branch_p = subprocess.run(["git", "rev-parse", "--abbrev-ref", "HEAD"], cwd=str(REPO_ROOT), capture_output=True, text=True, timeout=4)
        if branch_p.returncode == 0:
            branch = branch_p.stdout.strip() or branch
        sha_p = subprocess.run(["git", "rev-parse", "--short", "HEAD"], cwd=str(REPO_ROOT), capture_output=True, text=True, timeout=4)
        if sha_p.returncode == 0:
            head_sha = sha_p.stdout.strip()
    except (subprocess.SubprocessError, OSError):
        pass

    build_info_file = Path("/sdcard/Download/BADGYM_APP/BUILD_INFO.txt")
    apk_info = {}
    if build_info_file.exists():
        for line in build_info_file.read_text(encoding="utf-8", errors="ignore").splitlines():
            if ":" in line:
                k, v = line.split(":", 1)
                apk_info[k.strip()] = v.strip()

    with _MODEL_CACHE_LOCK:
        cached_models = list(_MODEL_CACHE["models"])
    if not fast and not cached_models:
        cached_models = _discover_live_models()
    sid = ""
    if SESSION_META_FILE.exists():
        try:
            sid = str(json.loads(SESSION_META_FILE.read_text(encoding="utf-8")).get("sessionId") or "").strip()
        except (json.JSONDecodeError, OSError):
            sid = ""
    elif not fast:
        sid = _lookup_persistent_session_id()
    return {
        "account": "AntiGem Local",
        "tier": "Multi-Account Ready",
        "activeAgent": "agy",
        "sessionId": sid or "pending-first-run",
        "sessionTitle": PERSISTENT_SESSION_TITLE,
        "defaultModelId": "google/gemini-4-hydrogen",
        "pubspecVersion": _read_pubspec_version(),
        "repoBranch": branch,
        "repoHead": head_sha,
        "memory": _read_memory_stats(),
        "stagedApk": apk_info,
        "modelCount": len(cached_models) or len(CURATED_FLAGSHIP_MODELS),
        "tools": _detect_cli_tools(),
        "auth": _detect_auth_readiness(),
    }


def _ws_encode_text(text: str) -> bytes:
    payload = text.encode("utf-8")
    length = len(payload)
    header = bytearray([0x81])
    if length < 126:
        header.append(length)
    elif length < 65536:
        header.append(126)
        header.extend(struct.pack("!H", length))
    else:
        header.append(127)
        header.extend(struct.pack("!Q", length))
    return bytes(header) + payload


def _ws_recv_frame(conn: socket.socket) -> str | None:
    head = conn.recv(2)
    if len(head) < 2:
        return None
    opcode = head[0] & 0x0F
    if opcode == 0x8:
        return None
    masked = (head[1] & 0x80) != 0
    length = head[1] & 0x7F
    if length == 126:
        ext = conn.recv(2)
        if len(ext) < 2:
            return None
        length = struct.unpack("!H", ext)[0]
    elif length == 127:
        ext = conn.recv(8)
        if len(ext) < 8:
            return None
        length = struct.unpack("!Q", ext)[0]
    mask_key = conn.recv(4) if masked else b""
    chunks = bytearray()
    while len(chunks) < length:
        part = conn.recv(min(65536, length - len(chunks)))
        if not part:
            return None
        chunks.extend(part)
    if masked and len(mask_key) == 4:
        for i in range(len(chunks)):
            chunks[i] ^= mask_key[i % 4]
    if opcode == 0x9:
        conn.sendall(bytes([0x8A, 0x00]))
        return ""
    return chunks.decode("utf-8", errors="replace")


def _extract_json_payload(raw_text: str) -> dict | None:
    text = raw_text.strip()
    fence = re.search(r"```(?:json)?\s*([\s\S]*?)```", text)
    if fence:
        text = fence.group(1).strip()
    try:
        obj = json.loads(text)
        if isinstance(obj, dict):
            return obj
    except json.JSONDecodeError:
        brace = re.search(r"\{[\s\S]*\}", text)
        if brace:
            try:
                obj = json.loads(brace.group(0))
                if isinstance(obj, dict):
                    return obj
            except json.JSONDecodeError:
                pass
    return None


def _is_diagnostic_prompt(prompt: str) -> bool:
    q = prompt.lower().strip()
    return bool(
        re.search(
            r"\b(problem|issue|observe|kya khola|kya open|kaun sa|interface|context|layer|margin|padding|width|height|blur|blank|missing|gayab|dikhao|batao|scan|audit|check karo|what is open|which layer|selected)\b",
            q,
        )
    )


def _is_conversational(prompt: str) -> bool:
    q = prompt.lower().strip()
    if not q:
        return True
    if _is_diagnostic_prompt(q):
        return False
    has_action = bool(
        re.search(
            r"\b(glass|frost|contrast|wcag|clip|inside|overflow|pop|emerald|purple|neon|gold|zoom|crop|pulse|float|shimmer|bold|big|small|font|radius|dp|border|color|blur|opacity|move|shift|resize|width|height|align|hide|show|theme|rect|circle|star|shape|pen|curve|vector|shadow|padding|scan|fix|push|apk|graphic|graphics|asset|background|bg|integrate|integration|image|photo|cutout|drag|cursor|spring|bounce|laga|lagao|banao|badlo|acche|change|apply|add|karo)\b",
            q,
        )
    )
    if has_action:
        return False
    return bool(
        re.search(
            r"\b(hello|hi|hey|working|work|hear|hearing|sun|pa|rahe|capable|status|ready|online|ping|check|test|help|kaise|kya|jud|gaya|namaste)\b",
            q,
        )
    ) or q.endswith("?")


def _run_cli_prompt(
    tool: str,
    prompt: str,
    *,
    model_id: str = "google/gemini-4-hydrogen",
    effort: str = "high",
    turbo: bool = False,
    full_access: bool = True,
    timeout: int = 85,
    attached_files: list[str] | None = None,
) -> tuple[int, str, str]:
    tools = _detect_cli_tools()
    auth = _detect_auth_readiness()
    chosen = (tool or "auto").strip().lower()
    if chosen == "auto":
        if model_id.startswith("openrouter/") and auth.get("openrouter"):
            chosen = "openrouter"
        elif model_id.startswith(("gpt-", "openai/gpt")) and "/" not in model_id and auth.get("codex"):
            chosen = "codex"
        elif tools.get("opencode"):
            chosen = "opencode"
        elif auth.get("openrouter"):
            chosen = "openrouter"
        elif auth.get("codex"):
            chosen = "codex"
        elif auth.get("claude"):
            chosen = "claude"
        elif tools.get("agy"):
            chosen = "agy"

    if chosen == "openrouter":
        import pluggable_vision_agent as _pva

        ok_or, used_or, text_or = _pva.openrouter_chat_completion(
            model_id=model_id,
            prompt=prompt,
            image_paths=[Path(p) for p in (attached_files or [])],
            timeout=timeout,
        )
        return (0 if ok_or else 1), used_or, text_or

    bin_path = _find_tool_bin(chosen) if chosen in ("claude", "opencode", "codex", "agy") else None
    if not bin_path:
        return 127, chosen, f"CLI tool '{chosen}' not found in Termux PATH"

    effective_model = model_id.strip() or "google/gemini-4-hydrogen"
    if turbo and chosen == "opencode" and effective_model == "google/gemini-4-hydrogen":
        effective_model = "openai/gpt-6-astra-ultrafast"

    creating_persistent = False
    if chosen == "opencode":
        oc_model = effective_model if "/" in effective_model else f"google/{effective_model}"
        sid = _lookup_persistent_session_id()
        cmd = [bin_path, "run", "-m", oc_model]
        if sid:
            cmd.extend(["--session", sid])
        else:
            creating_persistent = True
            cmd.extend(["--title", PERSISTENT_SESSION_TITLE])
        if effort in ("high", "xhigh", "max") and not turbo:
            cmd.append("--thinking")
        if full_access or turbo:
            cmd.append("--auto")
        for attached_file in attached_files or []:
            cmd.extend(["--file", attached_file])
        cmd.append(prompt)
    elif chosen == "codex":
        codex_model = effective_model.split("/")[-1]
        if not codex_model.startswith("gpt-"):
            codex_model = "gpt-6-luna"
        sandbox = "danger-full-access" if full_access else "workspace-write"
        cmd = [bin_path, "exec", "-C", str(REPO_ROOT), "-m", codex_model, "-s", sandbox, prompt]
    elif chosen == "agy":
        agy_mode = "auto" if (full_access or turbo) else "accept-edits"
        cmd = [bin_path, "--print", prompt, "--continue", "--effort", effort, "--mode", agy_mode]
        if full_access:
            cmd.append("--dangerously-skip-permissions")
    else:  # claude
        cmd = [bin_path, "-p", prompt, "--effort", effort]
        if full_access:
            cmd.append("--dangerously-skip-permissions")

    proc = subprocess.run(
        cmd,
        cwd=str(REPO_ROOT),
        capture_output=True,
        text=True,
        timeout=timeout,
    )
    if creating_persistent:
        _save_persistent_session_from_list()
    out = (proc.stdout or "") + ("\n" + proc.stderr if proc.stderr else "")
    return proc.returncode, chosen, out.strip()


_TARGET_BG_ASSETS = {
    "CheckIn": "assets/material_pack/inbox/PulseVault/14_lavender_glass_cta_background.png",
    "Freeze": "assets/material_pack/inbox/PulseVault/emerald_split_activity_shell.png",
    "Workout": "assets/material_pack/inbox/PulseVault/ownerpack/purple_pill_dumbbell.png",
    "Attendance": "assets/material_pack/inbox/PulseVault/ownerpack/blue_purple_glass_banner.png",
    "Attend": "assets/material_pack/inbox/PulseVault/14_lavender_glass_cta_background.png",
    "Payment": "assets/material_pack/inbox/PulseVault/ownerpack/red_green_payment_banner.png",
    "Membership": "assets/material_pack/inbox/PulseVault/top_pass_glass_asset.png",
    "Profile": "assets/material_pack/inbox/PulseVault/ashwani_hero_cutout.png",
    "Body": "assets/material_pack/inbox/PulseVault/ownerpack/fitness_athlete_female.png",
}


def _heuristic_response(
    prompt: str,
    target_id: str,
    model_id: str = "google/gemini-4-hydrogen",
    scoped: dict | None = None,
) -> dict:
    if _is_diagnostic_prompt(prompt):
        ctx = (scoped or {}).get("dashboardContext") or {}
        tgt = (scoped or {}).get("target") or {}
        layers = tgt.get("layerStack") or ctx.get("layerStack") or []
        issues = ctx.get("liveLintIssues") or []
        bounds = tgt.get("boundsDp") or {}
        bounds_str = f"{bounds.get('w', '?')}x{bounds.get('h', '?')}dp" if bounds else "full-canvas"
        layer_txt = ", ".join(f"L{l.get('index', i+1)}:{l.get('role')}" for i, l in enumerate(layers[:4])) or "Base layer only"
        issue_txt = "; ".join(str(x) for x in issues[:3]) if issues else "No major lint issue on this card"
        return {
            "summary": (
                f"Screen: {ctx.get('activeModule', 'Member Dashboard')} ({(scoped or {}).get('themeName', 'Pearl')}) · "
                f"Selected: {target_id} [{bounds_str}] · Layers: [{layer_txt}] · Issues: {issue_txt}"
            ),
            "ops": [],
        }
    if _is_conversational(prompt):
        sid = _lookup_persistent_session_id()
        _, arch, comp_tok = _read_compressed_snippet()
        return {
            "summary": (
                f"हाँ, AntiGem Live जुड़ा हुआ है ({model_id})! Target '{target_id}' पर बोलें या लिखें "
                f"(Single Session: {sid or PERSISTENT_SESSION_TITLE} · Compressed Mem: {arch} files / ~{comp_tok} tok)."
            ),
            "ops": [],
        }
    q = prompt.lower().strip()
    ops = []
    if any(k in q for k in ("graphic", "asset", "background", "bg", "integrate", "image", "cutout", "photo", "laga", "acche")):
        base = target_id.split(":")[0]
        chosen = _TARGET_BG_ASSETS.get(base, "assets/material_pack/inbox/PulseVault/checkin_emerald_biometric_clean.png")
        ops.append({"op": "setBgImage", "targetId": target_id, "imageSource": chosen, "fit": 1, "opacity": 0.88})
        ops.append({"op": "setStyle", "targetId": target_id, "borderRadius": 18.0, "borderColor": "#34D399", "borderWidth": 1.4, "blurSigma": 10.0})
    if "glass" in q or "frost" in q:
        ops.append({"op": "setStyle", "targetId": target_id, "blurSigma": 12.0, "borderRadius": 18.0, "borderWidth": 1.2, "borderColor": "#93C5FD"})
    if "clip" in q or "inside" in q or "andar" in q:
        ops.append({"op": "setClip", "targetId": target_id, "clipContent": True})
    if "zoom" in q:
        ops.append({"op": "setImageFx", "targetId": target_id, "imgScale": 1.35, "clipContent": True})
    if "emerald" in q:
        ops.append({"op": "setStyle", "targetId": target_id, "bgColor": "#065F46", "bgGradientEnd": "#10B981", "borderColor": "#34D399"})
    if "bold" in q or "font" in q or "bada" in q:
        ops.append({"op": "setTypography", "targetId": target_id, "fontSizeDelta": 2.5, "fontWeightLevel": 2})
    if "spring" in q or "bounce" in q:
        ops.append({"op": "setSpring", "targetId": target_id, "stiffness": 360.0, "damping": 22.0, "hoverLift": 4.0})
    if "pulse" in q or "shimmer" in q or "glow" in q:
        ops.append({"op": "setMotion", "targetId": target_id, "animType": "shimmer" if "shimmer" in q else ("glow" if "glow" in q else "pulse"), "animSpeed": 1.1})
    if not ops:
        ops.append({"op": "setStyle", "targetId": target_id, "borderRadius": 16.0, "borderColor": "#38BDF8", "borderWidth": 1.4})
    return {"summary": f"AntiGem Applied {len(ops)} ops on {target_id} ({model_id})", "ops": ops}


def _set_job(
    job_id: str,
    *,
    progress: float,
    status: str,
    message: str,
    cli_tool: str = "opencode",
    model_id: str = "google/gemini-4-hydrogen",
    effort: str = "high",
    pushed: bool = False,
    commit_sha: str = "",
    asset_path: str = "",
    output: str = "",
) -> None:
    with _JOBS_LOCK:
        _JOBS[job_id] = {
            "jobId": job_id,
            "progress": progress,
            "status": status,
            "message": message,
            "stage": message,
            "cliTool": cli_tool,
            "modelId": model_id,
            "effort": effort,
            "pushed": pushed,
            "commitSha": commit_sha,
            "assetPath": asset_path,
            "done": status in ("done", "error"),
            "error": message if status == "error" else None,
            "output": output[-1400:] if output else "",
        }


def _execute_code_job(
    job_id: str,
    prompt: str,
    cli_tool: str,
    model_id: str,
    effort: str,
    turbo: bool,
    full_access: bool,
    auto_push: bool,
) -> None:
    try:
        snippet, _, _ = _read_compressed_snippet()
        _set_job(
            job_id,
            progress=0.18,
            status="running",
            message=f"Scanning codebase ({cli_tool} · {model_id} · {effort})...",
            cli_tool=cli_tool,
            model_id=model_id,
            effort=effort,
        )
        full_prompt = (
            "You are running inside BAD GYM Flutter Android repo (/data/user/0/ai.antigem/files/home/projects/bad-gym). "
            "Apply the minimal clean fix requested by the owner, preserve all existing tests, and report what changed.\n"
            f"Compressed History:\n{snippet}\n\nOwner Request: {prompt}"
        )
        rc, chosen, out = _run_cli_prompt(
            cli_tool,
            full_prompt,
            model_id=model_id,
            effort=effort,
            turbo=turbo,
            full_access=full_access,
            timeout=240,
        )
        if rc != 0:
            _set_job(
                job_id,
                progress=1.0,
                status="error",
                message=f"{chosen} exited (rc={rc}): {out[-220:]}",
                cli_tool=chosen,
                model_id=model_id,
                effort=effort,
                output=out,
            )
            return

        _set_job(
            job_id,
            progress=0.68,
            status="running",
            message=f"Formatting Dart sources ({chosen})...",
            cli_tool=chosen,
            model_id=model_id,
            effort=effort,
            output=out,
        )
        subprocess.run(["dart", "format", "lib", "test"], cwd=str(REPO_ROOT), capture_output=True, text=True)

        diff_res = subprocess.run(["git", "status", "--short"], cwd=str(REPO_ROOT), capture_output=True, text=True)
        changed = diff_res.stdout.strip()
        if auto_push and changed:
            _set_job(
                job_id,
                progress=0.84,
                status="running",
                message="Committing & pushing changes to GitHub CI...",
                cli_tool=chosen,
                model_id=model_id,
                effort=effort,
                output=out,
            )
            subprocess.run(["git", "add", "-A"], cwd=str(REPO_ROOT), capture_output=True, text=True)
            subprocess.run(["git", "commit", "-m", f"ai-bridge: {prompt[:48]}"], cwd=str(REPO_ROOT), capture_output=True, text=True)
            push = subprocess.run(["git", "push", "origin", "HEAD"], cwd=str(REPO_ROOT), capture_output=True, text=True)
            if push.returncode != 0:
                _set_job(
                    job_id,
                    progress=1.0,
                    status="error",
                    message=f"Git push failed: {push.stderr[-220:]}",
                    cli_tool=chosen,
                    model_id=model_id,
                    effort=effort,
                    output=out,
                )
                return
            sha_p = subprocess.run(["git", "rev-parse", "--short", "HEAD"], cwd=str(REPO_ROOT), capture_output=True, text=True)
            sha = sha_p.stdout.strip()
            notify_script = REPO_ROOT / "tool" / "ai_notify.sh"
            if notify_script.exists():
                subprocess.run(
                    ["bash", str(notify_script), "--type", "apk_ready", "--title", "AntiGem Code Push Done", "--body", f"{prompt[:65]} ({sha})"],
                    cwd=str(REPO_ROOT),
                    capture_output=True,
                )
            _record_and_compress_context("Repo", prompt, f"Code pushed ({sha})", 1)
            _set_job(
                job_id,
                progress=1.0,
                status="done",
                message="Code updated & pushed to GitHub CI!",
                cli_tool=chosen,
                model_id=model_id,
                effort=effort,
                pushed=True,
                commit_sha=sha,
                output=out,
            )
        else:
            _record_and_compress_context("Repo", prompt, f"Scan done via {chosen}", 0)
            _set_job(
                job_id,
                progress=1.0,
                status="done",
                message="Scan & fix complete (working tree clean).",
                cli_tool=chosen,
                model_id=model_id,
                effort=effort,
                pushed=False,
                output=out,
            )
    except Exception as exc:
        _set_job(job_id, progress=1.0, status="error", message=f"Code task error: {exc}", cli_tool=cli_tool, model_id=model_id, effort=effort)


def _scan_pinterest_inbox(limit: int = 24) -> list[dict]:
    """Scans Android Pinterest, Studio, and Download inbox folders for recent images."""
    scan_dirs = [
        Path("/sdcard/Pictures/Pinterest"),
        Path("/sdcard/Pictures/BADGYM_Studio"),
        Path("/sdcard/Download/BADGYM_ASSETS_INBOX/drop_here"),
        Path("/sdcard/Download/BADGYM_ASSETS_INBOX/from_chat"),
        Path("/sdcard/Download/BADGYM_ASSETS_INBOX/shared_vault"),
        Path("/sdcard/Download"),
        REPO_ROOT / "assets" / "material_pack" / "inbox" / "PulseVault" / "shared_vault",
    ]
    exts = {".png", ".jpg", ".jpeg", ".webp"}
    found = []
    seen = set()
    for folder in scan_dirs:
        if not folder.exists() or not folder.is_dir():
            continue
        try:
            for p in folder.iterdir():
                if not p.is_file() or p.suffix.lower() not in exts:
                    continue
                rp = str(p.resolve())
                if rp in seen:
                    continue
                seen.add(rp)
                st = p.stat()
                found.append((st.st_mtime, p, st.st_size))
        except Exception:
            continue
    found.sort(key=lambda x: -x[0])
    out = []
    for mtime, p, sz in found[:limit]:
        out.append({
            "path": str(p),
            "name": p.name,
            "sizeKb": round(sz / 1024.0, 1),
            "mtime": int(mtime),
        })
    return out


def _execute_pinterest_job(
    job_id: str,
    image_path: str,
    image_url: str,
    image_b64: str,
    prompt: str,
    generate_missing_body: bool,
    cli_tool: str,
    model_id: str,
    effort: str,
) -> None:
    import base64
    import colorsys
    import io
    import urllib.request

    try:
        _set_job(job_id, progress=0.14, status="running", message="Loading Pinterest reference pin...", cli_tool=cli_tool, model_id=model_id, effort=effort)
        from PIL import Image, ImageEnhance, ImageFilter  # type: ignore

        vault_dir = REPO_ROOT / "assets" / "material_pack" / "inbox" / "PulseVault" / "shared_vault"
        vault_dir.mkdir(parents=True, exist_ok=True)
        ts = int(time.time())

        src_img = None
        if image_b64:
            raw_b = base64.b64decode(image_b64.split(",")[-1])
            src_img = Image.open(io.BytesIO(raw_b)).convert("RGBA")
        elif image_path and Path(image_path).exists():
            src_img = Image.open(image_path).convert("RGBA")
        elif image_url.startswith(("http://", "https://")):
            req = urllib.request.Request(image_url, headers={"User-Agent": "Mozilla/5.0"})
            with urllib.request.urlopen(req, timeout=15) as resp:
                src_img = Image.open(io.BytesIO(resp.read())).convert("RGBA")

        if src_img is None:
            _set_job(job_id, progress=1.0, status="error", message="No valid image source supplied for Pinterest extraction.", cli_tool=cli_tool)
            return

        _set_job(job_id, progress=0.32, status="running", message="Upscaling pin & extracting palette / border DNA...", cli_tool=cli_tool, model_id=model_id, effort=effort)
        w, h = src_img.size
        if max(w, h) < 1080:
            scale = min(2.0, 1280.0 / max(1, max(w, h)))
            src_img = src_img.resize((max(64, int(w * scale)), max(64, int(h * scale))), Image.Resampling.LANCZOS)
            src_img = ImageEnhance.Sharpness(src_img).enhance(1.18)

        upscaled_path = vault_dir / f"pin_ref_{ts}.png"
        src_img.save(upscaled_path, "PNG")

        # Extract border/canvas gradient + vibrant accent colors cleanly via PIL
        small = src_img.convert("RGB").resize((64, 64), Image.Resampling.BILINEAR)
        px = list(small.getdata())
        top_band = px[: 64 * 10]
        bot_band = px[-64 * 10 :]

        def _avg_rgb(pts: list[tuple[int, int, int]]) -> tuple[int, int, int]:
            n = max(1, len(pts))
            return (
                sum(c[0] for c in pts) // n,
                sum(c[1] for c in pts) // n,
                sum(c[2] for c in pts) // n,
            )

        def _to_argb(rgb: tuple[int, int, int], alpha: int = 0xFF) -> int:
            return ((alpha & 0xFF) << 24) | ((rgb[0] & 0xFF) << 16) | ((rgb[1] & 0xFF) << 8) | (rgb[2] & 0xFF)

        top_rgb = _avg_rgb(top_band)
        bot_rgb = _avg_rgb(bot_band)
        vibrant = sorted(
            px,
            key=lambda c: colorsys.rgb_to_hsv(c[0] / 255.0, c[1] / 255.0, c[2] / 255.0)[1] * (0.4 + colorsys.rgb_to_hsv(c[0] / 255.0, c[1] / 255.0, c[2] / 255.0)[2]),
            reverse=True,
        )
        accent1 = vibrant[0] if vibrant else (0x00, 0xC4, 0xCC)
        accent2 = vibrant[min(len(vibrant) - 1, len(vibrant) // 8)] if vibrant else (0x7D, 0x2A, 0xE8)
        bg_lum = (0.299 * top_rgb[0] + 0.587 * top_rgb[1] + 0.114 * top_rgb[2]) / 255.0
        is_dark = bg_lum < 0.45

        _set_job(job_id, progress=0.58, status="running", message="Segmenting multi-subject transparent PNG cutouts...", cli_tool=cli_tool, model_id=model_id, effort=effort)

        # Background-distance flood-fill subject cutout (up to 3 zones: full hero + left/right crops)
        sw, sh = src_img.size
        corner_samples = [
            src_img.getpixel((4, 4))[:3],
            src_img.getpixel((sw - 5, 4))[:3],
            src_img.getpixel((4, sh - 5))[:3],
            src_img.getpixel((sw - 5, sh - 5))[:3],
        ]
        bg_ref = _avg_rgb(corner_samples)
        cutout = src_img.copy()
        rgba_data = list(cutout.getdata())
        new_rgba = []
        thresh_sq = 46 * 46
        for r, g, b, a in rgba_data:
            dist_sq = (r - bg_ref[0]) ** 2 + (g - bg_ref[1]) ** 2 + (b - bg_ref[2]) ** 2
            if dist_sq < thresh_sq:
                fade = int(max(0, min(255, (dist_sq / thresh_sq) * 90)))
                new_rgba.append((r, g, b, fade if dist_sq > thresh_sq * 0.6 else 0))
            else:
                new_rgba.append((r, g, b, a))
        cutout.putdata(new_rgba)
        alpha = cutout.split()[3].filter(ImageFilter.GaussianBlur(radius=1.0))
        cutout.putalpha(alpha)
        bbox = cutout.getbbox()
        asset_pack = []
        if bbox:
            hero_cut = cutout.crop(bbox)
            hero_path = vault_dir / f"pin_subject_hero_{ts}.png"
            hero_cut.save(hero_path, "PNG")
            asset_pack.append(str(hero_path))
            # Extract secondary floating zone cutout (top-right / accent element) if distinct
            mid_x = sw // 2
            mid_y = sh // 2
            sub_zones = [
                cutout.crop((0, 0, mid_x, mid_y)),
                cutout.crop((mid_x, 0, sw, mid_y)),
                cutout.crop((mid_x, mid_y, sw, sh)),
            ]
            for idx, z in enumerate(sub_zones, 1):
                zb = z.getbbox()
                if zb and (zb[2] - zb[0]) > 48 and (zb[3] - zb[1]) > 48:
                    sub_p = vault_dir / f"pin_layer_{idx}_{ts}.png"
                    z.crop(zb).save(sub_p, "PNG")
                    asset_pack.append(str(sub_p))
        if not asset_pack:
            asset_pack.append(str(upscaled_path))

        # Optional generative AI completion via Termux CLI (half-body / drops / missing background)
        ai_note = "PIL multi-layer cutout + palette extraction completed."
        if generate_missing_body and cli_tool != "local":
            _set_job(job_id, progress=0.78, status="running", message="Running generative AI asset refinement in Termux...", cli_tool=cli_tool, model_id=model_id, effort=effort)
            cli_prompt = (
                f"Pinterest reference asset reconstruction for '{upscaled_path.name}'. "
                f"User goal: {prompt or 'Extract subject PNGs & match colors/borders'}. "
                f"Extracted cutouts: {asset_pack}. "
                "Report crisp theme swatch & edge completion tips concisely."
            )
            rc, chosen, out = _run_cli_prompt(cli_tool, cli_prompt, model_id=model_id, effort=effort, full_access=True, timeout=60)
            if rc == 0 and out.strip():
                ai_note = out.strip()[-240:]

        theme_dna = {
            "name": f"Pinterest Match #{ts % 1000}",
            "canvasTop": _to_argb(top_rgb),
            "canvasBottom": _to_argb(bot_rgb),
            "accentPrimary": _to_argb(accent1),
            "accentSecondary": _to_argb(accent2),
            "isDark": is_dark,
            "cardSurfaceTop": _to_argb((24, 34, 58), 232) if is_dark else _to_argb((255, 255, 255), 235),
            "cardSurfaceBottom": _to_argb((15, 23, 42), 216) if is_dark else _to_argb((241, 245, 249), 220),
            "cardBorder": _to_argb(accent1, 150),
            "variations": [
                {"id": "exact", "label": "Exact Pin Match", "glass": False, "radiusDelta": 2.0, "borderWidth": 1.4},
                {"id": "liquid_glass", "label": "Liquid Glass FX", "glass": True, "radiusDelta": 6.0, "borderWidth": 1.2},
                {"id": "neon_gym", "label": "High-Contrast Glow", "glass": True, "radiusDelta": 4.0, "borderWidth": 2.0},
            ],
            "assetPack": asset_pack,
            "referencePath": str(upscaled_path),
            "aiNote": ai_note,
        }
        _record_and_compress_context("Pinterest", prompt or "Extract & Rebuild", f"{len(asset_pack)} cutouts ready", 1)
        _set_job(
            job_id,
            progress=1.0,
            status="done",
            message=f"Your design is ready! ({len(asset_pack)} PNG layers + 3 variations)",
            cli_tool=cli_tool,
            model_id=model_id,
            effort=effort,
            asset_path=asset_pack[0],
            result=theme_dna,
        )
    except Exception as exc:
        _set_job(job_id, progress=1.0, status="error", message=f"Pinterest extract failed: {exc}", cli_tool=cli_tool)


def _execute_image_job(
    job_id: str,
    prompt: str,
    target_id: str,
    asset_path: str,
    fine_tune_mode: str,
    cli_tool: str,
    model_id: str,
    effort: str,
) -> None:
    try:
        _set_job(job_id, progress=0.22, status="running", message=f"Processing {fine_tune_mode} art for {target_id}...", cli_tool=cli_tool, model_id=model_id, effort=effort)
        resolved_out = ""
        src_candidate = Path(asset_path)
        if not src_candidate.is_absolute() and asset_path:
            src_candidate = REPO_ROOT / asset_path
        if asset_path and src_candidate.exists():
            try:
                from PIL import Image, ImageEnhance  # type: ignore

                img = Image.open(src_candidate).convert("RGBA")
                img = ImageEnhance.Contrast(img).enhance(1.14)
                img = ImageEnhance.Sharpness(img).enhance(1.25)
                img = ImageEnhance.Color(img).enhance(1.12)
                vault_dir = REPO_ROOT / "assets" / "material_pack" / "inbox" / "PulseVault" / "shared_vault"
                vault_dir.mkdir(parents=True, exist_ok=True)
                out_name = f"tuned_{target_id.lower().replace(':', '_')}_{int(time.time())}.png"
                out_file = vault_dir / out_name
                img.save(out_file, "PNG")
                resolved_out = str(out_file.relative_to(REPO_ROOT))
            except Exception:
                resolved_out = ""

        cli_prompt = (
            f"Studio image '{fine_tune_mode}' on '{target_id}'. Prompt: {prompt}. "
            f"Source: {asset_path or 'none'}. Fine-tuned PNG: {resolved_out or 'pending'}. "
            "Wire cleanly into PulseVault / studio_default_design.json."
        )
        rc, chosen, out = _run_cli_prompt(cli_tool, cli_prompt, model_id=model_id, effort=effort, full_access=True, timeout=180)
        sync_script = REPO_ROOT / "tool" / "sync_shared_vault.sh"
        if sync_script.exists():
            subprocess.run(["bash", str(sync_script)], cwd=str(REPO_ROOT), capture_output=True)

        _record_and_compress_context(target_id, prompt, f"Art {fine_tune_mode} -> {resolved_out or chosen}", 1)
        _set_job(
            job_id,
            progress=1.0,
            status="done" if rc == 0 or resolved_out else "error",
            message=(f"Art {fine_tune_mode} ready ({resolved_out or chosen})" if (rc == 0 or resolved_out) else f"Art CLI rc={rc}: {out[-180:]}"),
            cli_tool=chosen,
            model_id=model_id,
            effort=effort,
            asset_path=resolved_out,
            output=out,
        )
    except Exception as exc:
        _set_job(job_id, progress=1.0, status="error", message=f"Image task error: {exc}", cli_tool=cli_tool, model_id=model_id, effort=effort)


def _execute_apk_build_job(job_id: str, spec_json: str, note: str) -> None:
    try:
        _set_job(job_id, progress=0.10, status="running", message="Saving live DESIGN_IR & bumping versionCode...", cli_tool="gh")
        if spec_json.strip():
            out_file = REPO_ROOT / "assets" / "studio_default_design.json"
            out_file.write_text(spec_json, encoding="utf-8")

        old_ver, new_ver = _bump_pubspec_build()
        subprocess.run(["dart", "format", "lib", "test"], cwd=str(REPO_ROOT), capture_output=True, text=True)
        subprocess.run(["git", "add", "-A"], cwd=str(REPO_ROOT), capture_output=True, text=True)
        msg = f"b{new_ver.split('+')[-1]}: finalize live studio design ({note[:40]})"
        subprocess.run(["git", "commit", "-m", msg], cwd=str(REPO_ROOT), capture_output=True, text=True)
        sha_p = subprocess.run(["git", "rev-parse", "--short", "HEAD"], cwd=str(REPO_ROOT), capture_output=True, text=True)
        short_sha = sha_p.stdout.strip()

        _set_job(job_id, progress=0.25, status="running", message=f"Pushing {new_ver} ({short_sha}) to GitHub CI...", cli_tool="gh", commit_sha=short_sha)
        push = subprocess.run(["git", "push", "origin", "HEAD"], cwd=str(REPO_ROOT), capture_output=True, text=True)
        if push.returncode != 0:
            _set_job(job_id, progress=1.0, status="error", message=f"Push failed: {push.stderr[-200:]}", cli_tool="gh")
            return

        _set_job(job_id, progress=0.45, status="running", message=f"Waiting for CI APK build ({new_ver})...", cli_tool="gh", pushed=True, commit_sha=short_sha)
        run_id = ""
        for _ in range(10):
            r = subprocess.run(
                ["gh", "run", "list", "--branch", "grok/purple-neon-member-dashboard", "--limit", "3", "--json", "databaseId,headSha", "--jq", f'.[] | select(.headSha | startswith("{short_sha}")) | .databaseId'],
                cwd=str(REPO_ROOT),
                capture_output=True,
                text=True,
            )
            if r.stdout.strip():
                run_id = r.stdout.strip().splitlines()[0]
                break
            time.sleep(3)

        if not run_id:
            _set_job(job_id, progress=1.0, status="error", message="Could not locate triggered GitHub CI run", cli_tool="gh", pushed=True, commit_sha=short_sha)
            return

        watch = subprocess.run(["gh", "run", "watch", run_id, "--exit-status"], cwd=str(REPO_ROOT), capture_output=True, text=True, timeout=540)
        if watch.returncode != 0:
            _set_job(job_id, progress=1.0, status="error", message=f"CI build failed (run {run_id})", cli_tool="gh", pushed=True, commit_sha=short_sha, output=watch.stdout[-600:])
            return

        _set_job(job_id, progress=0.82, status="running", message=f"Downloading & installing {new_ver} APK...", cli_tool="gh", pushed=True, commit_sha=short_sha)
        subprocess.run(["bash", "tool/clean_install_apk.sh", "--clean-only"], cwd=str(REPO_ROOT), capture_output=True)
        with tempfile.TemporaryDirectory() as tmpdir:
            dl = subprocess.run(["gh", "release", "download", "latest-qa", "--pattern", "app-release.apk*", "--dir", tmpdir], cwd=str(REPO_ROOT), capture_output=True, text=True)
            if dl.returncode != 0:
                _set_job(job_id, progress=1.0, status="error", message=f"APK download failed: {dl.stderr[-180:]}", cli_tool="gh", pushed=True, commit_sha=short_sha)
                return
            apk_path = Path(tmpdir) / "app-release.apk"
            install = subprocess.run(["bash", "tool/clean_install_apk.sh", str(apk_path), new_ver, short_sha], cwd=str(REPO_ROOT), capture_output=True, text=True)
            if install.returncode != 0:
                _set_job(job_id, progress=1.0, status="error", message=f"APK stage/install error: {install.stderr[-180:]}", cli_tool="gh", pushed=True, commit_sha=short_sha)
                return

        _set_job(job_id, progress=1.0, status="done", message=f"APK {old_ver} -> {new_ver} Ready & Installer Launched!", cli_tool="gh", pushed=True, commit_sha=short_sha)
    except Exception as exc:
        _set_job(job_id, progress=1.0, status="error", message=f"APK build error: {exc}", cli_tool="gh")


class BridgeHandler(BaseHTTPRequestHandler):
    def log_message(self, format: str, *args) -> None:
        return

    def _read_body(self) -> str:
        te = (self.headers.get("Transfer-Encoding") or "").lower()
        if "chunked" in te:
            buf = bytearray()
            while True:
                size_line = self.rfile.readline()
                if not size_line:
                    break
                size_str = size_line.split(b";", 1)[0].strip()
                if not size_str:
                    continue
                size = int(size_str, 16)
                if size == 0:
                    # Consume trailing CRLF after final 0-size chunk
                    self.rfile.readline()
                    break
                buf.extend(self.rfile.read(size))
                self.rfile.read(2)  # CRLF
            return buf.decode("utf-8", errors="replace") or "{}"
        length = int(self.headers.get("Content-Length", "0") or "0")
        if length <= 0:
            return "{}"
        return self.rfile.read(length).decode("utf-8", errors="replace")

    def _send_json(self, code: int, payload: dict) -> None:
        raw = json.dumps(payload).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(raw)))
        self.end_headers()
        self.wfile.write(raw)

    def _handle_websocket(self, room_id: str) -> None:
        key = self.headers.get("Sec-WebSocket-Key")
        if not key:
            self._send_json(400, {"error": "Missing Sec-WebSocket-Key"})
            return
        accept = base64.b64encode(hashlib.sha1((key.strip() + WS_GUID).encode("utf-8")).digest()).decode("ascii")
        self.send_response(101, "Switching Protocols")
        self.send_header("Upgrade", "websocket")
        self.send_header("Connection", "Upgrade")
        self.send_header("Sec-WebSocket-Accept", accept)
        self.end_headers()

        conn = self.connection
        with _ROOMS_LOCK:
            _ROOMS.setdefault(room_id, set()).add(conn)
            replay = list(_ROOM_HISTORY.get(room_id, []))[-10:]
        for old_msg in replay:
            try:
                conn.sendall(_ws_encode_text(old_msg))
            except OSError:
                break

        try:
            while True:
                msg = _ws_recv_frame(conn)
                if msg is None:
                    break
                if not msg:
                    continue
                frame = _ws_encode_text(msg)
                with _ROOMS_LOCK:
                    if '"patch"' in msg or '"decision"' in msg:
                        hist = _ROOM_HISTORY.setdefault(room_id, [])
                        hist.append(msg)
                        if len(hist) > 40:
                            del hist[: len(hist) - 40]
                    peers = list(_ROOMS.get(room_id, set()))
                for peer in peers:
                    if peer is conn:
                        continue
                    try:
                        peer.sendall(frame)
                    except OSError:
                        pass
        finally:
            with _ROOMS_LOCK:
                room_set = _ROOMS.get(room_id)
                if room_set is not None:
                    room_set.discard(conn)

    def do_GET(self) -> None:
        parsed = urllib.parse.urlparse(self.path)
        if parsed.path == "/collab":
            qs = urllib.parse.parse_qs(parsed.query)
            room = (qs.get("room") or ["badgym-team-1"])[0]
            self._handle_websocket(room)
            return
        if parsed.path == "/models":
            models = _discover_live_models(force="refresh=1" in parsed.query)
            self._send_json(200, {"models": models, "count": len(models)})
            return
        if parsed.path == "/telemetry":
            self._send_json(200, _read_telemetry())
            return
        if parsed.path == "/context":
            snippet, arch, comp_tok = _read_compressed_snippet()
            self._send_json(200, {"archivedFiles": arch, "compressedTokens": comp_tok, "snippet": snippet})
            return
        if parsed.path == "/health":
            with _ROOMS_LOCK:
                room_counts = {k: len(v) for k, v in _ROOMS.items() if v}
            telem = _read_telemetry(fast=True)
            with _MODEL_CACHE_LOCK:
                fast_models = list(_MODEL_CACHE["models"]) or list(CURATED_FLAGSHIP_MODELS)
            self._send_json(
                200,
                {
                    "status": "ok",
                    "ok": True,
                    "protocol": "badgym.termux_bridge/v6",
                    "tools": telem["tools"],
                    "telemetry": telem,
                    "models": fast_models[:24],
                    "activeRooms": room_counts,
                },
            )
            return
        if parsed.path in ("/vision-agent/status", "/noca/status"):
            import pluggable_vision_agent as _pva
            import noca_continuous_supervisor as _ncs

            st = _pva.get_agent_status()
            st["supervisor"] = _ncs.get_org_chart().get("supervisor")
            self._send_json(200, st)
            return
        if parsed.path == "/noca/org":
            import noca_continuous_supervisor as _ncs

            self._send_json(200, _ncs.get_org_chart())
            return
        if parsed.path in ("/vision-agent/models", "/noca/models"):
            import pluggable_vision_agent as _pva

            self._send_json(200, {"ok": True, "models": _pva.list_pluggable_models()})
            return
        if parsed.path == "/noca/roles":
            import pluggable_vision_agent as _pva

            self._send_json(200, {"ok": True, "roles": _pva.load_noca_roles()})
            return
        if parsed.path == "/noca/toml":
            import pluggable_vision_agent as _pva

            toml_p = _pva.write_noca_agent_toml()
            self._send_json(200, {"ok": True, "path": str(toml_p), "toml": toml_p.read_text(encoding="utf-8")})
            return
        if parsed.path == "/models/quota":
            import model_quota_prober as _mqp

            self._send_json(200, _mqp.get_cached_quota())
            return
        if parsed.path == "/studio/learning":
            import studio_learning_db as _sldb

            self._send_json(200, _sldb.query_learning_summary())
            return
        if parsed.path == "/brain/stats":
            import local_brain_trainer as _lbt

            self._send_json(200, _lbt.get_train_stats())
            return
        if parsed.path.startswith("/studio/command/"):
            import autonomous_tool_optimizer as _ato

            jid = parsed.path.split("/studio/command/", 1)[1].strip("/")
            st = _ato.get_job_status(jid)
            self._send_json(200 if st else 404, st or {"ok": False, "error": "Unknown jobId"})
            return
        if parsed.path == "/v1/models":
            import pluggable_vision_agent as _pva

            data_list = [{"id": m["model_id"], "key": m["key"], "object": "model"} for m in _pva.list_pluggable_models()]
            self._send_json(200, {"object": "list", "data": data_list})
            return
        if parsed.path == "/pinterest-inbox":
            self._send_json(200, {"images": _scan_pinterest_inbox()})
            return
        if parsed.path == "/ecosystem/tools":
            import tool_registry as _tr

            qs = urllib.parse.parse_qs(parsed.query)
            q = (qs.get("q") or [""])[0]
            self._send_json(200, {"ok": True, "tools": _tr.search_tools(q)})
            return
        if parsed.path == "/ecosystem/memory":
            import ai_repo_db as _ard

            qs = urllib.parse.parse_qs(parsed.query)
            q = (qs.get("q") or [""])[0]
            self._send_json(200, {"ok": True, "procedures": _ard.find_learned_procedures(q)})
            return
        if parsed.path == "/ecosystem/preferences":
            import preference_memory as _pm

            qs = urllib.parse.parse_qs(parsed.query)
            cat = (qs.get("category") or [None])[0]
            self._send_json(200, {"ok": True, "preferences": _pm.list_preferences(cat)})
            return
        if parsed.path == "/ecosystem/curiosity":
            import curiosity_engine as _ce

            self._send_json(200, {"ok": True, "candidates": _ce.generate_curiosity_candidates()})
            return
        if parsed.path == "/ecosystem/rag":
            import local_rag_engine as _lre

            qs = urllib.parse.parse_qs(parsed.query)
            q = (qs.get("q") or ["PassFrame border contrast"])[0]
            self._send_json(200, _lre.retrieve_rag_context(q))
            return
        if parsed.path == "/ecosystem/skills":
            import skill_evolution_engine as _see

            qs = urllib.parse.parse_qs(parsed.query)
            st = (qs.get("status") or [None])[0]
            self._send_json(200, {"ok": True, "skills": _see.list_skills(st)})
            return
        if parsed.path == "/ecosystem/guards":
            import skill_evolution_engine as _see

            self._send_json(200, {"ok": True, "guards": _see.list_guard_rules(True)})
            return
        if parsed.path == "/ecosystem/screencast-status":
            import live_vision_screencast as _lvs

            self._send_json(200, _lvs.get_status())
            return
        if parsed.path == "/swarm/status":
            import sqlite3 as _sq
            import swarm_manager as _sm

            _sm.DB_PATH.parent.mkdir(parents=True, exist_ok=True)
            _conn = _sq.connect(_sm.DB_PATH)
            try:
                self._send_json(200, _sm.get_swarm_status(_conn))
            finally:
                _conn.close()
            return
        if parsed.path == "/swarm/adapters":
            from dataclasses import asdict as _asdict
            import swarm_cli_adapter as _sca

            self._send_json(200, {"adapters": [_asdict(p) for p in _sca.probe_adapters()]})
            return
        if parsed.path == "/swarm/hygiene":
            import hygiene_guard as _hg

            self._send_json(200, _hg.audit_hygiene())
            return
        if parsed.path == "/swarm/boss/status":
            import chatgpt_boss as _cb

            self._send_json(
                200,
                {
                    "ok": True,
                    "workers": _cb.worker_readiness(),
                    "recent_missions": _cb.recent_missions(8),
                },
            )
            return
        if parsed.path == "/swarm/council/status":
            import ai_council as _ac

            qs = urllib.parse.parse_qs(parsed.query)
            sid = (qs.get("session_id") or [None])[0]
            self._send_json(200, _ac.get_session_status(sid))
            return
        if parsed.path == "/pinterest-companion":
            import sqlite3 as _sq
            import pinterest_companion as _pc
            import swarm_manager as _sm

            _sm.DB_PATH.parent.mkdir(parents=True, exist_ok=True)
            _conn = _sq.connect(_sm.DB_PATH)
            try:
                self._send_json(200, _pc.scan_companion_folders(_conn, limit=15, write_feed=True))
            finally:
                _conn.close()
            return
        if parsed.path.startswith("/job/"):
            job_id = parsed.path.split("/job/", 1)[1]
            with _JOBS_LOCK:
                job = _JOBS.get(job_id)
            if job is None:
                self._send_json(404, {"error": "Job not found"})
            else:
                self._send_json(200, job)
            return
        self._send_json(404, {"error": "Not found"})

    def do_POST(self) -> None:
        client_ip = self.client_address[0] if self.client_address else ""
        if not is_authorized_request(client_ip, self.headers.get("Authorization")):
            self._send_json(401, {"ok": False, "error": "Unauthorized: valid Bearer token required"})
            return
        body = self._read_body()
        try:
            data = json.loads(body)
        except json.JSONDecodeError:
            self._send_json(400, {"error": "Invalid JSON body"})
            return

        if self.path == "/sync-ir":
            spec = data.get("specJson", "")
            out_file = REPO_ROOT / "assets" / "studio_default_design.json"
            if isinstance(spec, str) and spec.strip():
                out_file.write_text(spec, encoding="utf-8")
                self._send_json(200, {"saved": str(out_file), "bytes": len(spec)})
            else:
                self._send_json(400, {"error": "Empty specJson"})
            return

        if self.path == "/code-task":
            prompt = (data.get("prompt") or "").strip()
            if not prompt:
                self._send_json(400, {"error": "Empty code task prompt"})
                return
            cli_tool = data.get("cliTool", "auto")
            model_id = data.get("modelId", "google/gemini-4-hydrogen")
            effort = data.get("effort", "high")
            turbo = bool(data.get("turbo", False))
            full_access = bool(data.get("fullAccess", True))
            auto_push = bool(data.get("autoPush", False))
            job_id = f"job_{int(time.time() * 1000)}"
            _set_job(job_id, progress=0.05, status="queued", message="Queued in AntiGem Termux...", cli_tool=cli_tool, model_id=model_id, effort=effort)
            threading.Thread(target=_execute_code_job, args=(job_id, prompt, cli_tool, model_id, effort, turbo, full_access, auto_push), daemon=True).start()
            self._send_json(202, {"jobId": job_id, "cliTool": cli_tool, "modelId": model_id})
            return

        if self.path == "/swarm/wake":
            import sqlite3 as _sq
            import swarm_manager as _sm

            goal = (data.get("goal") or "audit studio").strip()
            _sm.DB_PATH.parent.mkdir(parents=True, exist_ok=True)
            _conn = _sq.connect(_sm.DB_PATH)
            try:
                self._send_json(200, _sm.wake_swarm_for_goal(_conn, goal))
            finally:
                _conn.close()
            return

        if self.path == "/swarm/taste":
            import sqlite3 as _sq
            import swarm_manager as _sm

            _sm.DB_PATH.parent.mkdir(parents=True, exist_ok=True)
            _conn = _sq.connect(_sm.DB_PATH)
            try:
                tags = data.get("tags") or []
                if isinstance(tags, str):
                    tags = [t.strip() for t in tags.split(",") if t.strip()]
                self._send_json(
                    200,
                    _sm.record_taste_feedback(
                        _conn,
                        str(data.get("itemRef") or "pin"),
                        str(data.get("action") or "apply"),
                        tags,
                    ),
                )
            finally:
                _conn.close()
            return

        if self.path == "/swarm/dispatch":
            import sqlite3 as _sq
            import swarm_cli_adapter as _sca
            import swarm_manager as _sm

            goal = (data.get("goal") or "audit studio").strip()
            cap = (data.get("cap") or "code").strip()
            live = bool(data.get("live", False))
            task_id = str(data.get("taskId") or f"bridge_{int(time.time() * 1000)}")
            _sm.DB_PATH.parent.mkdir(parents=True, exist_ok=True)
            _conn = _sq.connect(_sm.DB_PATH)
            try:
                self._send_json(
                    200,
                    _sca.dispatch_with_adapters(_conn, task_id, goal, cap, live=live),
                )
            finally:
                _conn.close()
            return

        if self.path == "/blueprint/draft":
            import skill_scout_forge as _ssf

            res = _ssf.draft_feature_blueprint(
                name=str(data.get("name") or ""),
                license_id=str(data.get("license") or ""),
                source=str(data.get("source") or "internal"),
                summary=str(data.get("summary") or ""),
                write_file=True,
            )
            self._send_json(200 if res.get("ok") else 400, res)
            return

        if self.path == "/swarm/director/h2r":
            import live_swarm_director as _lsd

            target_url = str(data.get("agentUrl") or _lsd.DEFAULT_AGENT)
            h = _lsd._is_app_live(target_url)
            if h is None:
                self._send_json(503, {"ok": False, "error": "Open 283 BADGYM so :8766 is live first."})
                return
            threading.Thread(
                target=_lsd.apply_ninja_h2r_live,
                args=(target_url,),
                daemon=True,
            ).start()
            self._send_json(202, {"ok": True, "started": True, "theme": "Ninja H2R"})
            return

        if self.path == "/swarm/full-audit":
            import full_studio_swarm_runner as _fssr

            target_url = str(data.get("agentUrl") or _fssr.DEFAULT_AGENT)
            threading.Thread(
                target=_fssr.run_full_studio_swarm,
                kwargs={"base_url": target_url, "step_delay": float(data.get("delay", 0.55))},
                daemon=True,
            ).start()
            self._send_json(202, {"ok": True, "started": True, "mode": "programmatic_zero_screenshot"})
            return

        if self.path == "/ecosystem/tools/sandbox":
            import sandbox_tool_runner as _str

            res = _str.validate_in_sandbox(
                name=str(data.get("name") or ""),
                code=str(data.get("code") or ""),
                test_code=str(data.get("testCode") or ""),
                license_id=str(data.get("license") or "MIT"),
                permissions=str(data.get("permissions") or "read_only"),
                owner_approved=bool(data.get("ownerApproved", False)),
            )
            self._send_json(200 if res.get("ok") else 400, res)
            return

        if self.path == "/ecosystem/vision-diff":
            import vision_region_diff as _vrd
            import screen_vision_engine as _sve

            mode = str(data.get("mode") or "crop")
            if mode == "compare":
                res = _vrd.compare_regions(str(data.get("before") or ""), str(data.get("after") or ""))
            elif mode == "region_ssim":
                res = _sve.grid_ssim_compare(str(data.get("before") or ""), str(data.get("after") or ""))
            elif mode == "audit_screen":
                res = _sve.audit_screen_with_spatial_map(
                    str(data.get("image") or ""),
                    data.get("spatialMap") if isinstance(data.get("spatialMap"), dict) else {},
                    out_crop_dir=data.get("outCropDir"),
                )
            elif mode == "verify_pair":
                res = _sve.verify_before_after(
                    str(data.get("before") or ""),
                    str(data.get("after") or ""),
                    data.get("beforeMap") if isinstance(data.get("beforeMap"), dict) else None,
                    data.get("afterMap") if isinstance(data.get("afterMap"), dict) else None,
                    target_id=data.get("targetId"),
                )
            else:
                res = _vrd.crop_region(
                    str(data.get("image") or ""),
                    str(data.get("out") or ""),
                    x=int(data.get("x") or 0),
                    y=int(data.get("y") or 0),
                    w=int(data.get("w") or 100),
                    h=int(data.get("h") or 100),
                    dpr=float(data.get("dpr") or 3.0),
                )
            self._send_json(200 if res.get("ok") else 400, res)
            return

        if self.path in ("/vision-agent/step", "/noca/step"):
            import pluggable_vision_agent as _pva

            res = _pva.run_vision_step(
                goal=str(data.get("goal") or "Observe screen & polish UI cleanly"),
                model_key=str(data.get("model") or ""),
                agent_url=str(data.get("agentUrl") or _pva.DEFAULT_AGENT),
                allow_adb=bool(data.get("allowAdb", False)),
                allow_web=bool(data.get("allowWeb", False)),
                dry_run=bool(data.get("dryRun", False)),
            )
            self._send_json(200 if res.get("ok") else 400, res)
            return

        if self.path == "/noca/roles":
            import pluggable_vision_agent as _pva

            res = _pva.save_noca_roles(
                data.get("roles") if isinstance(data.get("roles"), dict) else data
            )
            _pva.write_noca_agent_toml()
            self._send_json(200, res)
            return

        if self.path == "/v1/chat/completions":
            import pluggable_vision_agent as _pva

            self._send_json(200, _pva.openai_chat_completion(data if isinstance(data, dict) else {}))
            return

        if self.path == "/models/quota/probe":
            import model_quota_prober as _mqp

            live_keys = data.get("liveKeys") if isinstance(data.get("liveKeys"), list) else None
            self._send_json(200, _mqp.probe_all_models(live_keys=[str(k) for k in live_keys] if live_keys else None))
            return

        if self.path == "/studio/telemetry":
            import studio_learning_db as _sldb

            if data.get("kind") == "experiment":
                res = _sldb.record_value_experiment(
                    element_id=str(data.get("elementId") or "PassFrame"),
                    param_name=str(data.get("paramName") or "borderRadius"),
                    prev_val=float(data.get("prevVal") or 0.0),
                    new_val=float(data.get("newVal") or 0.0),
                    contrast_before=float(data.get("contrastBefore") or 0.0),
                    contrast_after=float(data.get("contrastAfter") or 0.0),
                    overlaps_before=int(data.get("overlapsBefore") or 0),
                    overlaps_after=int(data.get("overlapsAfter") or 0),
                    zoom_scale=float(data.get("zoomScale") or 1.0),
                    verdict=str(data.get("verdict") or "pass"),
                    why_reason=str(data.get("whyReason") or "Studio live mutation"),
                    model_id=str(data.get("modelId") or "studio"),
                )
            else:
                res = _sldb.record_tool_usage(
                    tool_id=str(data.get("toolId") or ""),
                    surface=str(data.get("surface") or "contextual_bar"),
                    hops=int(data.get("hops") or 1),
                    scroll_clip=bool(data.get("scrollClip", False)),
                )
            self._send_json(200 if res.get("ok") else 400, res)
            return

        if self.path == "/studio/command":
            import autonomous_tool_optimizer as _ato

            res = _ato.dispatch_studio_command(
                str(data.get("goal") or ""),
                agent_url=str(data.get("agentUrl") or _ato.DEFAULT_AGENT),
                async_mode=bool(data.get("async", True)),
                dry_run=bool(data.get("dryRun", False)),
            )
            self._send_json(202 if res.get("accepted") else (200 if res.get("ok") else 400), res)
            return

        if self.path == "/studio/optimize-tools":
            import autonomous_tool_optimizer as _ato

            try:
                res = _ato.run_tool_and_slider_sweep(
                    agent_url=str(data.get("agentUrl") or _ato.DEFAULT_AGENT),
                    goal=str(data.get("goal") or "Full autonomous tool, slider & zoom audit"),
                    include_vision=bool(data.get("includeVision", True)),
                )
                self._send_json(200 if res.get("ok") else 500, res)
            except Exception as exc:
                self._send_json(503, {"ok": False, "error": str(exc)})
            return

        if self.path in ("/vision-agent/start", "/noca/start"):
            import noca_continuous_supervisor as _ncs

            raw_council = data.get("council")
            council = [str(m) for m in raw_council] if isinstance(raw_council, list) else None
            res = _ncs.start_continuous_supervisor(
                goal=str(data.get("goal") or "Continuously monitor live Studio screen, fix UI/layout issues, and report clean diffs"),
                interval_sec=float(data.get("intervalSec", 3.0)),
                max_steps=int(data.get("maxSteps", 0 if data.get("alwaysOn") else 30)),
                always_on=bool(data.get("alwaysOn", False)),
                council=council,
                agent_url=str(data.get("agentUrl") or _ncs.DEFAULT_AGENT),
            )
            self._send_json(200, res)
            return

        if self.path == "/noca/tick":
            import noca_continuous_supervisor as _ncs

            res = _ncs.run_continuous_cycle(
                goal=str(data.get("goal") or "Single NOCA continuous tick"),
                agent_url=str(data.get("agentUrl") or _ncs.DEFAULT_AGENT),
                force=bool(data.get("force", True)),
                dry_run=bool(data.get("dryRun", False)),
            )
            self._send_json(200, res)
            return

        if self.path == "/noca/human-optimize":
            import noca_continuous_supervisor as _ncs

            res = _ncs.run_human_optimize_session(
                goal=str(data.get("goal") or "Observe live Studio UI, control cursors & fix all contrast/design issues until clean"),
                agent_url=str(data.get("agentUrl") or _ncs.DEFAULT_AGENT),
                model_key=str(data.get("model") or "nemotron-super-vl"),
                max_rounds=int(data.get("maxRounds", 4)),
                allow_adb=bool(data.get("allowAdb", True)),
            )
            self._send_json(200 if res.get("ok") else 400, res)
            return

        if self.path == "/noca/stitch-loop":
            import noca_continuous_supervisor as _ncs

            res = _ncs.run_stitch_collab_session(
                goal=str(data.get("goal") or "Polish dashboard contrast, spacing & glass rim craft"),
                agent_url=str(data.get("agentUrl") or _ncs.DEFAULT_AGENT),
                model_key=str(data.get("model") or data.get("modelKey") or "muse-ember"),
                max_cycles=int(data.get("maxCycles", 3)),
                allow_adb=bool(data.get("allowAdb", True)),
            )
            self._send_json(200 if res.get("ok") else 400, res)
            return

        if self.path == "/brain/query":
            import local_brain_trainer as _lbt

            res = _lbt.query_local_brain(
                query=str(data.get("query") or ""),
                kind=str(data.get("kind") or "all"),
                limit=int(data.get("limit") or 5),
            )
            self._send_json(200, res)
            return

        if self.path == "/brain/train":
            import local_brain_trainer as _lbt

            res = _lbt.train_from_event(
                prompt=str(data.get("prompt") or ""),
                target_element=str(data.get("targetElement") or data.get("target_element") or "PassFrame"),
                action_op=str(data.get("actionOp") or data.get("action_op") or "dp_edit"),
                params=data.get("params") if isinstance(data.get("params"), dict) else {},
                contrast_before=float(data.get("contrastBefore") or data.get("contrast_before") or 0.0),
                contrast_after=float(data.get("contrastAfter") or data.get("contrast_after") or 0.0),
                overlaps_before=int(data.get("overlapsBefore") or data.get("overlaps_before") or 0),
                overlaps_after=int(data.get("overlapsAfter") or data.get("overlaps_after") or 0),
                rolled_back=bool(data.get("rolledBack") if "rolledBack" in data else data.get("rolled_back", False)),
                model_id=str(data.get("modelId") or data.get("model_id") or "local"),
            )
            self._send_json(200 if res.get("ok") else 400, res)
            return

        if self.path in ("/vision-agent/stop", "/noca/stop"):
            import noca_continuous_supervisor as _ncs
            import pluggable_vision_agent as _pva

            _pva.stop_continuous_loop()
            self._send_json(200, _ncs.stop_continuous_supervisor())
            return

        if self.path == "/ecosystem/screencast-tick":
            import live_vision_screencast as _lvs

            res = _lvs.process_screencast_tick(data if isinstance(data, dict) else {})
            self._send_json(200 if res.get("ok") else 400, res)
            return
        if self.path == "/ecosystem/memory/learn":
            import skill_evolution_engine as _see

            evo = _see.record_and_evolve(data if isinstance(data, dict) else {})
            res = dict(evo.get("procedure") or {})
            res["evolution"] = evo
            self._send_json(200, res)
            return

        if self.path == "/ecosystem/run":
            import autonomous_ecosystem_runner as _aer

            goal = str(data.get("goal") or "").strip()
            if not goal:
                self._send_json(400, {"ok": False, "error": "Provide 'goal'"})
                return
            agent_url = str(data.get("agentUrl") or _aer.DEFAULT_AGENT)
            res = _aer.run_autonomous_goal(goal, agent_url=agent_url, dry_run=bool(data.get("dryRun", False)))
            self._send_json(200 if res.get("ok") else 502, res)
            return

        if self.path == "/ecosystem/preferences":
            import preference_memory as _pm

            if data.get("action") == "forget":
                res = _pm.forget_preference(str(data.get("id") or ""))
            else:
                res = _pm.store_preference(
                    category=str(data.get("category") or "visual"),
                    pref_key=str(data.get("prefKey") or ""),
                    value_summary=str(data.get("valueSummary") or ""),
                    evidence_ref=str(data.get("evidenceRef") or "bridge"),
                    source=str(data.get("source") or "bridge"),
                    confidence=float(data.get("confidence") or 0.75),
                    is_private_browsing=bool(data.get("isPrivate", False)),
                    approved=bool(data.get("approved", True)),
                )
            self._send_json(200 if res.get("ok") else 400, res)
            return

        if self.path == "/ecosystem/observe":
            import browser_observer as _bo

            res = _bo.observe_event(
                opt_in=bool(data.get("optIn", False)),
                domain=str(data.get("domain") or ""),
                item_title=str(data.get("itemTitle") or ""),
                dwell_ms=int(data.get("dwellMs") or 0),
                approved=bool(data.get("approved", False)),
                is_private=bool(data.get("isPrivate", False)),
                style_tags=list(data.get("styleTags") or []),
            )
            self._send_json(200 if res.get("ok") else 403, res)
            return

        if self.path == "/ecosystem/curiosity/answer":
            import curiosity_engine as _ce

            res = _ce.answer_curiosity_question(
                str(data.get("dedupeKey") or ""),
                str(data.get("reply") or ""),
                by_voice=bool(data.get("byVoice", False)),
            )
            self._send_json(200 if res.get("ok") else 404, res)
            return

        if self.path == "/ecosystem/research":
            import design_researcher as _dr

            res = _dr.run_design_research(
                feature_name=str(data.get("featureName") or ""),
                domain=str(data.get("domain") or "flutter.dev"),
                reference_title=str(data.get("referenceTitle") or "Reference"),
                summary=str(data.get("summary") or "Research specification"),
                license_id=str(data.get("license") or "MIT"),
            )
            self._send_json(200 if res.get("ok") else 400, res)
            return

        if self.path == "/ecosystem/dataset-export":
            import dataset_exporter as _de

            res = _de.export_curated_lora_dataset(
                base_model=str(data.get("baseModel") or "Qwen/Qwen2.5-3B-Instruct"),
                lora_rank=int(data.get("loraRank") or 8),
                allow_training_export=bool(data.get("allowTrainingExport", False)),
            )
            self._send_json(200 if res.get("ok") else 403, res)
            return

        if self.path == "/ecosystem/reconstruct-verify":
            import reference_reconstruct as _rr

            res = _rr.compare_reference_to_design(
                str(data.get("ref") or ""),
                str(data.get("design") or ""),
                expected_w=data.get("expectedW"),
                expected_h=data.get("expectedH"),
            )
            self._send_json(200 if res.get("ok") else 400, res)
            return

        if self.path == "/swarm/boss/run":
            import chatgpt_boss as _cb

            goal = str(data.get("goal") or "").strip()
            plan_text = data.get("plan_text")
            if not goal and not plan_text:
                self._send_json(400, {"ok": False, "error": "Provide 'goal' or 'plan_text'"})
                return
            live = bool(data.get("live", False))
            boss_model = str(data.get("boss_model") or "")
            default_agy_model = str(data.get("default_agy_model") or "gemini-4-hydrogen")
            default_effort = str(data.get("default_effort") or "high")
            agent_url = str(data.get("agentUrl") or _cb.DEFAULT_AGENT_URL)
            if not live:
                report = _cb.execute_mission(
                    goal or "external_plan",
                    plan_text=plan_text,
                    live=False,
                    boss_model=boss_model,
                    default_agy_model=default_agy_model,
                    default_effort=default_effort,
                    agent_url=agent_url,
                )
                self._send_json(200, report)
                return
            threading.Thread(
                target=_cb.execute_mission,
                kwargs={
                    "goal": goal or "external_plan",
                    "plan_text": plan_text,
                    "live": True,
                    "boss_model": boss_model,
                    "default_agy_model": default_agy_model,
                    "default_effort": default_effort,
                    "agent_url": agent_url,
                },
                daemon=True,
            ).start()
            self._send_json(202, {"ok": True, "started": True, "mode": "live", "boss": "chatgpt_codex"})
            return

        if self.path == "/swarm/council/start":
            import ai_council as _ac

            goal = str(data.get("goal") or "").strip()
            if not goal:
                self._send_json(400, {"ok": False, "error": "Provide 'goal'"})
                return
            head = str(data.get("head") or "codex").strip().lower()
            workers = data.get("workers") or ["agy", "opencode", "local"]
            if isinstance(workers, str):
                workers = [w.strip() for w in workers.split(",") if w.strip()]
            live = bool(data.get("live", False))
            kwargs = {
                "goal": goal,
                "head": head,
                "workers": workers,
                "head_model": str(data.get("head_model") or ""),
                "agy_model": str(data.get("agy_model") or ""),
                "opencode_model": str(data.get("opencode_model") or ""),
                "effort": str(data.get("effort") or "medium"),
                "max_rounds": int(data.get("max_rounds") or 3),
                "live": live,
                "read_only": not bool(data.get("allow_edits", False)),
                "agent_url": str(data.get("agentUrl") or "http://127.0.0.1:8766"),
            }
            if not live:
                self._send_json(200, _ac.run_council(**kwargs))
                return
            threading.Thread(target=_ac.run_council, kwargs=kwargs, daemon=True).start()
            self._send_json(202, {"ok": True, "started": True, "mode": "live", "head": head, "workers": workers})
            return

        if self.path == "/swarm/boss/forward":
            import ai_council as _ac

            prompt = str(data.get("prompt") or data.get("goal") or "").strip()
            if not prompt:
                self._send_json(400, {"ok": False, "error": "Provide 'prompt'"})
                return
            model = str(data.get("model") or _ac.DEFAULT_CODEX_MODEL)
            force_new = bool(data.get("new_chat", False))
            res = _ac.forward_prompt_to_chatgpt(
                prompt,
                model=model,
                read_only=not bool(data.get("allow_edits", False)),
                force_new_chat=force_new,
            )
            self._send_json(200 if res["ok"] else 502, res)
            return

        if self.path == "/swarm/value-audit":
            import studio_value_auditor as _sva

            target_url = str(data.get("agentUrl") or _sva.DEFAULT_AGENT)
            threading.Thread(
                target=_sva.run_value_audit,
                kwargs={"base_url": target_url, "delay_s": float(data.get("delay", 0.35))},
                daemon=True,
            ).start()
            self._send_json(202, {"ok": True, "started": True})
            return

        if self.path == "/pinterest-extract":
            job_id = f"pin_{int(time.time() * 1000)}"
            _set_job(
                job_id,
                progress=0.06,
                status="queued",
                message="Queued Pinterest multi-subject extraction...",
                cli_tool=data.get("cliTool", "local"),
                model_id=data.get("modelId", "google/gemini-4-hydrogen"),
                effort=data.get("effort", "medium"),
            )
            threading.Thread(
                target=_execute_pinterest_job,
                args=(
                    job_id,
                    data.get("imagePath", ""),
                    data.get("imageUrl", ""),
                    data.get("imageBase64", ""),
                    data.get("prompt", ""),
                    bool(data.get("generateMissingBody", False)),
                    data.get("cliTool", "local"),
                    data.get("modelId", "google/gemini-4-hydrogen"),
                    data.get("effort", "medium"),
                ),
                daemon=True,
            ).start()
            self._send_json(202, {"jobId": job_id})
            return

        if self.path == "/image-task":
            prompt = (data.get("prompt") or "Fine-tune studio artwork for target component").strip()
            target_id = data.get("targetId", "Canvas")
            asset_path = data.get("assetPath", "")
            fine_tune_mode = data.get("fineTuneMode", "fine_tune")
            cli_tool = data.get("cliTool", "auto")
            model_id = data.get("modelId", "google/gemini-4-hydrogen")
            effort = data.get("effort", "high")
            job_id = f"img_{int(time.time() * 1000)}"
            _set_job(job_id, progress=0.08, status="queued", message=f"Queued art {fine_tune_mode} for {target_id}...", cli_tool=cli_tool, model_id=model_id, effort=effort)
            threading.Thread(target=_execute_image_job, args=(job_id, prompt, target_id, asset_path, fine_tune_mode, cli_tool, model_id, effort), daemon=True).start()
            self._send_json(202, {"jobId": job_id, "cliTool": cli_tool})
            return

        if self.path == "/build-apk":
            spec_json = data.get("specJson", "")
            note = data.get("note", "studio update")
            job_id = f"apk_{int(time.time() * 1000)}"
            _set_job(job_id, progress=0.05, status="queued", message="Queued APK finalization pipeline...", cli_tool="gh")
            threading.Thread(target=_execute_apk_build_job, args=(job_id, spec_json, note), daemon=True).start()
            self._send_json(202, {"jobId": job_id, "cliTool": "gh"})
            return

        if self.path == "/run":
            prompt = (data.get("prompt") or "").strip()
            scoped = data.get("scopedContext") or {}
            cli_tool = data.get("cliTool", "auto")
            model_id = data.get("modelId", "google/gemini-4-hydrogen")
            effort = data.get("effort", "high")
            turbo = bool(data.get("turbo", False))
            full_access = bool(data.get("fullAccess", True))
            target_id = (scoped.get("target") or {}).get("id") or data.get("targetId") or "Canvas"
            reference_b64 = data.get("referenceImageBase64")
            reference_mime = str(data.get("referenceImageMime") or "image/png").lower()
            reference_path = None

            if reference_b64:
                if reference_mime not in ("image/png", "image/jpeg", "image/webp"):
                    self._send_json(415, {"error": f"Unsupported reference image type: {reference_mime}"})
                    return
                try:
                    image_bytes = base64.b64decode(str(reference_b64).split(",")[-1], validate=True)
                except (ValueError, TypeError):
                    self._send_json(400, {"error": "Invalid reference image payload"})
                    return
                if not image_bytes or len(image_bytes) > 4_000_000:
                    self._send_json(413, {"error": "Reference image must be between 1 byte and 4 MB"})
                    return
                suffix = {"image/png": ".png", "image/jpeg": ".jpg", "image/webp": ".webp"}[reference_mime]
                with tempfile.NamedTemporaryFile(prefix="badgym-ref-", suffix=suffix, delete=False) as image_file:
                    image_file.write(image_bytes)
                    reference_path = image_file.name

            # Zero-token instant conversational reply — never spawn CLI / timeout on chat
            if _is_conversational(prompt):
                resp = _heuristic_response(prompt, target_id, model_id=model_id, scoped=scoped)
                _record_and_compress_context(target_id, prompt, resp["summary"], 0)
                self._send_json(200, resp)
                if reference_path:
                    Path(reference_path).unlink(missing_ok=True)
                return

            try:
                snippet, _, _ = _read_compressed_snippet()
                if reference_path and cli_tool not in ("auto", "opencode", "openrouter"):
                    self._send_json(422, {"error": f"Selected bridge tool '{cli_tool}' cannot attach reference images. Choose OpenCode or OpenRouter."})
                    return
                if cli_tool in ("auto", "claude", "opencode", "codex", "agy", "openrouter"):
                    cli_prompt = (
                        f"You are BAD GYM UI Copilot (Model={model_id}, Effort={effort}). "
                        f"Output ONLY raw JSON {{\"summary\":\"...\",\"ops\":[...]}} for target '{target_id}'. "
                        "If user is asking what screen/layers/problems exist, set ops:[] and explain exact dashboardContext, layerStack, bounds, images, and liveLintIssues in Hindi/Hinglish. "
                        "Allowed ops: setStyle, setTypography, setImageFx, setBgImage, setImage, setSpring, setMotion, move, resize, setClip, autoFixContrast, addShape. "
                        f"Context Summary: {snippet}\nTarget Context: {json.dumps(scoped)}\nCommand: {prompt}"
                    )
                    rc, chosen, out = _run_cli_prompt(
                        cli_tool,
                        cli_prompt,
                        model_id=model_id,
                        effort=effort,
                        turbo=turbo,
                        full_access=full_access,
                        timeout=85,
                        attached_files=[reference_path] if reference_path else None,
                    )
                    parsed = _extract_json_payload(out) if rc == 0 else None
                    if parsed and "ops" in parsed:
                        parsed["summary"] = f"[{chosen} · {model_id}] {parsed.get('summary', '')}".strip()
                        _record_and_compress_context(target_id, prompt, parsed["summary"], len(parsed.get("ops") or []))
                        if reference_path:
                            Path(reference_path).unlink(missing_ok=True)
                            reference_path = None
                        self._send_json(200, parsed)
                        return
                    if reference_path:
                        self._send_json(502, {
                            "error": "Vision model did not return a valid Studio patch. No heuristic edit was applied.",
                            "provider": chosen,
                            "detail": out[:400],
                        })
                        return
                result = _heuristic_response(prompt, target_id, model_id=model_id, scoped=scoped)
                _record_and_compress_context(target_id, prompt, result["summary"], len(result.get("ops") or []))
                self._send_json(200, result)
            except (urllib.error.URLError, KeyError, json.JSONDecodeError, subprocess.SubprocessError) as exc:
                if reference_path:
                    self._send_json(502, {
                        "error": "Vision model request failed. No heuristic edit was applied.",
                        "detail": str(exc)[:400],
                    })
                    return
                fallback = _heuristic_response(prompt, target_id, model_id=model_id, scoped=scoped)
                fallback["summary"] = f"{fallback['summary']} (Fast Local Mode: {exc})"
                self._send_json(200, fallback)
            finally:
                if reference_path:
                    Path(reference_path).unlink(missing_ok=True)
            return

        self._send_json(404, {"error": "Unknown route"})


def main() -> None:
    parser = argparse.ArgumentParser(description="BAD GYM AntiGem Termux & Wi-Fi Collab Bridge")
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=8765)
    args = parser.parse_args()
    tok_path = _write_bridge_token_file(BRIDGE_SESSION_TOKEN)
    server = ThreadingHTTPServer((args.host, args.port), BridgeHandler)
    print(f"[badgym-bridge] Listening on http://{args.host}:{args.port} (v6 Hardened + Token={tok_path})")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\n[badgym-bridge] Stopped.")


if __name__ == "__main__":
    main()
