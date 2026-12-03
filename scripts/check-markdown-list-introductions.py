#!/usr/bin/env python3
import json
import subprocess
import sys
from pathlib import Path


def check_wrapper(content: list, previous: str | None) -> list[int]:
    children = content[1]
    findings = check_blocks(children)
    starts_with_list = bool(children) and children[0]["t"] == "BulletList"
    if previous == "Header" and starts_with_list:
        position = dict(content[0][2])["data-pos"]
        findings.insert(0, int(position.split(":", 1)[0].rsplit("@", 1)[-1]))
    return findings


def check_nested(kind: str, content: list) -> list[int]:
    if kind == "BlockQuote":
        return check_blocks(content)
    if kind in ("BulletList", "OrderedList"):
        items = content if kind == "BulletList" else content[1]
        return [line for item in items for line in check_blocks(item)]
    if kind == "Div":
        return check_blocks(content[1])
    return []


def check_blocks(blocks: list[dict]) -> list[int]:
    findings = []
    previous = None
    for block in blocks:
        kind = block["t"]
        content = block.get("c")
        if kind == "Div" and ["wrapper", "1"] in content[0][2]:
            children = content[1]
            findings.extend(check_wrapper(content, previous))
            previous = children[-1]["t"] if children else None
        else:
            findings.extend(check_nested(kind, content))
            previous = kind
    return findings


def check_file(path: Path) -> list[int]:
    result = subprocess.run(
        ["pandoc", "--from=gfm+sourcepos", "--to=json", str(path)],
        capture_output=True,
        text=True,
        check=True,
    )
    return check_blocks(json.loads(result.stdout)["blocks"])


def main() -> int:
    if len(sys.argv) < 2:
        print("Usage: check-markdown-list-introductions.py FILE...", file=sys.stderr)
        return 2
    findings = 0
    for name in sys.argv[1:]:
        try:
            lines = check_file(Path(name))
        except (OSError, subprocess.CalledProcessError) as error:
            print(f"{name}: could not parse Markdown: {error}", file=sys.stderr)
            return 2
        for line in lines:
            print(f"{name}:{line}: introduce the list with text after the heading")
            findings += 1
    return int(findings > 0)


if __name__ == "__main__":
    sys.exit(main())
