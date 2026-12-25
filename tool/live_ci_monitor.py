#!/usr/bin/env python3
"""
Zero-token Live CI Runner Monitor for Termux (1-second spinner + step breakdown)
with optional lightweight local Web Dashboard (`--web`).

Shows every second in pure Termux (ZERO AI model tokens consumed):
- Animated spinner circle on the currently executing runner step
- Exact elapsed time (`MM:SS`) for total run AND active step
- Step-by-step checkmarks (`✓`), failures (`✗`), skipped (`-`), and queued (`○`)
- Automatic failure log snippet + exact failing step name on failure
- Optional auto-download & SHA-256 verification to phone folder (`--stage`)
"""
from __future__ import annotations

import argparse
from datetime import datetime, timezone
import http.server
import json
import os
from pathlib import Path
import shutil
import socketserver
import subprocess
import sys
import tempfile
import threading
import time

SPINNER = ("⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏")
ANSI = sys.stdout.isatty()


def clr(code: str, text: str) -> str:
    return f"\033[{code}m{text}\033[0m" if ANSI else text


def fmt_dur(seconds: int | float) -> str:
    s = max(0, int(seconds))
    m, rem = divmod(s, 60)
    h, m = divmod(m, 60)
    if h:
        return f"{h}h {m:02d}m {rem:02d}s"
    return f"{m:02d}m {rem:02d}s"


def parse_iso(ts: str | None) -> float | None:
    if not ts:
        return None
    try:
        dt = datetime.fromisoformat(ts.replace("Z", "+00:00"))
        return dt.timestamp()
    except Exception:
        return None


def gh_json(args: list[str]) -> dict | list | None:
    try:
        res = subprocess.run(
            ["gh", *args],
            capture_output=True,
            text=True,
            timeout=15,
        )
        if res.returncode == 0 and res.stdout.strip():
            return json.loads(res.stdout)
    except Exception:
        pass
    return None


def find_latest_run_id(branch: str | None = None) -> str | None:
    cmd = ["run", "list", "--limit", "5", "--json", "databaseId,status,headBranch,displayTitle"]
    if branch:
        cmd.extend(["--branch", branch])
    runs = gh_json(cmd)
    if not isinstance(runs, list) or not runs:
        return None
    for r in runs:
        if r.get("status") != "completed":
            return str(r["databaseId"])
    return str(runs[0]["databaseId"])


def fetch_run_snapshot(run_id: str) -> dict:
    meta = gh_json([
        "run",
        "view",
        run_id,
        "--json",
        "databaseId,status,conclusion,headBranch,headSha,displayTitle,createdAt,updatedAt,url,jobs",
    ])
    if not isinstance(meta, dict):
        return {"error": f"Unable to fetch run {run_id}"}

    jobs = meta.get("jobs") or []
    steps = []
    if jobs:
        for st in jobs[0].get("steps") or []:
            steps.append({
                "number": st.get("number", 0),
                "name": st.get("name", ""),
                "status": st.get("status", "queued"),
                "conclusion": st.get("conclusion") or "",
                "startedAt": parse_iso(st.get("startedAt")),
                "completedAt": parse_iso(st.get("completedAt")),
            })

    fail_tail = ""
    if meta.get("conclusion") == "failure":
        try:
            r = subprocess.run(
                ["gh", "run", "view", run_id, "--log-failed"],
                capture_output=True,
                text=True,
                timeout=20,
            )
            lines = (r.stdout or "").strip().splitlines()
            interesting = [
                ln for ln in lines
                if any(k in ln for k in ("FAILURE:", "e: ", "Error:", "error:", "Exception", "FAILED", "##[error]"))
            ]
            tail_lines = interesting[-12:] if interesting else lines[-15:]
            fail_tail = "\n".join(tail_lines)
        except Exception:
            pass

    return {
        "run_id": run_id,
        "status": meta.get("status", "unknown"),
        "conclusion": meta.get("conclusion") or "",
        "branch": meta.get("headBranch", ""),
        "sha": (meta.get("headSha") or "")[:7],
        "title": meta.get("displayTitle", ""),
        "url": meta.get("url", ""),
        "startedAt": parse_iso(jobs[0].get("startedAt")) if jobs else parse_iso(meta.get("createdAt")),
        "completedAt": parse_iso(jobs[0].get("completedAt")) if jobs else None,
        "steps": steps,
        "fail_tail": fail_tail,
        "fetchedAt": time.time(),
    }


