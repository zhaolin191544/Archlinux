import json, os, pathlib, subprocess, tempfile, unittest

TOOL = pathlib.Path(__file__).resolve().parent.parent / "tools/desktop-theme"


class DesktopTheme(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = pathlib.Path(tmp.name)
        (self.home / "bin").mkdir()
        self.log = self.home / "log"
        self.wall = self.home / "公共 图/bg 1.JPG"
        self.wall.parent.mkdir()
        self.wall.touch()
        for name in ("matugen", "gsettings"):
            self.fake(name, f'import json,os,sys\nopen({str(self.log)!r},"a").write(json.dumps(sys.argv)+"\\n")\n'
                            f'sys.exit(int(os.environ.get("FAIL_{name}","0")))')
        self.fake("awww", f'print(": DP-1: 1x1, currently displaying: image: {self.wall}")')

    def fake(self, name, code):
        path = self.home / "bin" / name
        path.write_text("#!/usr/bin/python3\n" + code + "\n")
        path.chmod(0o755)

    def run_tool(self, *args, **env):
        return subprocess.run([TOOL, *args], capture_output=True, text=True,
                              env={"HOME": str(self.home), "PATH": f"{self.home}/bin:/usr/bin", "LANG": "C.UTF-8", **env})

    def calls(self, name):
        lines = self.log.read_text().splitlines() if self.log.exists() else []
        return [c[1:] for c in map(json.loads, lines) if c[0].endswith(name)]

    def state(self):
        return json.loads(self.run_tool("status").stdout)

    def test_default_and_toggle(self):
        self.assertEqual(self.state(), {"mode": "dark", "wallpaper": str(self.wall)})
        for mode in ("light", "dark"):
            self.assertEqual(self.run_tool("toggle").returncode, 0)
            self.assertEqual(self.state()["mode"], mode)

    def test_colours_and_untouched_glass(self):
        self.run_tool("light")
        main, glass = self.calls("matugen")
        self.assertEqual(main[1], str(self.wall))
        self.assertEqual(main[main.index("-m") + 1], "light")
        colours = json.loads(main[main.index("--import-json-string") + 1])["colors"]
        self.assertEqual(colours["surface"], {"default": {"color": "#f5f5f7"}, "dark": {"color": "#1c1c1e"}, "light": {"color": "#f5f5f7"}})
        self.assertEqual(glass[glass.index("-m") + 1], "dark")
        self.assertNotIn("--import-json-string", glass)

    def test_settings_per_mode(self):
        ini = self.home / ".config/gtk-3.0/settings.ini"
        ini.parent.mkdir(parents=True)
        ini.write_text("[Settings]\ngtk-theme-name=x\ngtk-font-name=F 11\ngtk-application-prefer-dark-theme=0\n")
        self.run_tool("dark")
        self.assertEqual([c[2:] for c in self.calls("gsettings")],
                         [["color-scheme", "prefer-dark"], ["gtk-theme", "adw-gtk3-dark"], ["icon-theme", "WhiteSur-dark"]])
        self.assertEqual(ini.read_text(), "[Settings]\ngtk-theme-name=adw-gtk3-dark\ngtk-font-name=F 11\ngtk-application-prefer-dark-theme=1\n")

    def test_missing_wallpaper(self):
        self.run_tool("light")
        self.log.unlink()
        result = self.run_tool("wallpaper", "/nowhere/a b.jpg")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("/nowhere/a b.jpg", result.stderr)
        self.assertEqual(self.state(), {"mode": "light", "wallpaper": str(self.wall)})
        self.assertEqual(self.calls("matugen"), [])

    def test_matugen_failure_keeps_state(self):
        self.assertNotEqual(self.run_tool("light", FAIL_matugen="1").returncode, 0)
        self.assertEqual(self.state()["mode"], "dark")
        self.assertEqual(self.calls("gsettings"), [])


if __name__ == "__main__":
    unittest.main()
