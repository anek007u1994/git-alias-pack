"""Validation tests for the alias catalog and the shell helpers."""

from __future__ import annotations

import re
import subprocess
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
NAME = re.compile(r"^[a-z][a-z0-9-]{1,15}$")


def read_catalog():
    entries = []
    current = None
    for line in (ROOT / "aliases.yml").read_text(encoding="utf-8").splitlines():
        stripped = line.strip()
        if stripped.startswith("- name:"):
            current = {"name": stripped.split(":", 1)[1].strip(), "command": ""}
            entries.append(current)
        elif stripped.startswith("command:") and current is not None:
            current["command"] = stripped.split(":", 1)[1].strip()
    return entries


class CatalogTest(unittest.TestCase):
    def setUp(self):
        self.entries = read_catalog()

    def test_catalog_is_populated(self):
        self.assertGreaterEqual(len(self.entries), 8)

    def test_names_are_unique(self):
        names = [entry["name"] for entry in self.entries]
        self.assertEqual(len(names), len(set(names)))

    def test_names_are_well_formed(self):
        for entry in self.entries:
            self.assertRegex(entry["name"], NAME)

    def test_commands_are_present(self):
        for entry in self.entries:
            self.assertTrue(entry["command"], entry["name"])


class EntryPointTest(unittest.TestCase):
    def test_gitconfig_includes_catalog(self):
        text = (ROOT / ".gitconfig").read_text(encoding="utf-8")
        self.assertIn("[include]", text)
        self.assertIn("aliases.gitconfig", text)

    def test_readme_opens_with_a_title(self):
        text = (ROOT / "README.md").read_text(encoding="utf-8")
        self.assertTrue(text.startswith("# "))

    def test_shell_scripts_parse(self):
        for script in sorted((ROOT / "bin").glob("*.sh")):
            result = subprocess.run(
                ["bash", "-n", str(script)],
                capture_output=True,
                text=True,
                check=False,
            )
            self.assertEqual(result.returncode, 0, result.stderr)


if __name__ == "__main__":
    unittest.main()