def render_terminal(snap: dict, tick: int) -> str:
    now = time.time()
    spin = SPINNER[tick % len(SPINNER)]
    if snap.get("error"):
        return f"{clr('33', spin)} Waiting for GitHub Actions ({snap['error']})..."

    status = snap["status"]
    conclusion = snap["conclusion"]
    start_ts = snap.get("startedAt") or now
    end_ts = snap.get("completedAt") if status == "completed" and snap.get("completedAt") else now
    total_dur = fmt_dur(end_ts - start_ts)

    if status != "completed":
        badge = clr("36;1", f"{spin} RUNNING")
    elif conclusion == "success":
        badge = clr("32;1", "✓ SUCCESS")
    else:
        badge = clr("31;1", f"✗ {conclusion.upper() or 'FAILED'}")

    lines = [
        clr("1", f"═══ BAD GYM Live Runner Monitor (Zero-Token Termux) ═══"),
        f"Run: {clr('36', snap['run_id'])} | Branch: {clr('35', snap['branch'])} ({snap['sha']}) | {badge} | Elapsed: {clr('33;1', total_dur)}",
        f"Title: {snap['title']}",
        "-" * 72,
    ]

    active_line = ""
    for st in snap.get("steps", []):
        st_status = st["status"]
        st_conc = st["conclusion"]
        s_t0 = st["startedAt"]
        s_t1 = st["completedAt"]
        if st_status == "completed":
            dur = fmt_dur((s_t1 - s_t0) if (s_t0 and s_t1) else 0)
            name_col = f"{st['name'][:52]:<52}"
            if st_conc == "success":
                icon = clr("32", "✓")
                lines.append(f"  {icon} {name_col} {clr('90', dur)}")
            elif st_conc == "skipped":
                icon = clr("90", "-")
                lines.append(f"  {icon} {clr('90', name_col)} {clr('90', 'skip')}")
            else:
                icon = clr("31;1", "✗")
                lines.append(f"  {icon} {clr('31;1', name_col)} {clr('31', dur)}")
        elif st_status == "in_progress":
            dur = fmt_dur((now - s_t0) if s_t0 else 0)
            icon = clr("33;1", spin)
            name_col = f"{st['name'][:52]:<52}"
            row = f"  {icon} {clr('33;1', name_col)} {clr('36;1', dur)}"
            lines.append(row)
            active_line = f"{spin} Active: {st['name']} ({dur})"
        else:
            icon = clr("90", "○")
            lines.append(f"  {icon} {clr('90', st['name'])}")

    if snap.get("fail_tail"):
        lines.append("-" * 72)
        lines.append(clr("31;1", "Failure Diagnostics:"))
        for err_ln in snap["fail_tail"].splitlines():
            lines.append(f"  {clr('31', err_ln)}")

    lines.append("-" * 72)
    if active_line:
        lines.append(active_line)
    lines.append(clr("90", f"Updated tick #{tick} (GitHub API polls every 4s, clock ticks every 1s · Ctrl+C to stop)"))
    return "\n".join(lines)


