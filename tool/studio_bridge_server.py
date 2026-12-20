#!/usr/bin/env python3
"""AntiGem Local Termux & Wi-Fi Multi-Phone Bridge for BAD GYM (`127.0.0.1:8765`).

Binds BAD GYM's in-app AI Copilot & Team Collab directly to the AI tools and
models on this device (`opencode`, `agy`, `codex`, `claude`, `gh`, `git`),
including Gemini 4 Hydrogen, Gemini Helium, Codex GPT-6 Luna, OpenCode models,
live capacity/thinking/turbo/full-access telemetry, live image fine-tuning,
code scan+push, and one-tap APK build & update.

Endpoints:
  GET  /health         -> Bridge status, detected CLIs, live telemetry & active rooms
  GET  /models         -> Live discovered model catalog (Antigravity/OpenCode/Codex/Claude)
  GET  /telemetry      -> Account, memory files, repo HEAD, pubspec version & APK status
  POST /run            -> Fast scoped visual command (`DESIGN_IR` ops + reply)
  POST /code-task      -> Async background scan/edit/commit/push job via CLI AI
  POST /image-task     -> Async background image re-gen / fine-tune / cutout job
  POST /build-apk      -> Save DESIGN_IR, bump build, commit+push, wait CI, install APK
  GET  /job/<job_id>   -> Poll async job progress (`status`, `message`, `progress`, ...)
  POST /sync-ir        -> Save live `DESIGN_IR` into assets/studio_default_design.json
  GET  /collab?room=.. -> Multi-phone RFC 6455 WebSocket live sync room
"""

import argparse
import base64
import hashlib
import json
import os
import re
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

_ROOMS_LOCK = threading.Lock()
_ROOMS: dict[str, set[socket.socket]] = {}
_ROOM_HISTORY: dict[str, list[str]] = {}

_JOBS_LOCK = threading.Lock()
_JOBS: dict[str, dict] = {}

_MODEL_CACHE_LOCK = threading.Lock()
_MODEL_CACHE: dict = {"ts": 0.0, "models": []}

CURATED_FLAGSHIP_MODELS = [
    {
        "id": "google/gemini-4-hydrogen",
        "name": "Gemini 4 Hydrogen",
        "agent": "antigem",
        "cliTool": "opencode",
        "effort": "high",
        "supportsThinking": True,
        "selected": True,
    },
    {
        "id": "google/gemini-helium",
        "name": "Gemini Helium",
        "agent": "antigem",
        "cliTool": "opencode",
        "effort": "high",
        "supportsThinking": True,
        "selected": False,
    },
    {
        "id": "google/gemini-3.8-flash",
        "name": "Gemini 3.8 Flash",
        "agent": "gemini",
        "cliTool": "opencode",
        "effort": "medium",
        "supportsThinking": True,
        "selected": False,
    },
    {
        "id": "google/gemini-3.1-pro-preview",
        "name": "Gemini 3.1 Pro",
        "agent": "gemini",
        "cliTool": "opencode",
        "effort": "high",
        "supportsThinking": True,
        "selected": False,
    },
    {
        "id": "openai/gpt-6-astra-ultrafast",
        "name": "GPT-6 Astra Ultrafast (Turbo)",
        "agent": "opencode",
        "cliTool": "opencode",
        "effort": "low",
        "supportsThinking": False,
        "selected": False,
    },
    {
        "id": "gpt-6-luna",
        "name": "Codex GPT-6 Luna",
        "agent": "codex",
        "cliTool": "codex",
        "effort": "high",
        "supportsThinking": True,
        "selected": False,
    },
    {
        "id": "opencode/deepseek-v4.1-flash-free",
        "name": "DeepSeek V4.1 Flash Free",
        "agent": "opencode",
        "cliTool": "opencode",
        "effort": "medium",
        "supportsThinking": True,
        "selected": False,
    },
    {
        "id": "opencode/muse-ember-1.1-free",
        "name": "Muse Ember 1.1 Free",
        "agent": "opencode",
        "cliTool": "opencode",
        "effort": "medium",
        "supportsThinking": True,
        "selected": False,
    },
    {
        "id": "default",
        "name": "Claude Opus 5.5",
        "agent": "claude",
        "cliTool": "claude",
        "effort": "high",
        "supportsThinking": True,
        "selected": False,
    },
]


