#!/usr/bin/env python3
"""
Patch ~/.antigem-web/app/dist on Cloud Codespace for:
  1. HTTP gzip compression + ETag + long Cache-Control (saves 75-95% data on reload)
  2. WebSocket perMessageDeflate enabled on /ws and /term (compresses chat history)
  3. Offline-first Service Worker (sw.js) + IndexedDB snapshot cache
  4. Mobile-parity Drawer width (>= 88vw instead of 200px), clear AGY/OC/CX/CC badges,
     and clean human chat titles extracted from FTS/OpenCode/Codex DBs into cloud-titles.json.
"""
from __future__ import annotations

import json
import pathlib
import re
import shutil
import sqlite3

APP_DIST = pathlib.Path.home() / ".antigem-web" / "app" / "dist"
WEB_SERVER = APP_DIST / "web-server.js"
WEBVIEW = APP_DIST / "webview"
PATCH_DIR = pathlib.Path(__file__).resolve().parent / "cloud_web_patch"


def clean_text(raw: str) -> str:
    txt = re.sub(r"<antigem-expansion[^>]*>.*?</antigem-expansion>", " ", raw, flags=re.S)
    txt = re.sub(r"<antigem_context[^>]*>.*?</antigem_context>", " ", txt, flags=re.S)
    txt = re.sub(r"<talker_agent_context>.*?</talker_agent_context>", " ", txt, flags=re.S)
    txt = re.sub(r"<!--\s*thought:[^>]*-->", " ", txt, flags=re.S)
    txt = re.sub(r"<[^>]+>", " ", txt)
    txt = re.sub(r"\s+", " ", txt).strip()
    if txt.lower().startswith(("antigem-expansion", "thought:", "antigem agent memory")):
        return ""
    return txt[:68]


def hydrate_titles() -> dict[str, str]:
    titles: dict[str, str] = {}
    sum_db = pathlib.Path.home() / ".gemini" / "antigravity-ide" / "conversation_summaries.db"
    if sum_db.exists():
        con = sqlite3.connect(str(sum_db))
        rows = con.execute("SELECT conversation_id, title FROM conversation_summaries").fetchall()
        for cid, existing in rows:
            if existing and existing.strip():
                titles[cid] = existing.strip()
                continue
            fts_rows = con.execute(
                "SELECT user_body FROM conversations_fts WHERE conversation_id=? ORDER BY chunk_index LIMIT 4",
                (cid,),
            ).fetchall()
            candidate = ""
            for (ub,) in fts_rows:
                c = clean_text(ub or "")
                if c and len(c) > 3 and not c.startswith("{"):
                    candidate = c
                    break
            if candidate:
                titles[cid] = candidate
                try:
                    con.execute("UPDATE conversation_summaries SET title=? WHERE conversation_id=? AND (title='' OR title IS NULL)", (candidate, cid))
                except Exception:
                    pass
        con.commit()
        con.close()

    oc_db = pathlib.Path.home() / ".local" / "share" / "opencode" / "opencode.db"
    if oc_db.exists():
        con = sqlite3.connect(str(oc_db))
        for tbl in ("session_v2", "session"):
            try:
                for sid, title in con.execute(f"SELECT id, title FROM {tbl}").fetchall():
                    c = clean_text(title or "")
                    if c:
                        titles[sid] = c
            except Exception:
                pass
        con.close()

    cx_db = pathlib.Path.home() / ".codex" / "state_5.sqlite"
    if cx_db.exists():
        try:
            con = sqlite3.connect(str(cx_db))
            for tid, title in con.execute("SELECT id, title FROM threads").fetchall():
                c = clean_text(title or "")
                if c:
                    titles[tid] = c
            con.close()
        except Exception:
            pass

    (WEBVIEW / "cloud-titles.json").write_text(json.dumps(titles, ensure_ascii=False), encoding="utf-8")
    return titles


