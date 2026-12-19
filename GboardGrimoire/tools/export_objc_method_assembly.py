#!/usr/bin/env python3
"""Export selected Objective-C IMP ranges from Gboard ARM64 disassembly.

This does not decompile machine code into original .m/.mm. It produces labeled
ARM64 assembly sections using IMP addresses recovered from runtime metadata.
"""
from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path
from typing import Iterable

CLASS_NAME = re.compile(r"^\s+name 0x[0-9a-fA-F]+\s+(\S+)\s*$", re.M)
METHOD = re.compile(
    r"^\s+name 0x[0-9a-fA-F]+\s+(.+?)\s*\n"
    r"\s+types 0x[0-9a-fA-F]+\s+(.+?)\s*\n"
    r"\s+imp 0x([0-9a-fA-F]+)",
    re.M,
)
INSTRUCTION = re.compile(r"^([0-9a-fA-F]{8,16}):\s+(.*)$")


def class_method_records(metadata: str, class_name: str) -> list[tuple[str, str, int]]:
    marker = re.compile(
        rf"^\s+name 0x[0-9a-fA-F]+\s+{re.escape(class_name)}\s*$", re.M
    )
    match = marker.search(metadata)
    if not match:
        raise ValueError(f"class not found in metadata: {class_name}")

    tail = metadata[match.end():]
    end = re.search(r"^\s*Meta Class\s*$", tail, re.M)
    if end:
        tail = tail[:end.start()]

    records: list[tuple[str, str, int]] = []
    for method in METHOD.finditer(tail):
        selector, encoding, address = method.groups()
        imp = int(address, 16)
        if imp:
            records.append((selector.strip(), encoding.strip(), imp))

    # Runtime metadata can list duplicate selectors through categories.
    unique: dict[tuple[str, int], tuple[str, str, int]] = {}
    for record in records:
        unique[(record[0], record[2])] = record
    return sorted(unique.values(), key=lambda item: item[2])


def disassembly_instructions(disassembly: str) -> list[tuple[int, str]]:
    parsed: list[tuple[int, str]] = []
    for line in disassembly.splitlines():
        match = INSTRUCTION.match(line)
        if match:
            parsed.append((int(match.group(1), 16), match.group(2)))
    return parsed


def render_class(
    class_name: str,
    records: list[tuple[str, str, int]],
    instructions: list[tuple[int, str]],
    max_span: int,
) -> str:
    output = [
        f"; Objective-C class: {class_name}",
        "; ARM64 assembly extracted from the supplied Gboard extension binary.",
        "; IMP names and encodings come from Objective-C runtime metadata.",
        "; This is machine-code disassembly, not recovered original source.",
        "",
    ]
    starts = [record[2] for record in records]
    for index, (selector, encoding, start) in enumerate(records):
        next_start = starts[index + 1] if index + 1 < len(starts) else start + max_span
        end = min(next_start, start + max_span)
        output.extend(
            [
                f"; ---- -[{class_name} {selector}] ----",
                f"; IMP 0x{start:x}; type encoding: {encoding}",
                f"; range end (exclusive): 0x{end:x}",
            ]
        )
        found = False
        for address, instruction in instructions:
            if start <= address < end:
                output.append(f"{address:016x}: {instruction}")
                found = True
        if not found:
            output.append("; No matching decoded instructions in the supplied disassembly.")
        output.append("")
    return "\n".join(output)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--metadata", required=True, type=Path)
    parser.add_argument("--disassembly", required=True, type=Path)
    parser.add_argument("--binary", type=Path, help="Original Gboard.appex/Gboard binary")
    parser.add_argument("--class", dest="classes", action="append", required=True)
    parser.add_argument("--output-dir", required=True, type=Path)
    parser.add_argument("--max-span", type=lambda value: int(value, 0), default=0x4000)
    args = parser.parse_args()

    metadata = args.metadata.read_text(errors="replace")
    disassembly = args.disassembly.read_text(errors="replace")
    instructions = disassembly_instructions(disassembly)
    if not instructions:
        parser.error("no ARM64 instructions were parsed from --disassembly")

    args.output_dir.mkdir(parents=True, exist_ok=True)
    for class_name in args.classes:
        records = class_method_records(metadata, class_name)
        destination = args.output_dir / f"{class_name}.arm64.s"
        destination.write_text(render_class(class_name, records, instructions, args.max_span))
        print(f"{class_name}: {len(records)} IMPs -> {destination}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