HTML_TEMPLATE = """<!doctype html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>BAD GYM Live Runner Monitor</title>
<style>
  body{margin:0;background:#0d1117;color:#e6edf3;font-family:system-ui,-apple-system,sans-serif;padding:14px}
  .card{background:#161b22;border:1px solid #30363d;border-radius:14px;padding:14px;margin-bottom:12px}
  .row{display:flex;align-items:center;justify-content:space-between;padding:7px 4px;border-bottom:1px solid #21262d;font-size:13px}
  .row:last-child{border-bottom:none}
  .spin{display:inline-block;width:14px;height:14px;border:2.5px solid #30363d;border-top-color:#a3e635;border-radius:50%;animation:r .8s linear infinite;vertical-align:middle;margin-right:8px}
  @keyframes r{to{transform:rotate(360deg)}}
  .ok{color:#3fb950}.bad{color:#f85149}.run{color:#a3e635;font-weight:700}.skip{color:#6e7681}
  pre{background:#0b0f14;border:1px solid #f8514966;border-radius:10px;padding:10px;overflow:auto;font-size:11px;color:#ffa198;white-space:pre-wrap}
</style></head><body>
<div class="card">
  <div style="display:flex;justify-content:space-between;align-items:center">
    <strong id="hdr">BAD GYM Live CI Monitor</strong>
    <span id="timer" style="color:#a3e635;font-weight:700">00m 00s</span>
  </div>
  <div id="sub" style="font-size:12px;color:#8b949e;margin-top:4px">Loading...</div>
</div>
<div class="card" id="steps">Waiting for GitHub Runner...</div>
<div class="card" id="failBox" style="display:none"><strong>Failure Log</strong><pre id="failLog"></pre></div>
<script>
const fmt=s=>{s=Math.max(0,Math.floor(s));const m=Math.floor(s/60),r=s%60;return `${String(m).padStart(2,'0')}m ${String(r).padStart(2,'0')}s`};
let snap=null;
async function poll(){try{const r=await fetch('/api/status');snap=await r.json();draw()}catch(e){}}
function draw(){
  if(!snap||snap.error)return;
  const now=Date.now()/1000;
  const end=(snap.status==='completed'&&snap.completedAt)?snap.completedAt:now;
  document.getElementById('hdr').textContent=`Run ${snap.run_id} · ${snap.conclusion||snap.status}`;
  document.getElementById('timer').textContent=fmt(end-(snap.startedAt||now));
  document.getElementById('sub').textContent=`${snap.branch} (${snap.sha}) — ${snap.title}`;
  document.getElementById('steps').innerHTML=(snap.steps||[]).map(st=>{
    if(st.status==='completed'){
      const d=fmt((st.completedAt&&st.startedAt)?(st.completedAt-st.startedAt):0);
      if(st.conclusion==='success')return `<div class="row"><span class="ok">✓ ${st.name}</span><span>${d}</span></div>`;
      if(st.conclusion==='skipped')return `<div class="row skip"><span>- ${st.name}</span><span>skip</span></div>`;
      return `<div class="row bad"><span>✗ ${st.name}</span><span>${d}</span></div>`;
    }
    if(st.status==='in_progress'){
      const d=fmt(st.startedAt?(now-st.startedAt):0);
      return `<div class="row run"><span><span class="spin"></span>${st.name}</span><span>${d}</span></div>`;
    }
    return `<div class="row skip"><span>○ ${st.name}</span><span>queued</span></div>`;
  }).join('');
  const fb=document.getElementById('failBox');
  if(snap.fail_tail){fb.style.display='block';document.getElementById('failLog').textContent=snap.fail_tail;}
  else fb.style.display='none';
}
poll();setInterval(poll,4000);setInterval(draw,1000);
</script></body></html>"""


