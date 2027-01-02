"""Test against disposable loopback servers. Requires a local Cauldron checkout."""
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import os
from pathlib import Path
import socket
import subprocess
import tempfile
import threading
import unittest

cli = Path(__file__).resolve().parent / "cauldron/.local/bin/cauldron"


class Imitator(BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200)
        self.end_headers()
        self.wfile.write(b"Cauldron-v1")

    def log_message(self, *_):
        pass


class Control(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.env = dict(os.environ, CAULDRON_DATA=temp.name)

    def call(self, action, status=0):
        result = subprocess.run([cli, action], env=self.env, cwd="/private/tmp",
                                timeout=30, text=True, capture_output=True)
        self.assertEqual(result.returncode, status, result.stderr)
        return result.stdout + result.stderr

    def test_refuse_another_service_even_with_matching_health(self):
        with ThreadingHTTPServer(("127.0.0.1", 0), Imitator) as server:
            self.env["CAULDRON_PORT"] = str(server.server_port)
            threading.Thread(target=server.serve_forever, daemon=True).start()
            try:
                for action in ("stop", "start", "status"):
                    self.assertIn("Cannot verify", self.call(action, 1))
            finally:
                server.shutdown()

    def test_background_lifecycle(self):
        with socket.socket() as probe:
            probe.bind(("127.0.0.1", 0))
            self.env["CAULDRON_PORT"] = str(probe.getsockname()[1])
        self.assertIn("stopped", self.call("status", 1))
        first = self.call("start")
        try:
            self.assertIn("running", first)
            self.assertEqual(first, self.call("status"))
            self.assertEqual(first, self.call("start"))
        finally:
            self.call("stop")
        self.assertIn("already stopped", self.call("stop"))
        self.assertIn("stopped", self.call("status", 1))


if __name__ == "__main__":
    unittest.main()
