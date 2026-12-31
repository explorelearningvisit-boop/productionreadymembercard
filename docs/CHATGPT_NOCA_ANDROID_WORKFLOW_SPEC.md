# NOCA + Antigravity + Android Gateway & Live Flutter Workflow Spec

Extracted from owner-supplied ChatGPT architecture discussion (`https://chatgpt.com/share/6b36ac95-88b0-83ec-8b71-d9193bf2e7b6?ogimg=cncp1`) and grounded to verified device telemetry.

## 1. Verified Device Profile
- **Model:** Xiaomi `21091116I`
- **OS / SDK:** Android `13` (API `33`)
- **Physical Resolution:** `1080x2400`
- **Local Control Bridges Verified:**
  - Wireless ADB (`adb devices` -> `localhost:<port>`, `input tap` exit `0`)
  - Shizuku `rish` (`uid=2000(shell)`)
  - Node.js `v26.13.1` (`npm`/`npx` available in Termux)
  - Official `.noca/bin/noca` CLI (`noca mcp add/check/list/relay`)

## 2. Core Owner Intent & Dual-Channel Architecture
1. **Production / Release Channel (Unchanged):** GitHub Actions (`android-build.yml`) builds optimized ARM64 `app-release.apk` (and `[debug]` builds `app-debug.apk`).
2. **Live Development / Debug Channel (Hot Reload):** Persistent Flutter debug session (`flutter attach` FIFO via `tool/hot_reload_attach.sh` or `tool/cloud_noca_bridge.sh --attach`) over `gh codespace ssh` reverse tunnel (`-R 18766:127.0.0.1:8766 -R 15037:127.0.0.1:5037`) solves the mobile/cloud NAT boundary without exposing raw ADB to the public internet.
3. **Both Worlds United (Cloud NOCA + Antigravity Coding + Real Phone Verification):**
   - **Antigravity / Coding Workspace:** Dart edits, branch validation, CI orchestration.
   - **NOCA Agent Supervisor (`:8765`):** Continuous visual QA + multi-cursor orchestration (`tool/noca_continuous_supervisor.py`).
   - **NOCA Android Controller (`:8000/:8001/:8002` + `tool/noca_android_mcp.py`):** Observation-bound mobile controller with:
     - `GET /v1/device/status` (ADB, Shizuku, Android version, `1080x2400`, foreground app, lock state)
     - `GET /v1/observe` (Screenshot + monotonic `stateId` + `uiautomator` UI tree)
     - `POST /v1/device/lock` (`acquire`/`release` Shared Device Lock mutex so NOCA & Antigravity never send conflicting gestures)
     - `POST /v1/actions/{tap,swipe,drag,long_press,type,scroll,back,home,launch}` with normalized `0.0..1.0` coordinates, `stateId` staleness rejection (`409`), `command_id` idempotency, security redaction/blocklist, post-action verification observation (`observation_id`), and `/v1/audit` log.
4. **MCP Compatibility:**
   - Zero-dependency pure Python STDIO MCP server: `python3 tool/noca_android_mcp.py` (`noca mcp add android -- python3 tool/noca_android_mcp.py`).
   - Desktop/X11 host compatibility: `npx scrcpy-mcp` when full `scrcpy` video mirroring host is attached.
