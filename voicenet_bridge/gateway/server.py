#!/usr/bin/env python3
"""Token-authenticated SQLite message queue for VoiceNet experiments."""

from __future__ import annotations

import argparse
import json
import os
import secrets
import sqlite3
import time
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlparse


class GatewayStore:
    def __init__(self, path: str | Path):
        self.path = str(path)
        Path(self.path).parent.mkdir(parents=True, exist_ok=True)
        with self._connect() as db:
            db.execute(
                """CREATE TABLE IF NOT EXISTS messages (
                    id TEXT PRIMARY KEY,
                    client_id TEXT NOT NULL,
                    priority INTEGER NOT NULL CHECK(priority BETWEEN 1 AND 4),
                    payload TEXT NOT NULL,
                    status TEXT NOT NULL CHECK(status IN ('queued','in_flight','acked')),
                    attempts INTEGER NOT NULL DEFAULT 0,
                    created_at REAL NOT NULL,
                    acked_at REAL
                )"""
            )

    def _connect(self) -> sqlite3.Connection:
        db = sqlite3.connect(self.path)
        db.row_factory = sqlite3.Row
        return db

    def enqueue(self, payload: object, priority: int = 1, client_id: str = "anonymous") -> dict:
        if priority not in (1, 2, 3, 4):
            raise ValueError("priority must be between 1 and 4")
        item = {
            "id": secrets.token_hex(8),
            "client_id": client_id[:96],
            "priority": priority,
            "payload": payload,
            "status": "queued",
            "attempts": 0,
            "created_at": time.time(),
        }
        with self._connect() as db:
            db.execute(
                "INSERT INTO messages(id,client_id,priority,payload,status,attempts,created_at) VALUES(?,?,?,?,?,?,?)",
                (item["id"], item["client_id"], priority, json.dumps(payload, separators=(",", ":")), "queued", 0, item["created_at"]),
            )
        return item

    def next(self) -> dict | None:
        with self._connect() as db:
            row = db.execute(
                "SELECT * FROM messages WHERE status IN ('queued','in_flight') ORDER BY priority ASC, created_at ASC LIMIT 1"
            ).fetchone()
            if row is None:
                return None
            db.execute(
                "UPDATE messages SET status='in_flight', attempts=attempts+1 WHERE id=?",
                (row["id"],),
            )
            result = dict(row)
            result["status"] = "in_flight"
            result["attempts"] = int(row["attempts"]) + 1
            result["payload"] = json.loads(row["payload"])
            return result

    def ack(self, message_id: str) -> bool:
        with self._connect() as db:
            result = db.execute(
                "UPDATE messages SET status='acked', acked_at=? WHERE id=? AND status='in_flight'",
                (time.time(), message_id),
            )
            return result.rowcount == 1

    def counts(self) -> dict[str, int]:
        with self._connect() as db:
            rows = db.execute("SELECT status, COUNT(*) AS count FROM messages GROUP BY status").fetchall()
        return {row["status"]: int(row["count"]) for row in rows}


def create_server(store: GatewayStore, token: str, bind: str = "127.0.0.1", port: int = 8787) -> ThreadingHTTPServer:
    if not token:
        raise ValueError("gateway token must not be empty")

    class Handler(BaseHTTPRequestHandler):
        server_version = "VoiceNetGateway/0.1"

        def _json(self, status: int, body: object) -> None:
            raw = json.dumps(body, separators=(",", ":")).encode("utf-8")
            self.send_response(status)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(raw)))
            self.end_headers()
            self.wfile.write(raw)

        def _authorized(self) -> bool:
            return secrets.compare_digest(self.headers.get("Authorization", ""), f"Bearer {token}")

        def _body(self) -> dict:
            length = int(self.headers.get("Content-Length", "0"))
            if length > 64 * 1024:
                raise ValueError("request body too large")
            value = json.loads(self.rfile.read(length) or b"{}")
            if not isinstance(value, dict):
                raise ValueError("JSON body must be an object")
            return value

        def do_GET(self) -> None:  # noqa: N802
            path = urlparse(self.path).path
            if path == "/healthz":
                self._json(HTTPStatus.OK, {"ok": True, "service": "voicenet-gateway", "counts": store.counts()})
                return
            if not self._authorized():
                self._json(HTTPStatus.UNAUTHORIZED, {"error": "unauthorized"})
                return
            if path == "/v1/messages/next":
                self._json(HTTPStatus.OK, {"message": store.next()})
                return
            self._json(HTTPStatus.NOT_FOUND, {"error": "not_found"})

        def do_POST(self) -> None:  # noqa: N802
            if not self._authorized():
                self._json(HTTPStatus.UNAUTHORIZED, {"error": "unauthorized"})
                return
            path = urlparse(self.path).path
            try:
                body = self._body()
                if path == "/v1/messages":
                    if "payload" not in body:
                        raise ValueError("payload is required")
                    item = store.enqueue(body["payload"], int(body.get("priority", 1)), str(body.get("client_id", "anonymous")))
                    self._json(HTTPStatus.ACCEPTED, {"message": item})
                    return
                if path.startswith("/v1/messages/") and path.endswith("/ack"):
                    message_id = path.split("/")[-2]
                    self._json(HTTPStatus.OK, {"acked": store.ack(message_id)})
                    return
            except (TypeError, ValueError, json.JSONDecodeError) as exc:
                self._json(HTTPStatus.BAD_REQUEST, {"error": str(exc)})
                return
            self._json(HTTPStatus.NOT_FOUND, {"error": "not_found"})

        def log_message(self, _format: str, *_args: object) -> None:
            return

    return ThreadingHTTPServer((bind, port), Handler)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--bind", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=8787)
    parser.add_argument("--db", default=".workstation/voicenet_gateway.db")
    args = parser.parse_args()
    token = os.environ.get("VOICENET_GATEWAY_TOKEN", "").strip()
    if not token:
        parser.error("set VOICENET_GATEWAY_TOKEN before starting the gateway")
    server = create_server(GatewayStore(args.db), token, args.bind, args.port)
    print(f"VoiceNet gateway listening on http://{args.bind}:{args.port}")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
