#!/usr/bin/env python3
"""Verify assets/fonts/spellbreaker_ui.otf covers 100% of printable glyphs in project files.
Pure Python OpenType cmap parser (no external dependencies required on CI runners!).
"""

import glob
import os
import struct
import sys

SCAN_PATTERNS = [
    "scripts/**/*.gd",
    "scenes/**/*.tscn",
    "data/**/*.tres",
    "project.godot",
]

EXTRA_SYMBOLS = (
    "—–…·•★☆✓◆◇●○▲▼◀▶←↑→↓↔《》【】「」『』（）？！：；，。、％＋－×÷±≈≤≥∞"
)


def parse_otf_cmap(font_path: str) -> set[int]:
    """Read Unicode codepoints from OpenType/TrueType cmap table (formats 4 & 12)."""
    with open(font_path, "rb") as f:
        data = f.read()

    if len(data) < 12:
        raise ValueError("Font file too small")

    _, num_tables = struct.unpack_from(">IH", data, 0)
    cmap_offset = None
    for i in range(num_tables):
        tag, _, offset, _ = struct.unpack_from(">4sIII", data, 12 + i * 16)
        if tag == b"cmap":
            cmap_offset = offset
            break
    if cmap_offset is None:
        raise ValueError("No cmap table found in font")

    _, num_subtables = struct.unpack_from(">HH", data, cmap_offset)
    codepoints: set[int] = set()

    for i in range(num_subtables):
        platform_id, encoding_id, sub_offset = struct.unpack_from(
            ">HHI", data, cmap_offset + 4 + i * 8
        )
        if platform_id not in (0, 3):
            continue
        pos = cmap_offset + sub_offset
        fmt = struct.unpack_from(">H", data, pos)[0]

        if fmt == 4:
            seg_count_x2 = struct.unpack_from(">H", data, pos + 6)[0]
            seg_count = seg_count_x2 // 2
            end_codes_off = pos + 14
            start_codes_off = end_codes_off + seg_count_x2 + 2
            id_delta_off = start_codes_off + seg_count_x2
            id_range_off = id_delta_off + seg_count_x2
            for s in range(seg_count):
                end_c = struct.unpack_from(">H", data, end_codes_off + s * 2)[0]
                start_c = struct.unpack_from(">H", data, start_codes_off + s * 2)[0]
                id_delta = struct.unpack_from(">h", data, id_delta_off + s * 2)[0]
                range_off = struct.unpack_from(">H", data, id_range_off + s * 2)[0]
                if start_c == 0xFFFF and end_c == 0xFFFF:
                    continue
                for cp in range(start_c, end_c + 1):
                    if range_off == 0:
                        gid = (cp + id_delta) & 0xFFFF
                    else:
                        glyph_addr = (
                            id_range_off + s * 2 + range_off + (cp - start_c) * 2
                        )
                        if glyph_addr + 2 > len(data):
                            gid = 0
                        else:
                            gid = struct.unpack_from(">H", data, glyph_addr)[0]
                            if gid != 0:
                                gid = (gid + id_delta) & 0xFFFF
                    if gid != 0:
                        codepoints.add(cp)
        elif fmt == 12:
            num_groups = struct.unpack_from(">I", data, pos + 12)[0]
            grp_off = pos + 16
            for g in range(num_groups):
                start_c, end_c, start_gid = struct.unpack_from(
                    ">III", data, grp_off + g * 12
                )
                for idx, cp in enumerate(range(start_c, end_c + 1)):
                    if start_gid + idx != 0:
                        codepoints.add(cp)

    return codepoints


def collect_project_codepoints(root_dir: str) -> dict[int, str]:
    required: dict[int, str] = {}
    for cp in range(0x20, 0x7F):
        required[cp] = "<ASCII>"
    for ch in EXTRA_SYMBOLS:
        required[ord(ch)] = "<EXTRA_SYMBOL>"

    for pattern in SCAN_PATTERNS:
        for path in sorted(glob.glob(os.path.join(root_dir, pattern), recursive=True)):
            rel = os.path.relpath(path, root_dir)
            with open(path, "r", encoding="utf-8", errors="ignore") as f:
                for ch in f.read():
                    cp = ord(ch)
                    if cp >= 0x20 and cp not in required:
                        required[cp] = rel
    return required


def main() -> int:
    root_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
    font_path = os.path.join(root_dir, "assets", "fonts", "spellbreaker_ui.otf")
    if not os.path.exists(font_path):
        print(f"[FAIL] Font file missing: {font_path}", file=sys.stderr)
        return 1

    font_cps = parse_otf_cmap(font_path)
    req_cps = collect_project_codepoints(root_dir)

    missing = sorted(cp for cp in req_cps if cp not in font_cps)
    if missing:
        print(
            f"[FAIL] Font {font_path} is missing {len(missing)} glyph(s)!",
            file=sys.stderr,
        )
        for cp in missing[:40]:
            print(f"  - U+{cp:04X} '{chr(cp)}' (first seen in {req_cps[cp]})", file=sys.stderr)
        print("Run: python3 tools/rebuild_font.py", file=sys.stderr)
        return 1

    print(
        f"[PASS] CJK Font Coverage Gate: 100% ({len(req_cps)}/{len(req_cps)} required codepoints present in spellbreaker_ui.otf; font has {len(font_cps)} glyphs)"
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