def patch_web_server() -> None:
    if not WEB_SERVER.exists():
        raise SystemExit(f"Missing {WEB_SERVER}")
    orig = WEB_SERVER.with_suffix(".js.orig")
    if not orig.exists():
        shutil.copy2(WEB_SERVER, orig)
    src = orig.read_text(encoding="utf-8")

    # 0. Fix cross-site redirect cookie loss on mobile Chrome/Oppo (SameSite=Strict -> SameSite=Lax)
    #    and add an interactive key input form to keyPage instead of a dead-end message.
    src = src.replace(
        '"set-cookie": `${cookieName}=${encodeURIComponent(token)}; Path=/; HttpOnly; SameSite=Strict; Max-Age=31536000`,',
        '"set-cookie": `${cookieName}=${encodeURIComponent(token)}; Path=/; HttpOnly; SameSite=Lax; Max-Age=31536000${(req.headers["x-forwarded-proto"] === "https" || String(req.headers.host || "").endsWith(".ts.net")) ? "; Secure" : ""}`,',
    )
    old_keypage = """var keyPage = `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>AntiGem</title>
<style>body{font:15px/1.5 system-ui,sans-serif;background:#111217;color:#e6e8ee;display:grid;place-items:center;height:100vh;margin:0}
main{max-width:460px;padding:24px}code{background:#22252d;padding:2px 6px;border-radius:6px}</style></head>
<body><main><h2>AntiGem needs its key</h2><p>Open the link that <code>antigem</code> printed in the terminal (it ends with <code>?token=\\u2026</code>).
The key keeps other websites from reaching your agents.</p><p>Lost it? Run <code>antigem --key</code>.</p></main></body></html>`;"""
    new_keypage = """var keyPage = `<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width"><title>AntiGem</title>
<style>body{font:15px/1.5 system-ui,sans-serif;background:#111217;color:#e6e8ee;display:grid;place-items:center;height:100vh;margin:0}
main{max-width:440px;width:90%;padding:24px;background:#171a23;border:1px solid #262b38;border-radius:16px}
code{background:#22252d;padding:2px 6px;border-radius:6px}
form{display:flex;gap:8px;margin-top:14px;flex-wrap:wrap}
input{flex:1;min-width:180px;padding:10px 12px;border-radius:10px;border:1px solid #303748;background:#0e1017;color:#fff;font-size:14px}
button{padding:10px 16px;border-radius:10px;border:0;background:#a3e635;color:#0b1106;font-weight:700;cursor:pointer;font-size:14px}</style></head>
<body><main><h2>AntiGem needs its key</h2><p>Paste your AntiGem key below, or open the link with <code>?token=\\u2026</code>.</p>
<form method="GET" action="/"><input name="token" type="password" placeholder="Paste key here..." required><button type="submit">Open AntiGem</button></form>
<p style="margin-top:14px;font-size:13px;color:#94a3b8">Lost it? Run <code>antigem --key</code> or open your 1-Tap Universal Link.</p></main></body></html>`;"""
    if old_keypage in src:
        src = src.replace(old_keypage, new_keypage, 1)

    # 1. Enable WebSocket compression (perMessageDeflate)
    src = src.replace(
        "var wss = new import_websocket_server.default({ noServer: true, maxPayload: 256 * 1024 * 1024, perMessageDeflate: false });",
        "var wss = new import_websocket_server.default({ noServer: true, maxPayload: 256 * 1024 * 1024, perMessageDeflate: { zlibDeflateOptions: { level: 6 }, threshold: 512 } });",
    )
    src = src.replace(
        "var termWss = new import_websocket_server.default({ noServer: true, maxPayload: 16 * 1024 * 1024, perMessageDeflate: false });",
        "var termWss = new import_websocket_server.default({ noServer: true, maxPayload: 16 * 1024 * 1024, perMessageDeflate: { zlibDeflateOptions: { level: 6 }, threshold: 512 } });",
    )

    # 2. Replace uncompressed no-cache static handler with gzip + ETag + smart Cache-Control
    old_block = """  import_node_fs53.default.stat(file, (err, st) => {
    if (err || !st.isFile()) {
      res.writeHead(404).end("Not found");
      return;
    }
    const mtime = st.mtime.toUTCString();
    if (req.headers["if-modified-since"] === mtime) {
      res.writeHead(304).end();
      return;
    }
    res.writeHead(200, {
      "content-type": TYPES[import_node_path59.default.extname(file).toLowerCase()] ?? "application/octet-stream",
      "content-length": st.size,
      "cache-control": "no-cache",
      "last-modified": mtime,
      "x-content-type-options": "nosniff",
      "referrer-policy": "no-referrer"
    });
    if (req.method === "HEAD") res.end();
    else import_node_fs53.default.createReadStream(file).pipe(res);
  });"""

    new_block = """  import_node_fs53.default.stat(file, (err, st) => {
    if (err || !st.isFile()) {
      res.writeHead(404).end("Not found");
      return;
    }
    const mtime = st.mtime.toUTCString();
    const etag = `W/"${st.size}-${Math.floor(st.mtimeMs)}"`;
    if (req.headers["if-none-match"] === etag || req.headers["if-modified-since"] === mtime) {
      res.writeHead(304, { "etag": etag }).end();
      return;
    }
    const ext = import_node_path59.default.extname(file).toLowerCase();
    const ctype = TYPES[ext] ?? "application/octet-stream";
    const isSw = rel === "/sw.js";
    const isImmutable = !isSw && (url.searchParams.has("v") || /\\/(chunk-|asset-)[^/]+/.test(rel) || rel.startsWith("/assets/") || rel.startsWith("/web-assets/") || ext === ".woff2" || ext === ".ttf");
    const cc = isSw ? "no-cache" : isImmutable ? "public, max-age=31536000, immutable" : "public, max-age=120, stale-while-revalidate=86400";
    const extraHeaders = isSw ? { "service-worker-allowed": "/" } : {};
    const compressible = st.size >= 512 && (ext === ".html" || ext === ".js" || ext === ".mjs" || ext === ".css" || ext === ".svg" || ext === ".json");
    const acceptsGzip = compressible && String(req.headers["accept-encoding"] || "").includes("gzip");
    if (acceptsGzip) {
      const cacheMap = (globalThis.__bgGzipCache = globalThis.__bgGzipCache || new Map());
      const ck = `${file}:${st.size}:${Math.floor(st.mtimeMs)}`;
      let gz = cacheMap.get(ck);
      if (!gz) {
        gz = require("node:zlib").gzipSync(import_node_fs53.default.readFileSync(file), { level: 6 });
        if (cacheMap.size > 200) cacheMap.clear();
        cacheMap.set(ck, gz);
      }
      res.writeHead(200, {
        "content-type": ctype,
        "content-encoding": "gzip",
        "vary": "Accept-Encoding",
        "content-length": gz.length,
        "cache-control": cc,
        "etag": etag,
        "last-modified": mtime,
        "x-content-type-options": "nosniff",
        "referrer-policy": "no-referrer",
        ...extraHeaders
      });
      if (req.method === "HEAD") res.end();
      else res.end(gz);
      return;
    }
    res.writeHead(200, {
      "content-type": ctype,
      "content-length": st.size,
      "cache-control": cc,
      "etag": etag,
      "last-modified": mtime,
      "x-content-type-options": "nosniff",
      "referrer-policy": "no-referrer",
      ...extraHeaders
    });
    if (req.method === "HEAD") res.end();
    else import_node_fs53.default.createReadStream(file).pipe(res);
  });"""

    if old_block not in src:
        raise SystemExit("Static handler target block not found in web-server.js.orig")
    src = src.replace(old_block, new_block, 1)
    WEB_SERVER.write_text(src, encoding="utf-8")


def patch_webview_assets() -> None:
    for fname in ("sw.js", "cloud-perf-ux.css", "cloud-perf-ux.js"):
        shutil.copy2(PATCH_DIR / fname, WEBVIEW / fname)

    idx = WEBVIEW / "index.html"
    orig_idx = WEBVIEW / "index.html.orig"
    if not orig_idx.exists():
        shutil.copy2(idx, orig_idx)
    html = orig_idx.read_text(encoding="utf-8")
    inject = (
        '    <link rel="stylesheet" href="./cloud-perf-ux.css?v=3">\n'
        '    <script defer src="./cloud-perf-ux.js?v=3"></script>\n'
        '  </head>'
    )
    html = html.replace("  </head>", inject, 1)
    idx.write_text(html, encoding="utf-8")


def main() -> int:
    if not APP_DIST.exists():
        raise SystemExit(f"Cloud AntiGem dist missing at {APP_DIST}")
    patch_web_server()
    patch_webview_assets()
    titles = hydrate_titles()
    print(json.dumps({"ok": True, "patched": str(APP_DIST), "hydrated_titles": len(titles)}))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
