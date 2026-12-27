import os
import pty
import subprocess
import tempfile
import time
import unittest
from pathlib import Path

TOOL = Path(__file__).resolve().parent.parent / "tools" / "niri-login"


class NiriLoginTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.bin = Path(tmp.name)
        self.fake("niri-glass-session", "echo RAN glass")
        self.fake("niri-session", "echo RAN stock")
        self.fake("niri-glass-check", "exit 0")
        # Every test needs these two, or the tool would query the real desktop.
        self.calls = self.bin / "calls"
        self.calls.touch()
        self.fake("systemctl", f'''echo "$*" >>'{self.calls}'
[ "$2" = show ] || exit 0
for unit; do :; done
cat '{self.bin}'/"$unit.show" 2>/dev/null || echo ActiveState=inactive''')
        self.fake("loginctl", f'cat \'{self.bin}\'/"login-$2" 2>/dev/null || exit 1')

    def fake(self, name, body):
        path = self.bin / name
        path.write_text(f"#!/bin/sh\n{body}\n")
        path.chmod(0o755)

    def desktop(self, unit, login, state=None, active="active"):
        """Pretend `unit` is running and belongs to login session `login`."""
        env = {"PATH": "/usr/bin"}
        if login is not None:
            env["XDG_SESSION_ID"] = login
        proc = subprocess.Popen(["sleep", "30"], env=env)
        self.addCleanup(proc.wait)
        self.addCleanup(proc.kill)
        (self.bin / f"{unit}.show").write_text(
            f"MainPID={proc.pid}\nActiveState={active}\n")
        if state is not None:
            (self.bin / f"login-{login}").write_text(f"{state}\n")

    def env(self, **extra):
        return dict(os.environ, PATH=f"{self.bin}:/usr/bin",
                    **{"NIRI_LOGIN_TIMEOUT": "1", "NIRI_LOGIN_NOTICE": "0",
                       "NIRI_LOGIN_CONFIRM": "1", **extra})

    def run_login(self, keys):
        return subprocess.run([TOOL], input=keys, env=self.env(), text=True,
                              capture_output=True, timeout=10)

    def run_tool(self, keys):
        return self.run_login(keys).stdout

    def stops(self):
        return [line for line in self.calls.read_text().splitlines()
                if " show " not in line]

    def assert_refused(self, result):
        self.assertEqual(result.returncode, 1)
        self.assertNotIn("RAN", result.stdout)
        self.assertEqual(self.stops(), [])

    def test_two_starts_stock(self):
        self.assertIn("RAN stock", self.run_tool("2"))

    def test_one_and_enter_start_glass(self):
        for keys in ("1", "\n"):
            self.assertIn("RAN glass", self.run_tool(keys))

    def test_other_key_starts_glass(self):
        self.assertIn("RAN glass", self.run_tool("x"))

    def test_no_input_starts_glass(self):
        self.assertIn("RAN glass", self.run_tool(""))

    def test_timeout_starts_glass(self):
        read, write = os.pipe()
        self.addCleanup(os.close, read)
        self.addCleanup(os.close, write)
        out = subprocess.run([TOOL], stdin=read, env=self.env(), text=True,
                             capture_output=True, timeout=10).stdout
        self.assertIn("RAN glass", out)

    def test_broken_glass_falls_back_to_stock(self):
        self.fake("niri-glass-check", "echo missing >&2; exit 1")
        out = self.run_tool("1")
        self.assertIn("RAN stock", out)
        self.assertNotIn("RAN glass", out)

    def test_missing_check_still_offers_menu(self):
        (self.bin / "niri-glass-check").unlink()
        self.assertIn("RAN glass", self.run_tool("1"))

    def test_keys_typed_before_menu_are_ignored(self):
        master, slave = pty.openpty()
        self.addCleanup(os.close, master)
        env = self.env(NIRI_LOGIN_TIMEOUT="3")
        os.write(master, b"\r\r")
        proc = subprocess.Popen([TOOL], stdin=slave, stdout=subprocess.PIPE,
                                env=env, text=True)
        os.close(slave)
        time.sleep(1)
        os.write(master, b"2")
        self.assertIn("RAN stock", proc.communicate(timeout=10)[0])

    def test_no_leftover_shows_only_the_menu(self):
        result = self.run_login("2")
        self.assertIn("RAN stock", result.stdout)
        self.assertNotIn("still running", result.stdout)
        self.assertEqual(result.stderr, "")
        self.assertEqual(self.stops(), [])
        self.assertIn("niri.service", self.calls.read_text())
        self.assertIn("niri-glass.service", self.calls.read_text())

    def test_failing_systemctl_shows_the_normal_menu(self):
        self.fake("systemctl", "exit 1")
        result = self.run_login("2")
        self.assertIn("RAN stock", result.stdout)
        self.assertNotIn("still running", result.stdout)

    def test_leftover_closed_with_c_then_menu_works(self):
        for unit in ("niri.service", "niri-glass.service"):
            for active in ("active", "activating", "reloading", "deactivating"):
                with self.subTest(unit=unit, active=active):
                    self.calls.write_text("")
                    for old in self.bin.glob("*.show"):
                        old.unlink()
                    self.desktop(unit, "3", "closing", active)
                    out = self.run_tool("c2")
                    self.assertIn("unsaved work", out)
                    self.assertIn("Closing...", out)
                    self.assertIn("RAN stock", out)
                    self.assertEqual(self.stops(), [f"--user stop {unit}"])

    def test_both_leftovers_are_closed_together(self):
        self.desktop("niri.service", "3")
        self.desktop("niri-glass.service", "4", "closing")
        self.assertIn("RAN glass", self.run_tool("c1"))
        self.assertEqual(self.stops(),
                         ["--user stop niri.service niri-glass.service"])

    def test_leftover_kept_on_any_other_answer(self):
        self.desktop("niri.service", "3", "closing")
        for keys in ("\n", "x", "C", "2", ""):
            with self.subTest(keys=keys):
                result = self.run_login(keys)
                self.assertIn("unsaved work", result.stdout)
                self.assert_refused(result)

    def test_leftover_prompt_times_out_without_changes(self):
        self.desktop("niri.service", "3", "closing")
        read, write = os.pipe()
        self.addCleanup(os.close, read)
        self.addCleanup(os.close, write)
        result = subprocess.run([TOOL], stdin=read, env=self.env(), text=True,
                                capture_output=True, timeout=10)
        self.assertIn("unsaved work", result.stdout)
        self.assert_refused(result)

    def test_desktop_of_a_live_login_is_never_touched(self):
        for state in ("active", "online"):
            with self.subTest(state=state):
                self.desktop("niri-glass.service", "5", state)
                result = self.run_login("c1")
                self.assertIn("already open in another login", result.stdout)
                self.assertIn("Log out there first", result.stdout)
                self.assertNotIn("unsaved work", result.stdout)
                self.assert_refused(result)

    def test_one_live_owner_among_two_units_refuses(self):
        self.desktop("niri.service", "3", "closing")
        self.desktop("niri-glass.service", "5", "active")
        result = self.run_login("c1")
        self.assertIn("already open in another login", result.stdout)
        self.assertNotIn("unsaved work", result.stdout)
        self.assert_refused(result)

    def test_unknown_owner_counts_as_leftover(self):
        self.desktop("niri.service", None)
        result = self.run_login("\n")
        self.assertIn("unsaved work", result.stdout)
        self.assert_refused(result)

    def test_failed_stop_asks_for_a_restart(self):
        self.desktop("niri.service", "3", "closing")
        self.fake("systemctl", f'''[ "$2" = stop ] && exit 1
for unit; do :; done
cat '{self.bin}'/"$unit.show" 2>/dev/null || echo ActiveState=inactive''')
        result = self.run_login("c1")
        self.assertIn("Restart the computer", result.stdout)
        self.assertEqual(result.returncode, 1)
        self.assertNotIn("RAN", result.stdout)

    def test_enter_after_c_does_not_pick_in_the_menu(self):
        self.desktop("niri.service", "3", "closing")
        master, slave = pty.openpty()
        self.addCleanup(os.close, master)
        env = self.env(NIRI_LOGIN_TIMEOUT="3", NIRI_LOGIN_CONFIRM="5")
        proc = subprocess.Popen([TOOL], stdin=slave, stdout=subprocess.PIPE,
                                env=env, text=True)
        os.close(slave)
        time.sleep(1)
        os.write(master, b"c\r")
        time.sleep(1)
        os.write(master, b"2")
        self.assertIn("RAN stock", proc.communicate(timeout=10)[0])


if __name__ == "__main__":
    unittest.main()
