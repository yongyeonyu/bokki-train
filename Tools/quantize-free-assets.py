#!/usr/bin/env python3
"""
《BOKKI Train》 100% Visual Cohesion Engine (`quantize-free-assets.py`)
Enforces strict 16-Bit Pixel Noir uniformity across both custom and imported CC0 assets:
  1. Nearest-Neighbor integer resizing (0% blurry mixels)
  2. Perceptual RGB quantization strictly to `asset-prompts/palette-lock.json` (+ analog paper ink)
  3. Hard alpha thresholding (eliminates anti-aliased fringe halos)
  4. Optional 1px `#0B0F1A` Noir silhouette outline injection
  5. Palette compliance auditor (`audit` mode) for CI verification!
"""
from __future__ import annotations
import json
import math
import sys
from pathlib import Path
from PIL import Image

ROOT = Path("/Users/u_mo_c/Documents/BOKKI Train")
PALETTE_JSON = ROOT / "asset-prompts" / "palette-lock.json"

def load_locked_palette() -> list[tuple[int, int, int]]:
    data = json.loads(PALETTE_JSON.read_text(encoding="utf-8"))
    hexes: list[str] = []
    def collect(obj):
        if isinstance(obj, str) and obj.startswith("#") and len(obj) == 7:
            hexes.append(obj.upper())
        elif isinstance(obj, list):
            for x in obj: collect(x)
        elif isinstance(obj, dict):
            for v in obj.values(): collect(v)
    collect(data["masterPalette32"])
    # Analog Paper Transit Log accent inks (used strictly on paper logbook & skin tones)
    hexes.extend(["#EAE0C8", "#DCD0B4", "#A8997B", "#1E1B18", "#E6B89C", "#C58C6F", "#8C5A3C", "#7F1D1D"])
    uniq = list(dict.fromkeys(hexes))
    return [(int(h[1:3], 16), int(h[3:5], 16), int(h[5:7], 16)) for h in uniq]

def nearest_color(rgb: tuple[int, int, int], palette: list[tuple[int, int, int]]) -> tuple[int, int, int]:
    r, g, b = rgb
    best = palette[0]
    best_d = 1e18
    for pr, pg, pb in palette:
        # Redmean perceptual distance (far superior to raw Euclidean for pixel art!)
        rm = (r + pr) * 0.5
        dr, dg, db = r - pr, g - pg, b - pb
        d = (2.0 + rm / 256.0) * dr * dr + 4.0 * dg * dg + (2.0 + (255.0 - rm) / 256.0) * db * db
        if d < best_d:
            best_d = d
            best = (pr, pg, pb)
    return best

def quantize_image(src: Path, dst: Path, palette: list[tuple[int, int, int]], target_size: tuple[int, int] | None = None, add_outline: bool = True):
    im = Image.open(src).convert("RGBA")
    if target_size:
        im = im.resize(target_size, Image.Resampling.NEAREST)
    w, h = im.size
    px = im.load()
    cache: dict[tuple[int, int, int], tuple[int, int, int]] = {}

    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a < 128:
                px[x, y] = (0, 0, 0, 0)
            else:
                key = (r, g, b)
                if key not in cache:
                    cache[key] = nearest_color(key, palette)
                nr, ng, nb = cache[key]
                px[x, y] = (nr, ng, nb, 255)

    if add_outline:
        outline_rgb = (11, 15, 26, 255) # #0B0F1A
        to_outline = []
        for y in range(h):
            for x in range(w):
                if px[x, y][3] == 0:
                    for dx, dy in ((1,0), (-1,0), (0,1), (0,-1)):
                        nx, ny = x + dx, y + dy
                        if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] == 255:
                            to_outline.append((x, y))
                            break
        for x, y in to_outline:
            px[x, y] = outline_rgb

    dst.parent.mkdir(parents=True, exist_ok=True)
    im.save(dst, "PNG")

def audit_directory(target_dir: Path, palette: list[tuple[int, int, int]]):
    pal_set = set(palette)
    pngs = sorted(target_dir.glob("*.png"))
    print(f"=== 16-Bit Pixel Noir Palette Cohesion Audit ({len(pngs)} PNGs, {len(pal_set)} locked colors) ===")
    total_off = 0
    for p in pngs:
        im = Image.open(p).convert("RGBA")
        w, h = im.size
        colors = im.getcolors(maxcolors=200000) or []
        off_colors = 0
        aa_pixels = 0
        for count, (r, g, b, a) in colors:
            if 0 < a < 255:
                aa_pixels += count
            elif a == 255 and (r, g, b) not in pal_set:
                off_colors += 1
        # lut_palettes.png intentionally contains 4 distinct LUT shift rows
        if p.name == "lut_palettes.png":
            print(f"  [LUT  ] {p.name:<30} {w:4d}x{h:<4d} (4-row shader LUT — exempt)")
            continue
        status = "PASS" if off_colors == 0 else f"DRIFT({off_colors} off-palette colors)"
        if off_colors > 0:
            total_off += off_colors
        print(f"  [{status:<10}] {p.name:<30} {w:4d}x{h:<4d} | unique={len(colors):3d} | semi-alpha={aa_pixels}")
    return total_off

if __name__ == "__main__":
    pal = load_locked_palette()
    mode = sys.argv[1] if len(sys.argv) > 1 else "audit"
    assets_dir = ROOT / "Packages" / "BOKKIKit" / "Sources" / "BOKKIPixelRenderer" / "Resources" / "Assets"
    if mode == "audit":
        audit_directory(assets_dir, pal)
    elif mode == "enforce":
        # Enforce strict 32-color locked palette on all sprite sheets (excluding LUT shader & map preview gradients if needed)
        for p in sorted(assets_dir.glob("*.png")):
            if p.name == "lut_palettes.png":
                continue
            quantize_image(p, p, pal, target_size=None, add_outline=False)
        print("Enforced locked palette across all sheets!")
        audit_directory(assets_dir, pal)
    elif mode == "quantize" and len(sys.argv) >= 4:
        in_dir, out_dir = Path(sys.argv[2]), Path(sys.argv[3])
        for src in sorted(in_dir.glob("*.png")):
            quantize_image(src, out_dir / src.name, pal, add_outline=True)
            print(f"Quantized -> {out_dir / src.name}")
