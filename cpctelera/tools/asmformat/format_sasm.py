#!/usr/bin/env python3

import argparse
import re
from pathlib import Path


INSTRUCTION_START_COLUMN = 5
OPERAND_START_COLUMN = 13
COMMENT_START_COLUMN = 49

INSTRUCTION_RE = re.compile(
    r"^\s*([A-Za-z][A-Za-z0-9]*)(?:\s+(.*?))?\s*$"
)


def format_instruction(code: str) -> str:
    match = INSTRUCTION_RE.match(code.strip())
    if not match:
        return code

    mnemonic = match.group(1)
    operand = (match.group(2) or "").strip()
    operand_field = f"{' ' * (INSTRUCTION_START_COLUMN - 1)}"
    operand_field += f"{mnemonic:<7} "
    if operand:
        operand_field += operand
    return operand_field.rstrip()


def format_file(path: Path) -> int:
    changes = 0
    output = []

    for line in path.read_text(encoding="utf-8").splitlines():
        code, separator, comment = line.partition(";;")
        stripped = code.strip()

        if separator and stripped:
            match = INSTRUCTION_RE.match(stripped)
            if match:
                formatted = format_instruction(stripped)
                comment_text = ";;" + comment
                formatted = formatted.ljust(COMMENT_START_COLUMN - 1)
                line = formatted + comment_text
                changes += 1
        elif stripped:
            match = INSTRUCTION_RE.match(stripped)
            if match and code.startswith((" ", "\t")):
                line = format_instruction(stripped)
                changes += 1

        output.append(line)

    path.write_text("\n".join(output) + "\n", encoding="utf-8")
    return changes


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Align assembly mnemonics, operands, and inline comments."
    )
    parser.add_argument(
        "files",
        nargs="*",
        type=Path,
        help="Assembly files to format.",
    )
    args = parser.parse_args()

    if not args.files:
        args.files = [
            Path(__file__).resolve().parent
            / "cpctelera"
            / "src"
            / "geometry"
            / "cpct_clipTriangle.s"
        ]

    for path in args.files:
        if not path.exists():
            parser.error(f"File not found: {path}")
        formatted = format_file(path)
        print(f"Formatted {formatted} lines in {path}")


if __name__ == "__main__":
    main()
