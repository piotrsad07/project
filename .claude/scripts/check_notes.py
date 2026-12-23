"""Lists things the vault notes mention that no longer exist. Exit code 1 if any.
Usage (from the project folder): python .claude/scripts/check_notes.py [vault]"""
import os
import re
import sys
from pathlib import Path

VAULT = r"C:\Users\48667\Desktop\projekt\settlement-game\Banners over Thornvale\Settlement Game"
SKIP = {".git", ".godot", "worktrees"}
TEXT = (".gd", ".tres", ".tscn", ".godot", ".sh", ".py", ".cfg")
SELF = os.path.basename(__file__)
# Notes may name removed things when they say so on the same line.
GONE = re.compile(r"removed|\bwas\b|\bgone\b|replaced|renamed|old ", re.I)


def read_project(root):
    paths, words = set(), set()
    for folder, dirs, files in os.walk(root):
        dirs[:] = [d for d in dirs if d not in SKIP]
        for name in files:
            path = Path(folder, name)
            paths.add(path.relative_to(root).as_posix())
            words.add(path.stem)
            if name.endswith(TEXT) and name != SELF:
                words.update(re.findall(r"\w+", path.read_text("utf-8", "ignore")))
    return paths, words


def missing_in(line, paths, words):
    """Names in `backticks` on one line that the project does not have."""
    names = {p.rsplit("/", 1)[-1] for p in paths}
    found = []
    for code in re.findall(r"`([^`]+)`", line):
        if "://" in code or "<" in code:
            continue
        for file in re.findall(r"[\w./*-]+\.(?:gd|tscn|tres|svg|png|md|sh|py)\b", code):
            if "*" not in file and file not in paths and file.rsplit("/", 1)[-1] not in names:
                if not file.startswith(("_", ".")):
                    found.append(file)
        # snake_case and CamelCase words: tests, functions, classes, fields.
        for word in re.findall(r"(?<![\w.*/-])(?:[a-z]+(?:_[a-z0-9]+)+|(?:[A-Z][a-z0-9]+){2,})(?![\w*.])", code):
            if word not in words:
                found.append(word)
    return found


def main():
    vault = Path(sys.argv[1] if len(sys.argv) > 1 else VAULT)
    paths, words = read_project(Path.cwd())
    notes = {p.stem: p for p in vault.rglob("*.md")}
    code_map = notes["Code map"].read_text("utf-8")
    problems = []
    for title, note in sorted(notes.items()):
        if note.parent.name == "Ideas":
            continue
        for number, line in enumerate(note.read_text("utf-8").splitlines(), 1):
            for link in re.findall(r"\[\[([^\]|#]+)", line):
                if link not in notes and not link.endswith((".canvas", ".base")):
                    problems.append(f"{title}:{number} broken link [[{link}]]")
            if not GONE.search(line):
                problems += [f"{title}:{number} {name}" for name in missing_in(line, paths, words)]
        if "Features" in note.parts and f"[[{title}]]" not in code_map:
            problems.append(f"Code map does not list [[{title}]]")
    print("\n".join(problems) or "Notes match the project.")
    sys.exit(1 if problems else 0)


if __name__ == "__main__":
    have = {"logic/a.gd"}, {"a", "real_name"}
    assert missing_in("`logic/a.gd` `real_name` `test_hud_*`", *have) == []
    assert missing_in("`b.gd` `gone_name`", *have) == ["b.gd", "gone_name"]
    main()
