"""Unit tests for scripts/check-skill.py."""

import importlib.util
import tempfile
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
CHECK_SKILL_PATH = REPO_ROOT / "scripts" / "check-skill.py"


def load_check_skill():
    spec = importlib.util.spec_from_file_location("check_skill", CHECK_SKILL_PATH)
    module = importlib.util.module_from_spec(spec)
    assert spec.loader is not None
    spec.loader.exec_module(module)
    return module.check_skill


check_skill = load_check_skill()


class TestCheckSkill(unittest.TestCase):
    def test_valid_frontmatter_and_relative_links_pass(self):
        with tempfile.TemporaryDirectory() as tmpdir:
            root = Path(tmpdir)
            ref = root / "references" / "guide.md"
            ref.parent.mkdir(parents=True)
            ref.write_text("# Guide\n", encoding="utf-8")

            skill = root / "SKILL.md"
            skill.write_text(
                "---\n"
                "name: homelab-skill\n"
                "description: >\n"
                "  A valid homelab skill description.\n"
                "---\n\n"
                "See [the guide](references/guide.md) and [external](https://example.com).\n",
                encoding="utf-8",
            )

            self.assertEqual(check_skill(skill), [])

    def test_missing_frontmatter_delimiters_fail(self):
        with tempfile.TemporaryDirectory() as tmpdir:
            skill = Path(tmpdir) / "SKILL.md"
            skill.write_text(
                "name: homelab-skill\n"
                "description: Missing delimiters\n",
                encoding="utf-8",
            )

            errors = check_skill(skill)
            self.assertTrue(
                any("frontmatter delimiters" in err for err in errors),
                f"Expected frontmatter delimiter error, got: {errors}",
            )

    def test_uppercase_name_fails(self):
        with tempfile.TemporaryDirectory() as tmpdir:
            skill = Path(tmpdir) / "SKILL.md"
            skill.write_text(
                "---\n"
                "name: HomeLab-Skill\n"
                "description: Valid description\n"
                "---\n",
                encoding="utf-8",
            )

            errors = check_skill(skill)
            self.assertTrue(
                any("frontmatter name" in err for err in errors),
                f"Expected frontmatter name error, got: {errors}",
            )

    def test_space_containing_name_fails(self):
        with tempfile.TemporaryDirectory() as tmpdir:
            skill = Path(tmpdir) / "SKILL.md"
            skill.write_text(
                "---\n"
                "name: homelab skill\n"
                "description: Valid description\n"
                "---\n",
                encoding="utf-8",
            )

            errors = check_skill(skill)
            self.assertTrue(
                any("frontmatter name" in err for err in errors),
                f"Expected frontmatter name error, got: {errors}",
            )

    def test_empty_description_block_scalar_fails(self):
        with tempfile.TemporaryDirectory() as tmpdir:
            skill = Path(tmpdir) / "SKILL.md"
            skill.write_text(
                "---\n"
                "name: homelab-skill\n"
                "description: |\n"
                "  \n"
                "---\n",
                encoding="utf-8",
            )

            errors = check_skill(skill)
            self.assertTrue(
                any("frontmatter description" in err for err in errors),
                f"Expected frontmatter description error, got: {errors}",
            )

    def test_broken_relative_link_fails_and_https_ignored(self):
        with tempfile.TemporaryDirectory() as tmpdir:
            skill = Path(tmpdir) / "SKILL.md"
            skill.write_text(
                "---\n"
                "name: homelab-skill\n"
                "description: Valid description\n"
                "---\n\n"
                "External link: [Docs](https://example.com/docs)\n"
                "Broken link: [Missing](references/does-not-exist.md)\n",
                encoding="utf-8",
            )

            errors = check_skill(skill)
            self.assertEqual(len(errors), 1)
            self.assertIn("references/does-not-exist.md", errors[0])
            self.assertNotIn("https://example.com/docs", errors[0])


if __name__ == "__main__":
    unittest.main()
