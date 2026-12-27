#!/usr/bin/env python3
"""Rebuild compact Noto Sans CJK SC web font covering 100% of glyphs used in the project."""

import glob
import os
import sys
from fontTools.ttLib import TTCollection
from fontTools.subset import Subsetter, Options

TTC_CANDIDATES = [
    "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc",
    "/usr/share/fonts/noto-cjk/NotoSansCJK-Regular.ttc",
]

EXTRA_SYMBOLS = (
    "—–…·•★☆✓◆◇●○▲▼◀▶←↑→↓↔《》【】「」『』（）？！：；，。、％＋－×÷±≈≤≥∞"
)

SCAN_PATTERNS = [
    "scripts/**/*.gd",
    "scenes/**/*.tscn",
    "data/**/*.tres",
    "project.godot",
]


def collect_required_codepoints(root_dir: str) -> set[int]:
    chars = set(chr(cp) for cp in range(0x20, 0x7F))
    chars.update(EXTRA_SYMBOLS)
    for pattern in SCAN_PATTERNS:
        full_pat = os.path.join(root_dir, pattern)
        for path in glob.glob(full_pat, recursive=True):
            with open(path, "r", encoding="utf-8", errors="ignore") as f:
                chars.update(f.read())
    return {ord(c) for c in chars if ord(c) >= 0x20}


def main() -> int:
    root_dir = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
    ttc_path = next((p for p in TTC_CANDIDATES if os.path.exists(p)), None)
    if not ttc_path:
        print("ERROR: NotoSansCJK-Regular.ttc not found on system.", file=sys.stderr)
        return 1

    ttc = TTCollection(ttc_path)
    sc_idx = next(
        (i for i, f in enumerate(ttc.fonts) if "SC" in (f["name"].getDebugName(1) or "")),
        None,
    )
    if sc_idx is None:
        print("ERROR: Noto Sans CJK SC face not found in TTC.", file=sys.stderr)
        return 1

    unicodes = sorted(collect_required_codepoints(root_dir))
    font = ttc.fonts[sc_idx]
    options = Options()
    options.layout_features = ["*"]
    options.glyph_names = False
    subsetter = Subsetter(options=options)
    subsetter.populate(unicodes=unicodes)
    subsetter.subset(font)

    out_path = os.path.join(root_dir, "assets", "fonts", "spellbreaker_ui.otf")
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    font.save(out_path)
    size_kb = os.path.getsize(out_path) / 1024.0
    print(f"[OK] Rebuilt {out_path}: {len(unicodes)} codepoints ({size_kb:.1f} KB)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
