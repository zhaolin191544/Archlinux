import pathlib, re, unittest

SHELL = pathlib.Path(__file__).resolve().parent.parent / "shell"


class Shell(unittest.TestCase):
    def test_no_typed_list_parameters(self):
        """A plain array passed to a list<...> parameter in another file arrives
        empty, without an error: nothing in the Dock could be started."""
        for path in SHELL.glob("*.qml"):
            for line in path.read_text().splitlines():
                self.assertIsNone(re.search(r"function \w+\([^)]*list<", line), f"{path.name}: {line.strip()}")


if __name__ == "__main__":
    unittest.main()
