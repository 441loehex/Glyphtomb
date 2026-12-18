#!/usr/bin/env python3
"""Audit the bundled monospace font's candidate Unicode glyph masks."""
from __future__ import annotations

import collections
import hashlib
import json
import math
import unicodedata
from pathlib import Path

from fontTools.ttLib import TTFont
import PIL
import fontTools
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1]
FONT_PATH = ROOT / "content/fonts/DejaVuSansMono.ttf"
OUT = ROOT / "docs/evidence"
SIZE = 16
BASELINE = 18
CELL_H = 21
RANGES = [
    (0x20, 0x7E), (0xA0, 0x24F), (0x370, 0x3FF),
    (0x2000, 0x206F), (0x2190, 0x21FF), (0x2200, 0x22FF),
    (0x2300, 0x23FF), (0x2500, 0x257F), (0x2580, 0x259F),
    (0x25A0, 0x25FF), (0x2600, 0x26FF), (0x2700, 0x27BF),
    (0x2800, 0x28FF), (0x1FB00, 0x1FBFF),
]
CONTROL_BIDI = {"LRE", "RLE", "LRO", "RLO", "PDF", "LRI", "RLI", "FSI", "PDI"}


def components(mask: Image.Image) -> int:
    pixels = mask.load()
    seen: set[tuple[int, int]] = set()
    count = 0
    for y in range(mask.height):
        for x in range(mask.width):
            if pixels[x, y] == 0 or (x, y) in seen:
                continue
            count += 1
            stack = [(x, y)]
            seen.add((x, y))
            while stack:
                px, py = stack.pop()
                for nx, ny in ((px + 1, py), (px - 1, py), (px, py + 1), (px, py - 1)):
                    if 0 <= nx < mask.width and 0 <= ny < mask.height and (nx, ny) not in seen and pixels[nx, ny] > 0:
                        seen.add((nx, ny))
                        stack.append((nx, ny))
    return count