def stage_release_apk(edition: str) -> int:
    tag = "latest-user" if edition == "user" else "latest-qa"
    root = Path(__file__).resolve().parent.parent
    subprocess.run(["bash", str(root / "tool" / "clean_install_apk.sh"), "--clean-only"], check=False)
    with tempfile.TemporaryDirectory(prefix="badgym-dl-") as td:
        subprocess.run(
            ["gh", "release", "download", tag, "-p", "*.apk", "-p", "*.sha256", "-D", td],
            check=True,
        )
        dl = Path(td)
        apk = next(dl.glob("*.apk"), None)
        sha = next(dl.glob("*.sha256"), None)
        if not apk or not sha:
            print(f"[live-monitor] Missing APK/SHA256 in release '{tag}'", file=sys.stderr)
            return 1
        actual = subprocess.check_output(["sha256sum", str(apk)], text=True).split()[0]
        expected = sha.read_text(encoding="utf-8").split()[0]
        if actual != expected:
            print(f"[live-monitor] SHA-256 mismatch ({actual} != {expected})", file=sys.stderr)
            return 1
        print(clr("32;1", f"[live-monitor] Verified SHA-256 ({actual[:12]}...) for '{tag}'!"))
        res = subprocess.run(["bash", str(root / "tool" / "clean_install_apk.sh"), str(apk)])
        return res.returncode


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("run_id", nargs="?", help="GitHub Actions run ID (auto-detects latest if omitted)")
    parser.add_argument("--branch", help="Optional branch when auto-detecting latest run")
    parser.add_argument("--poll-seconds", type=int, default=4, help="GitHub API poll interval (default 4s)")
    parser.add_argument("--stage", action="store_true", help="Download, SHA-verify & stage APK after success")
    parser.add_argument("--edition", choices=("studio", "user"), default="studio")
    parser.add_argument("--web", action="store_true", help="Serve local 1s live HTML monitor inside Termux")
    parser.add_argument("--port", type=int, default=8766)
    args = parser.parse_args()

    run_id = args.run_id or find_latest_run_id(args.branch)
    if not run_id:
        print("[live-monitor] No GitHub Actions runs found.", file=sys.stderr)
        sys.exit(1)

    state = {"snap": fetch_run_snapshot(run_id)}
    lock = threading.Lock()
    stop_event = threading.Event()

    def poller() -> None:
        while not stop_event.is_set():
            snap = fetch_run_snapshot(run_id)
            with lock:
                state["snap"] = snap
            if snap.get("status") == "completed":
                stop_event.set()
                break
            stop_event.wait(max(2, args.poll_seconds))

    t = threading.Thread(target=poller, daemon=True)
    t.start()

    if args.web:
        class Handler(http.server.BaseHTTPRequestHandler):
            def do_GET(self) -> None:
                if self.path == "/api/status":
                    with lock:
                        payload = json.dumps(state["snap"]).encode("utf-8")
                    self.send_response(200)
                    self.send_header("Content-Type", "application/json")
                    self.end_headers()
                    self.wfile.write(payload)
                else:
                    body = HTML_TEMPLATE.encode("utf-8")
                    self.send_response(200)
                    self.send_header("Content-Type", "text/html; charset=utf-8")
                    self.end_headers()
                    self.wfile.write(body)

            def log_message(self, format: str, *a: object) -> None:
                return

        class ReuseServer(socketserver.ThreadingMixIn, http.server.HTTPServer):
            allow_reuse_address = True

        srv = ReuseServer(("127.0.0.1", args.port), Handler)
        print(clr("36;1", f"[live-monitor] Web Monitor running at http://127.0.0.1:{args.port} (0 AI tokens)"))
        if shutil.which("termux-open-url"):
            subprocess.run(["termux-open-url", f"http://127.0.0.1:{args.port}"], check=False)
        threading.Thread(target=srv.serve_forever, daemon=True).start()

    tick = 0
    try:
        while True:
            with lock:
                snap = dict(state["snap"])
            frame = render_terminal(snap, tick)
            if ANSI:
                sys.stdout.write("\033[H\033[2J" + frame + "\n")
                sys.stdout.flush()
            elif tick == 0 or tick % max(4, args.poll_seconds) == 0 or snap.get("status") == "completed":
                print(frame, flush=True)
            if snap.get("status") == "completed":
                break
            tick += 1
            time.sleep(1)
    except KeyboardInterrupt:
        stop_event.set()
        print("\n[live-monitor] Stopped by user.")
        sys.exit(0)

    if state["snap"].get("conclusion") != "success":
        sys.exit(1)

    if args.stage:
        ed = "user" if state["snap"].get("branch") == "user-member-app" else args.edition
        sys.exit(stage_release_apk(ed))


if __name__ == "__main__":
    main()
