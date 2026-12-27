import os
import subprocess
import tempfile
import unittest
from pathlib import Path

TOOLS = Path(__file__).resolve().parent.parent / "tools"

CONFIG = 'include "modules/effects.kdl"\n'
EFFECTS = """window-rule {
    background-effect {
        blur true
        liquid-glass {
            refraction-strength 6.0
        }
    }
}
"""


class ToolTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.tmp = Path(tmp.name)
        self.bin = self.tmp / "bin"
        self.bin.mkdir()
        self.env = dict(os.environ, PATH=f"{self.bin}:{os.environ['PATH']}")

    def fake(self, name, body):
        path = self.bin / name
        path.write_text(f"#!/bin/sh\n{body}\n")
        path.chmod(0o755)
        return path

    def run_tool(self, tool, *args):
        return subprocess.run([TOOLS / tool, *args], env=self.env,
                              capture_output=True, text=True, timeout=30)


class CheckTest(ToolTest):
    def setUp(self):
        super().setUp()
        self.binary = self.tmp / "niri-glass"
        self.binary.write_text("not really a binary\n")

    def test_check_ok_is_silent(self):
        self.fake("ldd", 'echo "\tlibc.so.6 => /usr/lib/libc.so.6 (0x1)"')
        r = self.run_tool("niri-glass-check", self.binary)
        self.assertEqual((r.returncode, r.stdout + r.stderr), (0, ""))

    def test_check_reports_missing_library(self):
        self.fake("ldd", 'echo "\tlibc.so.6 => /usr/lib/libc.so.6 (0x1)"\n'
                         'echo "\tlibfoo.so.3 => not found"\n'
                         'echo "\tlibbar.so.1 => not found"')
        r = self.run_tool("niri-glass-check", self.binary)
        self.assertEqual(r.returncode, 1)
        for text in ("libfoo.so.3", "libbar.so.1", "不要注销或重启"):
            self.assertIn(text, r.stdout + r.stderr)
        self.assertNotIn("libc.so.6", r.stdout + r.stderr)

    def test_check_missing_binary(self):
        missing = self.tmp / "no-such-binary"
        r = self.run_tool("niri-glass-check", missing)
        self.assertEqual(r.returncode, 1)
        self.assertIn(str(missing), r.stdout + r.stderr)


class FallbackTest(ToolTest):
    def setUp(self):
        super().setUp()
        self.src = self.tmp / "niri"
        self.dst = self.tmp / "niri-fallback"
        (self.src / "modules").mkdir(parents=True)
        (self.src / "config.kdl").write_text(CONFIG)
        (self.src / "modules/effects.kdl").write_text(EFFECTS)
        self.env["NIRI_BIN"] = str(self.fake("niri", 'exit "${FAKE_STATUS:-0}"'))

    def make(self, *args):
        return self.run_tool("make-fallback", *(args or (self.src, self.dst)))

    def generated(self):
        return (self.dst / "modules/effects.kdl").read_text()

    def snapshot(self, root):
        return {str(p.relative_to(root)): p.read_bytes()
                for p in root.rglob("*") if p.is_file()}

    def test_fallback_strips_liquid_glass(self):
        r = self.make()
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertNotIn("liquid-glass", self.generated())
        self.assertIn("blur true", self.generated())
        self.assertEqual((self.dst / "config.kdl").read_text(), CONFIG)

    def test_fallback_keeps_source_untouched(self):
        before = self.snapshot(self.src)
        self.assertEqual(self.make().returncode, 0)
        self.assertEqual(self.snapshot(self.src), before)

    def test_fallback_leaves_out_window_buttons(self):
        rules = self.tmp / "rules.kdl"
        rules.write_text("window-rule { traffic-lights x=1; }\n")
        (self.src / "traffic-lights.kdl").symlink_to(rules)
        self.assertEqual(self.make().returncode, 0)
        self.assertFalse((self.dst / "traffic-lights.kdl").exists())
        self.assertTrue(rules.exists() and (self.src / "traffic-lights.kdl").is_symlink())

    def test_fallback_follows_later_edits(self):
        self.assertEqual(self.make().returncode, 0)
        with (self.src / "modules/effects.kdl").open("a") as f:
            f.write("// added later\n")
        self.assertEqual(self.make().returncode, 0)
        self.assertIn("// added later", self.generated())
        self.assertEqual(sorted(p.name for p in self.tmp.iterdir()),
                         ["bin", "niri", "niri-fallback"])

    def test_fallback_invalid_keeps_previous(self):
        self.assertEqual(self.make().returncode, 0)
        before = self.snapshot(self.dst)
        (self.src / "modules/effects.kdl").write_text("broken {\n")
        self.env["FAKE_STATUS"] = "1"
        r = self.make()
        self.assertEqual(r.returncode, 1)
        self.assertEqual(self.snapshot(self.dst), before)
        self.assertEqual(sorted(p.name for p in self.tmp.iterdir()),
                         ["bin", "niri", "niri-fallback"])

    def test_fallback_skips_braces_in_strings_and_comments(self):
        (self.src / "modules/effects.kdl").write_text("""// liquid-glass { in a comment
/* liquid-glass { */
a {
    liquid-glass { // }
        name "}" /* } */
        raw r#"}"}"#
        nested { x 1; }
    }
    /-liquid-glass { x 1; }
    b "liquid-glass {"
}
""")
        self.assertEqual(self.make().returncode, 0)
        self.assertEqual(self.generated().split(),
                         """// liquid-glass { in a comment /* liquid-glass { */
                         a { b "liquid-glass {" }""".split())

    def test_fallback_refuses_overlapping_or_foreign_destination(self):
        foreign = self.tmp / "documents"
        foreign.mkdir()
        (foreign / "keep.txt").write_text("keep")
        before = self.snapshot(self.tmp)
        for dst in (self.src, self.src / "out", self.tmp, foreign):
            with self.subTest(dst=dst):
                self.assertEqual(self.make(self.src, dst).returncode, 1)
                self.assertEqual(self.snapshot(self.tmp), before)


if __name__ == "__main__":
    unittest.main()