def port_map(mask: Image.Image) -> dict[str, bool]:
    box = mask.getbbox()
    if not box:
        return {key: False for key in ("N", "E", "S", "W", "NE", "SE", "SW", "NW")}
    x0, y0, x1, y1 = box
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
    width, height = max(1, x1 - x0), max(1, y1 - y0)
    bands = {
        "N": (max(x0, cx - 1), y0, min(x1, cx + 2), min(y1, y0 + max(1, height // 4))),
        "S": (max(x0, cx - 1), max(y0, y1 - max(1, height // 4)), min(x1, cx + 2), y1),
        "W": (x0, max(y0, cy - 1), min(x1, x0 + max(1, width // 4)), min(y1, cy + 2)),
        "E": (max(x0, x1 - max(1, width // 4)), max(y0, cy - 1), x1, min(y1, cy + 2)),
        "NW": (x0, y0, min(x1, x0 + max(1, width // 3)), min(y1, y0 + max(1, height // 3))),
        "NE": (max(x0, x1 - max(1, width // 3)), y0, x1, min(y1, y0 + max(1, height // 3))),
        "SW": (x0, max(y0, y1 - max(1, height // 3)), min(x1, x0 + max(1, width // 3)), y1),
        "SE": (max(x0, x1 - max(1, width // 3)), max(y0, y1 - max(1, height // 3)), x1, y1),
    }
    return {direction: any(mask.getpixel((x, y)) >= 128 for y in range(y0b, y1b) for x in range(x0b, x1b))
            for direction, (x0b, y0b, x1b, y1b) in bands.items()}


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    source_hash = hashlib.sha256(FONT_PATH.read_bytes()).hexdigest()
    tt = TTFont(FONT_PATH)
    cmap: dict[int, str] = {}
    for table in tt["cmap"].tables:
        if table.isUnicode():
            cmap.update(table.cmap)
    font = ImageFont.truetype(str(FONT_PATH), SIZE)
    advance_ref = round(font.getlength("M"))
    cell_w = max(advance_ref, 1)
    unique: dict[str, dict] = {}
    unique_indices: dict[str, int] = {}
    records: list[dict] = []
    rejected: collections.Counter[str] = collections.Counter()
    candidates = sorted({cp for start, end in RANGES for cp in range(start, end + 1)})

    for cp in candidates:
        char = chr(cp)
        category = unicodedata.category(char)
        reason = None
        if cp not in cmap:
            reason = "not_in_cmap"
        elif category.startswith("C"):
            reason = "control_private_or_unassigned"
        elif category.startswith("M"):
            reason = "combining_mark"
        elif unicodedata.bidirectional(char) in CONTROL_BIDI:
            reason = "bidi_control"
        elif unicodedata.east_asian_width(char) in {"W", "F"}:
            reason = "wide_or_fullwidth"
        try:
            advance = round(font.getlength(char))
        except (ValueError, RuntimeError, OSError):
            rejected["unsupported_raster"] += 1
            continue
        if reason is None and advance != advance_ref:
            reason = "non_monospace_advance"
        if reason:
            rejected[reason] += 1
            continue

        image = Image.new("L", (cell_w, CELL_H), 0)
        draw = ImageDraw.Draw(image)
        try:
            draw.text((0, BASELINE), char, font=font, fill=255, anchor="ls", embedded_color=False)
        except (ValueError, OSError):
            rejected["unstable_raster"] += 1
            continue
        box = image.getbbox()
        if not box:
            rejected["empty_mask"] += 1
            continue
        raw = image.tobytes()
        mask_hash = hashlib.sha256(raw).hexdigest()
        if mask_hash not in unique:
            unique[mask_hash] = {"glyph": char, "codepoint": f"U+{cp:04X}", "image": image.copy()}
            unique_indices[mask_hash] = len(unique)
        density = sum(1 for value in raw if value > 0) / len(raw)
        xs, ys = [], []
        for y in range(CELL_H):
            for x in range(cell_w):
                if image.getpixel((x, y)) > 0:
                    xs.append(x)
                    ys.append(y)
        records.append({
            "codepoint": f"U+{cp:04X}", "character": char,
            "name": unicodedata.name(char, "UNKNOWN"), "glyph_id": cmap[cp],
            "advance_units": tt["hmtx"].metrics[cmap[cp]][0], "advance_px": advance,
            "bbox_px": list(box), "baseline_px": BASELINE,
            "mask_sha256": mask_hash, "unique_mask": len(unique),
            "density": round(density, 4), "centroid_px": [round(sum(xs) / len(xs), 2), round(sum(ys) / len(ys), 2)],
            "components_4way": components(image),
            "ports": port_map(image),
            "symmetric_horizontal": image.tobytes() == image.transpose(Image.Transpose.FLIP_LEFT_RIGHT).tobytes(),
            "symmetric_vertical": image.tobytes() == image.transpose(Image.Transpose.FLIP_TOP_BOTTOM).tobytes(),
            "category": category, "east_asian_width": unicodedata.east_asian_width(char),
            "role": None,
        })

    ordered_masks = list(unique.values())
    cols, tile_w, tile_h, per_page = 8, 74, 40, 400
    sheets: list[str] = []
    for page, offset in enumerate(range(0, len(ordered_masks), per_page), 1):
        page_masks = ordered_masks[offset:offset + per_page]
        rows = math.ceil(len(page_masks) / cols)
        sheet = Image.new("RGB", (cols * tile_w, rows * tile_h), "#11171b")
        draw = ImageDraw.Draw(sheet)
        label_font = ImageFont.truetype(str(FONT_PATH), 8)
        sheet_font = ImageFont.truetype(str(FONT_PATH), SIZE)
        for local_index, item in enumerate(page_masks):
            x, y = (local_index % cols) * tile_w, (local_index // cols) * tile_h
            draw.text((x + tile_w // 2, y + 22), item["glyph"], font=sheet_font, fill="#e2d5b3", anchor="ms")
            draw.text((x + 2, y + 37), item["codepoint"], font=label_font, fill="#91a39c", anchor="ls")
        sheet_name = f"glyph-contact-sheet-{page:02d}.png"
        sheet.save(OUT / sheet_name)
        sheets.append(str((OUT / sheet_name).relative_to(ROOT)))

    for record in records:
        record["unique_mask_index"] = unique_indices[record["mask_sha256"]]
    manifest = {
        "font_file": "content/fonts/DejaVuSansMono.ttf", "font_sha256": source_hash,
        "rasterizer": f"Pillow {PIL.__version__} / FreeType",
        "fontTools_version": fontTools.__version__,
        "font_size_px": SIZE, "cell_px": [cell_w, CELL_H], "baseline_px": BASELINE,
        "candidate_codepoints": len(candidates), "accepted_codepoints": len(records),
        "distinct_rendered_masks": len(ordered_masks), "rejected_by_reason": dict(sorted(rejected.items())),
        "roles_assigned": 0, "contact_sheets": sheets,
        "note": "Mask identity is exact in this Pillow render cell; Godot's frame reconstruction and Windows render still require separate validation.",
        "glyphs": records,
    }
    (OUT / "glyph-audit.json").write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    with (OUT / "glyph-audit.tsv").open("w", encoding="utf-8", newline="") as handle:
        handle.write("codepoint\tcharacter\tname\tglyph_id\tadvance_px\tbbox_px\tmask_sha256\tdensity\tcomponents_4way\tports\tsymmetry\trole\n")
        for r in records:
            handle.write("\t".join([r["codepoint"], r["character"], r["name"], r["glyph_id"], str(r["advance_px"]), json.dumps(r["bbox_px"]), r["mask_sha256"], str(r["density"]), str(r["components_4way"]), json.dumps(r["ports"], separators=(",", ":")), ("H" if r["symmetric_horizontal"] else "") + ("V" if r["symmetric_vertical"] else ""), r["role"] or "UNASSIGNED"]) + "\n")
    print(f"Accepted {len(records)} codepoints; {len(ordered_masks)} distinct Pillow masks.")
    print(f"Contact sheets: {len(sheets)} pages")


if __name__ == "__main__":
    main()
