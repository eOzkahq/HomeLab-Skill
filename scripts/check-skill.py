"""Check the metadata and relative Markdown links used by SKILL.md."""

import re
import sys
from pathlib import Path
from urllib.parse import unquote, urlsplit


def check_skill(path):
    lines = path.read_text(encoding="utf-8").splitlines()
    if not lines or lines[0] != "---" or "---" not in lines[1:]:
        return ["expected opening and closing frontmatter delimiters"]

    end = lines.index("---", 1)
    metadata = "\n".join(lines[1:end])
    errors = []
    if not re.search(r"^name:[ \t]*[a-z0-9]+(?:-[a-z0-9]+)*[ \t]*$", metadata, re.M):
        errors.append("expected a lowercase, hyphen-separated frontmatter name")
    description = re.search(
        r"^description:[ \t]*(\S[^\n]*)(?:\n((?:[ \t]+[^\n]*\n?)*))?",
        metadata,
        re.M,
    )
    if description is None or (
        description[1].strip() in {">", ">-", ">+", "|", "|-", "|+"}
        and not (description[2] or "").strip()
    ):
        errors.append("expected a nonempty frontmatter description")

    for line_number, line in enumerate(lines[end + 1 :], end + 2):
        for target in re.findall(r"\]\(([^\s()]+)\)", line):
            url = urlsplit(target)
            if url.scheme or url.netloc or not url.path or url.path.startswith("/"):
                continue
            if not (path.parent / unquote(url.path)).exists():
                errors.append(f"line {line_number}: missing relative link target {target}")
    return errors


if __name__ == "__main__":
    skill = Path(sys.argv[1])
    failures = check_skill(skill)
    if failures:
        for failure in failures:
            print(f"{skill}: {failure}", file=sys.stderr)
        sys.exit(1)
    print(f"{skill}: frontmatter and relative links look good")