def _tool_env_path() -> str:
    home_local = Path.home() / ".local" / "bin"
    return f"{home_local}:{os.environ.get('PATH', '')}"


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
                    discovered.append(
                        {
                            "id": mid,
                            "name": pretty,
                            "agent": "antigem" if provider == "google" else "opencode",
                            "cliTool": "opencode",
                            "effort": "low" if "ultrafast" in tail or "fast" in tail or "lite" in tail else "high",
                            "supportsThinking": "ultrafast" not in tail and "lite" not in tail,
                            "selected": False,
                        }
                    )
        except (subprocess.SubprocessError, OSError):
            pass

    with _MODEL_CACHE_LOCK:
        _MODEL_CACHE["ts"] = time.time()
        _MODEL_CACHE["models"] = list(discovered)
    return discovered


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
    for d in (global_dir, proj_dir):
        if d.is_dir():
            for p in sorted(d.glob("*.md")):
                sz = p.stat().st_size
                total_bytes += sz
                files.append(f"{d.name}/{p.name}")
    return {
        "fileCount": len(files),
        "totalBytes": total_bytes,
        "approxTokens": max(0, total_bytes // 4),
        "files": files[:16],
    }


def _read_telemetry() -> dict:
    branch = "grok/purple-neon-member-dashboard"
    head_sha = ""
    try:
        branch_p = subprocess.run(
            ["git", "rev-parse", "--abbrev-ref", "HEAD"],
            cwd=str(REPO_ROOT),
            capture_output=True,
            text=True,
            timeout=4,
        )
        if branch_p.returncode == 0:
            branch = branch_p.stdout.strip() or branch
        sha_p = subprocess.run(
            ["git", "rev-parse", "--short", "HEAD"],
            cwd=str(REPO_ROOT),
            capture_output=True,
            text=True,
            timeout=4,
        )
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

    models = _discover_live_models()
    return {
        "account": "badgymnetwork@gmail.com",
        "tier": "Google AI Pro · Trial",
        "activeAgent": "agy",
        "defaultModelId": "google/gemini-4-hydrogen",
        "pubspecVersion": _read_pubspec_version(),
        "repoBranch": branch,
        "repoHead": head_sha,
        "memory": _read_memory_stats(),
        "stagedApk": apk_info,
        "modelCount": len(models),
        "tools": _detect_cli_tools(),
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


def _run_cli_prompt(
    tool: str,
    prompt: str,
    *,
    model_id: str = "google/gemini-4-hydrogen",
    effort: str = "high",
    turbo: bool = False,
    full_access: bool = True,
    timeout: int = 120,
) -> tuple[int, str, str]:
    tools = _detect_cli_tools()
    chosen = (tool or "auto").strip().lower()
    if chosen == "auto":
        # OpenCode & Codex are pre-authenticated on Termux; prefer OpenCode when
        # Gemini/Hydrogen/Helium or opencode/* model IDs are selected.
        if model_id.startswith(("gpt-", "openai/gpt")) and "/" not in model_id and tools.get("codex"):
            chosen = "codex"
        elif tools.get("opencode"):
            chosen = "opencode"
        elif tools.get("codex"):
            chosen = "codex"
        elif tools.get("claude"):
            chosen = "claude"
        elif tools.get("agy"):
            chosen = "agy"

    bin_path = _find_tool_bin(chosen) if chosen in ("claude", "opencode", "codex", "agy") else None
    if not bin_path:
        return 127, chosen, f"CLI tool '{chosen}' not found in Termux PATH"

    effective_model = model_id.strip() or "google/gemini-4-hydrogen"
    if turbo and chosen == "opencode" and effective_model == "google/gemini-4-hydrogen":
        effective_model = "openai/gpt-6-astra-ultrafast"

    if chosen == "opencode":
        oc_model = effective_model if "/" in effective_model else f"google/{effective_model}"
        cmd = [bin_path, "run", "-m", oc_model]
        if effort in ("high", "xhigh", "max") and not turbo:
            cmd.append("--thinking")
        if full_access or turbo:
            cmd.append("--auto")
        cmd.append(prompt)
    elif chosen == "codex":
        codex_model = effective_model.split("/")[-1]
        if not codex_model.startswith("gpt-"):
            codex_model = "gpt-6-luna"
        sandbox = "danger-full-access" if full_access else "workspace-write"
        cmd = [bin_path, "exec", "-C", str(REPO_ROOT), "-m", codex_model, "-s", sandbox, prompt]
    elif chosen == "agy":
        agy_mode = "auto" if (full_access or turbo) else "accept-edits"
        cmd = [bin_path, "--print", prompt, "--effort", effort, "--mode", agy_mode]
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
    out = (proc.stdout or "") + ("\n" + proc.stderr if proc.stderr else "")
    return proc.returncode, chosen, out.strip()


def _call_gemini(prompt: str, scoped: dict, ref_b64: str | None, ref_mime: str | None) -> dict:
    api_key = os.environ["GEMINI_API_KEY"]
    target_id = (scoped.get("target") or {}).get("id", "Canvas")
    sys_msg = (
        f"You are BAD GYM UI Copilot. Emit strict JSON: {{\"summary\":\"short helpful reply\",\"ops\":[...]}} "
        f"for target `{target_id}`. If greeting/question only, set ops=[]."
    )
    parts = [{"text": f"{sys_msg}\n\nCommand: {prompt}\nScopedContext: {json.dumps(scoped)}"}]
    if ref_b64 and ref_mime:
        parts.append({"inlineData": {"mimeType": ref_mime, "data": ref_b64}})
    body = json.dumps({
        "contents": [{"parts": parts}],
        "generationConfig": {"responseMimeType": "application/json", "temperature": 0.2},
    }).encode("utf-8")
    url = f"https://generativelanguage.googleapis.com/v1beta/models/gemini-3.8-flash:generateContent?key={api_key}"
    req = urllib.request.Request(url, data=body, headers={"Content-Type": "application/json"}, method="POST")
    with urllib.request.urlopen(req, timeout=20) as resp:
        data = json.loads(resp.read().decode("utf-8"))
    text = data["candidates"][0]["content"]["parts"][0]["text"]
    return json.loads(text)


def _heuristic_response(prompt: str, target_id: str, model_id: str = "google/gemini-4-hydrogen") -> dict:
    q = prompt.lower().strip()
    if any(w in q for w in ("hello", "hi", "hey", "working", "capable", "hearing", "kaise", "namaste", "status", "ping")) and not any(
        k in q for k in ("glass", "clip", "zoom", "color", "emerald", "gold", "purple", "border", "font", "move", "pulse")
    ):
        return {
            "summary": f"AntiGem Bridge लाइव है ({model_id})! Target '{target_id}' पर विज़ुअल कमांड, Re-Gen Art, Scan & Push, या Finalize APK चलाएं।",
            "ops": [],
        }
    ops = []
    if "glass" in q or "frost" in q:
        ops.append({"op": "setStyle", "targetId": target_id, "blurSigma": 12.0, "borderRadius": 18.0, "borderWidth": 1.2, "borderColor": "#93C5FD"})
    if "clip" in q or "inside" in q:
        ops.append({"op": "setClip", "targetId": target_id, "clipContent": True})
    if "zoom" in q:
        ops.append({"op": "setImageFx", "targetId": target_id, "imgScale": 1.35, "clipContent": True})
    if "emerald" in q:
        ops.append({"op": "setStyle", "targetId": target_id, "bgColor": "#065F46", "bgGradientEnd": "#10B981", "borderColor": "#34D399"})
    if not ops:
        ops.append({"op": "setStyle", "targetId": target_id, "borderRadius": 16.0, "borderColor": "#38BDF8", "borderWidth": 1.4})
    return {"summary": f"AntiGem Bridge Scoped IR Patch ({model_id})", "ops": ops}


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
            "Apply the minimal clean fix requested by the owner, preserve all existing tests, and report what changed.\n\n"
            f"Owner Request: {prompt}"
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
            subprocess.run(
                ["git", "commit", "-m", f"ai-bridge: {prompt[:48]}"],
                cwd=str(REPO_ROOT),
                capture_output=True,
                text=True,
            )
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
        _set_job(
            job_id,
            progress=1.0,
            status="error",
            message=f"Code task error: {exc}",
            cli_tool=cli_tool,
            model_id=model_id,
            effort=effort,
        )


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
        _set_job(
            job_id,
            progress=0.22,
            status="running",
            message=f"Processing {fine_tune_mode} art for {target_id}...",
            cli_tool=cli_tool,
            model_id=model_id,
            effort=effort,
        )
        # Try clean Pillow fine-tuning/enhancement first if an existing image path was given.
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

        # Ask AntiGem CLI tool to inspect/wire the refined asset cleanly into pubspec/design.
        cli_prompt = (
            f"User requested Studio image '{fine_tune_mode}' on target '{target_id}'. "
            f"Prompt: {prompt}. Source asset: {asset_path or 'none'}. "
            f"Generated fine-tuned file (if created): {resolved_out or 'generate via image workflow or update Studio spec'}. "
            "Ensure assets/studio_default_design.json or PulseVault uses this asset cleanly if modified."
        )
        rc, chosen, out = _run_cli_prompt(
            cli_tool,
            cli_prompt,
            model_id=model_id,
            effort=effort,
            full_access=True,
            timeout=180,
        )
        sync_script = REPO_ROOT / "tool" / "sync_shared_vault.sh"
        if sync_script.exists():
            subprocess.run(["bash", str(sync_script)], cwd=str(REPO_ROOT), capture_output=True)

        _set_job(
            job_id,
            progress=1.0,
            status="done" if rc == 0 or resolved_out else "error",
            message=(
                f"Art {fine_tune_mode} ready ({resolved_out or chosen})"
                if (rc == 0 or resolved_out)
                else f"Art CLI rc={rc}: {out[-180:]}"
            ),
            cli_tool=chosen,
            model_id=model_id,
            effort=effort,
            asset_path=resolved_out,
            output=out,
        )
    except Exception as exc:
        _set_job(
            job_id,
            progress=1.0,
            status="error",
            message=f"Image task error: {exc}",
            cli_tool=cli_tool,
            model_id=model_id,
            effort=effort,
        )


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
                [
                    "gh",
                    "run",
                    "list",
                    "--branch",
                    "grok/purple-neon-member-dashboard",
                    "--limit",
                    "3",
                    "--json",
                    "databaseId,headSha",
                    "--jq",
                    f'.[] | select(.headSha | startswith("{short_sha}")) | .databaseId',
                ],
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

        watch = subprocess.run(
            ["gh", "run", "watch", run_id, "--exit-status"],
            cwd=str(REPO_ROOT),
            capture_output=True,
            text=True,
            timeout=540,
        )
        if watch.returncode != 0:
            _set_job(job_id, progress=1.0, status="error", message=f"CI build failed (run {run_id})", cli_tool="gh", pushed=True, commit_sha=short_sha, output=watch.stdout[-600:])
            return

        _set_job(job_id, progress=0.82, status="running", message=f"Downloading & installing {new_ver} APK...", cli_tool="gh", pushed=True, commit_sha=short_sha)
        subprocess.run(["bash", "tool/clean_install_apk.sh", "--clean-only"], cwd=str(REPO_ROOT), capture_output=True)
        with tempfile.TemporaryDirectory() as tmpdir:
            dl = subprocess.run(
                ["gh", "release", "download", "latest-qa", "--pattern", "app-release.apk*", "--dir", tmpdir],
                cwd=str(REPO_ROOT),
                capture_output=True,
                text=True,
            )
            if dl.returncode != 0:
                _set_job(job_id, progress=1.0, status="error", message=f"APK download failed: {dl.stderr[-180:]}", cli_tool="gh", pushed=True, commit_sha=short_sha)
                return
            apk_path = Path(tmpdir) / "app-release.apk"
            install = subprocess.run(
                ["bash", "tool/clean_install_apk.sh", str(apk_path), new_ver, short_sha],
                cwd=str(REPO_ROOT),
                capture_output=True,
                text=True,
            )
            if install.returncode != 0:
                _set_job(job_id, progress=1.0, status="error", message=f"APK stage/install error: {install.stderr[-180:]}", cli_tool="gh", pushed=True, commit_sha=short_sha)
                return

        _set_job(
            job_id,
            progress=1.0,
            status="done",
            message=f"APK {old_ver} -> {new_ver} Ready & Installer Launched!",
            cli_tool="gh",
            pushed=True,
            commit_sha=short_sha,
        )
    except Exception as exc:
        _set_job(job_id, progress=1.0, status="error", message=f"APK build error: {exc}", cli_tool="gh")


class BridgeHandler(BaseHTTPRequestHandler):
    def log_message(self, format: str, *args) -> None:
        return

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
        accept = base64.b64encode(
            hashlib.sha1((key.strip() + WS_GUID).encode("utf-8")).digest()
        ).decode("ascii")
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
        if parsed.path == "/health":
            with _ROOMS_LOCK:
                room_counts = {k: len(v) for k, v in _ROOMS.items() if v}
            telem = _read_telemetry()
            self._send_json(
                200,
                {
                    "status": "ok",
                    "ok": True,
                    "protocol": "badgym.termux_bridge/v4",
                    "tools": telem["tools"],
                    "telemetry": telem,
                    "models": _discover_live_models()[:24],
                    "activeRooms": room_counts,
                },
            )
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
        length = int(self.headers.get("Content-Length", "0"))
        body = self.rfile.read(length).decode("utf-8") if length > 0 else "{}"
        data = json.loads(body)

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
            _set_job(
                job_id,
                progress=0.05,
                status="queued",
                message="Queued in AntiGem Termux...",
                cli_tool=cli_tool,
                model_id=model_id,
                effort=effort,
            )
            threading.Thread(
                target=_execute_code_job,
                args=(job_id, prompt, cli_tool, model_id, effort, turbo, full_access, auto_push),
                daemon=True,
            ).start()
            self._send_json(202, {"jobId": job_id, "cliTool": cli_tool, "modelId": model_id})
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
            _set_job(
                job_id,
                progress=0.08,
                status="queued",
                message=f"Queued art {fine_tune_mode} for {target_id}...",
                cli_tool=cli_tool,
                model_id=model_id,
                effort=effort,
            )
            threading.Thread(
                target=_execute_image_job,
                args=(job_id, prompt, target_id, asset_path, fine_tune_mode, cli_tool, model_id, effort),
                daemon=True,
            ).start()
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
            prompt = data.get("prompt", "")
            scoped = data.get("scopedContext") or {}
            cli_tool = data.get("cliTool", "auto")
            model_id = data.get("modelId", "google/gemini-4-hydrogen")
            effort = data.get("effort", "high")
            turbo = bool(data.get("turbo", False))
            full_access = bool(data.get("fullAccess", True))
            target_id = (scoped.get("target") or {}).get("id", "Canvas")
            ref_b64 = data.get("referenceImageBase64")
            ref_mime = data.get("referenceImageMime")
            try:
                if cli_tool in ("auto", "claude", "opencode", "codex", "agy"):
                    cli_prompt = (
                        f"You are BAD GYM UI Copilot (Model={model_id}, Effort={effort}). "
                        f"Output ONLY raw JSON {{\"summary\":\"...\",\"ops\":[...]}} for target '{target_id}'. "
                        "Allowed ops: setStyle, setTypography, setImageFx, setMotion, move, resize, setClip, autoFixContrast. "
                        f"If greeting/question only, set ops=[]. Command: {prompt}. ScopedContext: {json.dumps(scoped)}"
                    )
                    rc, chosen, out = _run_cli_prompt(
                        cli_tool,
                        cli_prompt,
                        model_id=model_id,
                        effort=effort,
                        turbo=turbo,
                        full_access=full_access,
                        timeout=45,
                    )
                    parsed = _extract_json_payload(out) if rc == 0 else None
                    if parsed and "ops" in parsed:
                        parsed["summary"] = f"[{chosen} · {model_id}] {parsed.get('summary', '')}".strip()
                        self._send_json(200, parsed)
                        return
                if os.environ.get("GEMINI_API_KEY"):
                    result = _call_gemini(prompt, scoped, ref_b64, ref_mime)
                else:
                    result = _heuristic_response(prompt, target_id, model_id=model_id)
                self._send_json(200, result)
            except (urllib.error.URLError, KeyError, json.JSONDecodeError, subprocess.SubprocessError) as exc:
                fallback = _heuristic_response(prompt, target_id, model_id=model_id)
                fallback["summary"] = f"{fallback['summary']} (Bridge fallback: {exc})"
                self._send_json(200, fallback)
            return

        self._send_json(404, {"error": "Unknown route"})


def main() -> None:
    parser = argparse.ArgumentParser(description="BAD GYM AntiGem Termux & Wi-Fi Collab Bridge")
    parser.add_argument("--host", default="0.0.0.0")
    parser.add_argument("--port", type=int, default=8765)
    args = parser.parse_args()
    server = ThreadingHTTPServer((args.host, args.port), BridgeHandler)
    print(f"[badgym-bridge] Listening on http://{args.host}:{args.port} (v4 AntiGem Live Models + Build Pipeline)")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\n[badgym-bridge] Stopped.")


if __name__ == "__main__":
    main()
