import json, pathlib, re, subprocess, sys, tempfile, unittest, zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
HEX = re.compile(r"^#[0-9a-f]{6}([0-9a-f]{2})?$", re.I)


class Editors(unittest.TestCase):
    def test_themes_hold_only_valid_colours(self):
        with tempfile.TemporaryDirectory() as folder:
            subprocess.run([sys.executable, ROOT / "editors/make-themes.py", folder], check=True)
            with zipfile.ZipFile(folder + "/apple.vsix") as z:
                for name in ("dark", "light"):
                    for key, value in json.loads(z.read(f"extension/{name}.json"))["colors"].items():
                        self.assertRegex(value, HEX, key)
            for theme in json.loads(pathlib.Path(folder, "zed-apple.json").read_text())["themes"]:
                for key, value in theme["style"].items():
                    if isinstance(value, str) and key != "background.appearance":
                        self.assertRegex(value, HEX, key)

    def test_every_dock_tile_has_its_picture(self):
        for name in re.findall(r'icon: "(\w+)", (?:match|panel)', (ROOT / "shell/Apps.qml").read_text()):
            self.assertTrue((ROOT / f"shell/icons/dock/{name}.png").exists(), name)


if __name__ == "__main__":
    unittest.main()
