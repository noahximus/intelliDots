"""Simulated Mac session. No real processes, login items or windows are changed."""
import contextlib
import fcntl
import io
import json
from pathlib import Path
import runpy
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

SCRIPT = Path(__file__).resolve().parents[1] / "local/.local/bin/wm"


class SwitchTests(unittest.TestCase):
    def setUp(self):
        home = tempfile.TemporaryDirectory()
        self.addCleanup(home.cleanup)
        self.root = Path(home.name)
        self.config = self.root / "config.toml"
        self.lock = self.root / "wm.lock"
        self.cli = self.root / "spaceman"
        self.cli.touch()
        self.aero = "active"
        self.sm = "stopped"
        self.login = "disabled"
        self.events = []
        self.delay = []
        self.launch = "automatic"
        self.fail_event = None
        self.accessibility = True
        self.clock = 0
        self.main = runpy.run_path(str(SCRIPT))["main"]
        ns = self.main.__globals__
        self.error = ns["SwitchError"]
        ns.update(SM=self.cli, STATE=self.root, CONFIG=self.config,
                  AERO=self.root / "AeroSpace.app", LOCK=self.lock)
        ns["AERO"].mkdir()

    def fake_run(self, args, **kwargs):
        exe, *rest = map(str, args)
        name = Path(exe).name

        def result(out="", rc=0, err=""):
            return subprocess.CompletedProcess(args, rc, out, err)

        if name == "pgrep":
            state = {"AeroSpace": self.aero, "spaceman-agent": self.sm}[rest[-1]]
            return result(rc=int(state == "stopped"))
        if name == "aerospace" and rest == ["true"]:
            if self.aero == "disabled":
                return result("", 2, "AeroSpace server is disabled and doesn't accept commands.")
            return result(rc=int(self.aero != "active"))
        if name == "spaceman" and rest == ["ctl", "status"]:
            if self.delay:
                self.sm = self.delay.pop(0)
            if self.sm == "broken":
                return result("malformed")
            return result(json.dumps({"mode": self.sm, "busy": self.sm == "restoring"}))
        if name == "spaceman" and rest == ["ctl", "settings"]:
            return result(json.dumps({"launch_at_login": self.login, "accessibility": self.accessibility}))
        if name == "spaceman" and rest[0] == "config-check":
            return result(rc=int("invalid" in Path(rest[1]).read_text()))
        event = Path(rest[0]).name if name == "open" else " ".join(rest)
        self.events.append(event)
        if self.fail_event == event:
            return result("", 1, "simulated failure")
        if event == "Spaceman.app":
            self.assertNotEqual(self.aero, "active")
            self.sm = self.launch
        elif event in ("enable on", "AeroSpace.app"):
            self.assertEqual(self.sm, "stopped")
            self.aero = "active"
        elif event == "enable off":
            self.aero = "disabled"
        elif event == "ctl pause":
            self.sm = "restoring"
            self.delay = ["restoring", "paused"]
        elif event == "ctl quit":
            self.assertEqual(self.sm, "paused")
            self.sm = "stopped"
        elif event == "ctl resume":
            self.assertNotEqual(self.aero, "active")
            self.sm = "automatic"
        elif event == "ctl toggle-launch-at-login":
            self.login = "disabled" if self.login == "enabled" else "enabled"
        else:
            self.fail(f"Unexpected command {event}")
        return result()

    def tick(self, seconds):
        self.clock += seconds

    def invoke(self, *arguments):
        out = io.StringIO()
        with contextlib.ExitStack() as ctx:
            ctx.enter_context(patch.object(sys, "argv", ["wm", *arguments]))
            ctx.enter_context(patch.dict("os.environ", {}, clear=True))
            ctx.enter_context(patch("shutil.which", return_value="aerospace"))
            ctx.enter_context(patch("subprocess.run", self.fake_run))
            ctx.enter_context(patch("time.sleep", self.tick))
            ctx.enter_context(patch("time.monotonic", lambda: self.clock))
            ctx.enter_context(contextlib.redirect_stdout(out))
            ctx.enter_context(contextlib.redirect_stderr(out))
            self.main()
        return out.getvalue()

    def test_read_only_status(self):
        self.assertIn("AeroSpace: active", self.invoke("status"))
        self.assertFalse(self.config.exists())
        self.assertFalse(self.lock.exists())
        self.assertEqual(self.events, [])

    def test_round_trip_and_repeat(self):
        self.login = "enabled"
        self.invoke("use", "spaceman")
        self.assertEqual(self.config.read_bytes(), SCRIPT.parents[3].joinpath("spaceman/config.toml").read_bytes())
        self.invoke("use", "spaceman")
        self.invoke("use", "aerospace")
        self.invoke("use", "aerospace")
        self.assertEqual(self.events, ["enable off", "Spaceman.app", "ctl toggle-launch-at-login",
                                       "ctl pause", "ctl quit", "enable on"])

    def test_resume_preserves_local_config(self):
        self.sm = "paused"
        self.config.write_text("# custom")
        self.invoke("use", "spaceman")
        self.assertEqual(self.events, ["enable off", "ctl resume"])
        self.assertEqual(self.config.read_text(), "# custom")

    def test_bad_config_prevents_handoff(self):
        self.config.write_text("invalid")
        with self.assertRaises(self.error):
            self.invoke("use", "spaceman")
        self.assertFalse(self.events)

    def test_absent_install(self):
        self.cli.unlink()
        with self.assertRaisesRegex(self.error, "anomaly-spaceman"):
            self.invoke("use", "spaceman")
        self.assertFalse(self.events)

    def test_failed_launch_restores_aero(self):
        self.fail_event = "Spaceman.app"
        with self.assertRaises(self.error):
            self.invoke("use", "spaceman")
        self.assertEqual(self.events, ["enable off", "Spaceman.app", "enable on"])

    def test_failed_resume_restores_aero_only_after_quit(self):
        self.launch = "paused"
        self.fail_event = "ctl resume"
        with self.assertRaises(self.error):
            self.invoke("use", "spaceman")
        self.assertEqual(self.events[-3:], ["ctl pause", "ctl quit", "enable on"])

    def test_quit_failure_blocks_aero(self):
        self.aero, self.sm, self.fail_event = "disabled", "automatic", "ctl quit"
        with self.assertRaises(self.error):
            self.invoke("use", "aerospace")
        self.assertEqual(self.aero, "disabled")

    def test_crash_with_parked_windows_blocks_aero(self):
        self.aero = "disabled"
        (self.root / "parked-windows.json").write_text("[{}]")
        with self.assertRaisesRegex(self.error, "parked"):
            self.invoke("use", "aerospace")
        self.assertFalse(self.events)

    def test_unknown_aero_state_blocks_switch(self):
        self.aero = "unreachable"
        with self.assertRaises(self.error):
            self.invoke("use", "spaceman")
        self.assertFalse(self.events)

    def test_malformed_status_blocks_switch(self):
        self.sm = "broken"
        with self.assertRaises(ValueError):
            self.invoke("use", "spaceman")
        self.assertFalse(self.events)

    def test_first_run_waits_for_user(self):
        self.launch = "paused"
        self.accessibility = False

        def finish_setup(seconds):
            self.sm = "automatic"
            self.login = "enabled"

        self.tick = finish_setup
        self.invoke("use", "spaceman")
        self.assertEqual(self.events, ["enable off", "Spaceman.app", "ctl toggle-launch-at-login"])

    def test_cancel_during_setup(self):
        self.launch = "paused"
        self.accessibility = False

        with patch.object(self, "tick", side_effect=[KeyboardInterrupt(), None]):
            with self.assertRaises(KeyboardInterrupt):
                self.invoke("use", "spaceman")
        self.assertEqual(self.events[-3:], ["ctl pause", "ctl quit", "enable on"])

    def test_stuck_restoration_does_not_quit_or_enable(self):
        self.aero, self.sm = "disabled", "automatic"

        def stall(seconds):
            self.clock += 31
            self.delay = ["restoring"]

        self.tick = stall
        with self.assertRaisesRegex(self.error, "restored"):
            self.invoke("use", "aerospace")
        self.assertEqual(self.events, ["ctl pause"])

    def test_start_aero_when_stopped(self):
        self.aero, self.sm = "stopped", "automatic"
        self.invoke("use", "aerospace")
        self.assertEqual(self.events, ["ctl pause", "ctl quit", "AeroSpace.app"])

    def test_concurrent_switch_blocked(self):
        with self.lock.open("a") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            with self.assertRaisesRegex(self.error, "in progress"):
                self.invoke("use", "spaceman")
        self.assertFalse(self.events)


if __name__ == "__main__":
    unittest.main()
