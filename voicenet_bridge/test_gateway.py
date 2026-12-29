import json
import tempfile
import threading
import unittest
import urllib.error
import urllib.request
from pathlib import Path

from gateway.server import GatewayStore, create_server


class VoiceNetGatewayTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.server = create_server(GatewayStore(Path(self.temp.name) / "queue.db"), "test-token", port=0)
        self.thread = threading.Thread(target=self.server.serve_forever, daemon=True)
        self.thread.start()
        self.base = f"http://127.0.0.1:{self.server.server_port}"

    def tearDown(self):
        self.server.shutdown()
        self.server.server_close()
        self.thread.join(timeout=2)
        self.temp.cleanup()

    def request(self, method, path, body=None, token="test-token"):
        data = json.dumps(body).encode() if body is not None else None
        request = urllib.request.Request(f"{self.base}{path}", data=data, method=method)
        if token is not None:
            request.add_header("Authorization", f"Bearer {token}")
        if data:
            request.add_header("Content-Type", "application/json")
        with urllib.request.urlopen(request) as response:
            return response.status, json.loads(response.read())

    def test_health_is_public_but_message_queue_requires_token(self):
        status, body = self.request("GET", "/healthz", token=None)
        self.assertEqual(status, 200)
        self.assertTrue(body["ok"])
        with self.assertRaises(urllib.error.HTTPError) as error:
            self.request("GET", "/v1/messages/next", token="wrong")
        self.assertEqual(error.exception.code, 401)

    def test_priority_and_ack_lifecycle(self):
        _, media = self.request("POST", "/v1/messages", {"payload": {"kind": "media"}, "priority": 4})
        self.request("POST", "/v1/messages", {"payload": {"kind": "status"}, "priority": 1})
        _, next_message = self.request("GET", "/v1/messages/next")
        message = next_message["message"]
        self.assertEqual(message["payload"]["kind"], "status")
        self.assertEqual(message["attempts"], 1)
        _, ack = self.request("POST", f"/v1/messages/{message['id']}/ack", {})
        self.assertTrue(ack["acked"])
        self.assertNotEqual(media["message"]["id"], message["id"])


if __name__ == "__main__":
    unittest.main()
