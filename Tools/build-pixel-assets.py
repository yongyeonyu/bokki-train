#!/usr/bin/env python3
"""
Deterministic 16-Bit Pixel Noir Asset Pipeline for BOKKI Train.
Generates all 8 bundled PNG sprite sheets & map previews with strict nearest-neighbor
pixel craft, 1px Noir outlines, Bayer 4x4 dithering, and 4 dynamic LUT palettes.
Output: Packages/BOKKIKit/Sources/BOKKIPixelRenderer/Resources/Assets/
"""

import json
import math
from pathlib import Path
from PIL import Image, ImageDraw

OUT_DIR = Path("/Users/u_mo_c/Documents/BOKKI Train/Packages/BOKKIKit/Sources/BOKKIPixelRenderer/Resources/Assets")
OUT_DIR.mkdir(parents=True, exist_ok=True)
DAEGU_JSON = Path("/Users/u_mo_c/Documents/BOKKI Train/Packages/BOKKIKit/Sources/BOKKICityData/Resources/daegu-v2.json")

def hex_rgba(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)

# 32-Color Master Palette (Midnight Rain)
PAL = {
    "bg0": hex_rgba("#0B0F1A"),
    "bg1": hex_rgba("#121826"),
    "bg2": hex_rgba("#1A2234"),
    "bg3": hex_rgba("#232E45"),
    "bg4": hex_rgba("#2F3D59"),
    "bg5": hex_rgba("#3E4F70"),
    "w0":  hex_rgba("#0D1F38"),
    "w1":  hex_rgba("#153257"),
    "w2":  hex_rgba("#1F4A7A"),
    "w3":  hex_rgba("#38BDF8"),
    "taxi":  hex_rgba("#F59E0B"),
    "taxiL": hex_rgba("#FDE68A"),
    "bus":   hex_rgba("#14B8A6"),
    "busL":  hex_rgba("#5EEAD4"),
    "sub":   hex_rgba("#EF4444"),
    "subL":  hex_rgba("#FCA5A5"),
    "L1":    hex_rgba("#D93848"),
    "L2":    hex_rgba("#22C55E"),
    "L3":    hex_rgba("#EAB308"),
    "DK":    hex_rgba("#3B82F6"),
    "d1":    hex_rgba("#F43F5E"),
    "d2":    hex_rgba("#06B6D4"),
    "d3":    hex_rgba("#10B981"),
    "d4":    hex_rgba("#F97316"),
    "d5":    hex_rgba("#A855F7"),
    "bobby": hex_rgba("#64748B"),
    "mrx":   hex_rgba("#C084FC"),
    "white": hex_rgba("#F8FAFC"),
    "cream": hex_rgba("#E2E8F0"),
    "gold":  hex_rgba("#FACC15"),
    "red":   hex_rgba("#DC2626"),
    "blue":  hex_rgba("#2563EB"),
    "skin":  hex_rgba("#E6B89C"),
    "skinD": hex_rgba("#B6856C"),
    "clear": (0, 0, 0, 0),
}

# 3x5 crisp bitmap pixel font for stamps & icons
FONT_3X5 = {
    "A": ["010", "101", "111", "101", "101"],
    "B": ["110", "101", "110", "101", "110"],
    "C": ["011", "100", "100", "100", "011"],
    "D": ["110", "101", "101", "101", "110"],
    "E": ["111", "100", "110", "100", "111"],
    "F": ["111", "100", "110", "100", "100"],
    "G": ["011", "100", "101", "101", "011"],
    "H": ["101", "101", "111", "101", "101"],
    "I": ["111", "010", "010", "010", "111"],
    "K": ["101", "101", "110", "101", "101"],
    "L": ["100", "100", "100", "100", "111"],
    "M": ["101", "111", "111", "101", "101"],
    "N": ["110", "101", "101", "101", "101"],
    "O": ["010", "101", "101", "101", "010"],
    "P": ["110", "101", "110", "100", "100"],
    "R": ["110", "101", "110", "101", "101"],
    "S": ["011", "100", "010", "001", "110"],
    "T": ["111", "010", "010", "010", "010"],
    "U": ["101", "101", "101", "101", "111"],
    "V": ["101", "101", "101", "101", "010"],
    "W": ["101", "101", "111", "111", "101"],
    "X": ["101", "101", "010", "101", "101"],
    "Y": ["101", "101", "010", "010", "010"],
    "2": ["110", "001", "010", "100", "111"],
    "!": ["010", "010", "010", "000", "010"],
    "?": ["110", "001", "010", "000", "010"],
    " ": ["000", "000", "000", "000", "000"],
}

def draw_pixel_text(img, text, x, y, color, scale=1):
    px = img.load()
    cx = x
    for ch in text.upper():
        glyph = FONT_3X5.get(ch, FONT_3X5[" "])
        for gy, row in enumerate(glyph):
            for gx, bit in enumerate(row):
                if bit == "1":
                    for sy in range(scale):
                        for sx in range(scale):
                            tx, ty = cx + gx * scale + sx, y + gy * scale + sy
                            if 0 <= tx < img.width and 0 <= ty < img.height:
                                px[tx, ty] = color
        cx += 4 * scale

def outline_sprite(cell, outline_color=PAL["bg0"]):
    """Adds crisp 1px pixel-art dark outline around opaque pixels."""
    w, h = cell.size
    src = cell.load()
    out = cell.copy()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] == 0:
                for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 0:
                        dst[x, y] = outline_color
                        break
    return out

# -----------------------------------------------------------------------------
# 1. LUT PALETTES (32x4)
# -----------------------------------------------------------------------------
def build_lut_palettes():
    rows = [
        # Row 0: Midnight Rain
        ["#0B0F1A","#121826","#1A2234","#232E45","#2F3D59","#3E4F70",
         "#0D1F38","#153257","#1F4A7A","#38BDF8",
         "#F59E0B","#FDE68A","#14B8A6","#5EEAD4","#EF4444","#FCA5A5",
         "#D93848","#22C55E","#EAB308","#3B82F6",
         "#F43F5E","#06B6D4","#10B981","#F97316","#A855F7","#64748B","#C084FC",
         "#F8FAFC","#E2E8F0","#FACC15","#DC2626","#2563EB"],
        # Row 1: Crimson Reveal (Reveal Turns 3,8,13,18,24)
        ["#14090E","#1E0E16","#2C1420","#3D1B2C","#52243A","#69314C",
         "#1C1329","#2B1E3E","#3E2D59","#F472B6",
         "#FBBF24","#FEF08A","#2DD4BF","#99F6E4","#FF334B","#FF99A6",
         "#FF2A44","#34D399","#FACC15","#60A5FA",
         "#FF4D6D","#22D3EE","#34D399","#FB923C","#C084FC","#94A3B8","#E879F9",
         "#FFFFFF","#F1F5F9","#FDE047","#EF4444","#3B82F6"],
        # Row 2: Final 5 Turns (High Tension Steel)
        ["#07090F","#0E1320","#171F33","#222E4A","#314166","#44598A",
         "#09192E","#102B4D","#1B4375","#7DD3FC",
         "#F59E0B","#FEF3C7","#06B6D4","#A5F3FC","#F43F5E","#FECDD3",
         "#FB7185","#4ADE80","#FDE047","#60A5FA",
         "#FF2E63","#08D9D6","#22C55E","#FF9F1C","#B5179E","#94A3B8","#D946EF",
         "#FFFFFF","#E2E8F0","#FACC15","#FF1E42","#2563EB"],
        # Row 3: Colorblind Safe (Okabe-Ito verified)
        ["#0B0F1A","#121826","#1B2336","#26324C","#334366","#465B88",
         "#0E223D","#183863","#25538F","#56B4E9",
         "#E69F00","#F7D37A","#56B4E9","#B3E0FA","#CC79A7","#F0BDD9",
         "#D55E00","#009E73","#F0E442","#0072B2",
         "#D55E00","#56B4E9","#009E73","#E69F00","#CC79A7","#94A3B8","#F0E442",
         "#FFFFFF","#E2E8F0","#F0E442","#D55E00","#0072B2"],
    ]
    img = Image.new("RGBA", (32, 4))
    px = img.load()
    for y, row in enumerate(rows):
        for x, hx in enumerate(row):
            px[x, y] = hex_rgba(hx)
    img.save(OUT_DIR / "lut_palettes.png")

# -----------------------------------------------------------------------------
# 2. STATION BADGES SHEET (7 variants x 5 states, 24x24 cells -> 168x120)
# -----------------------------------------------------------------------------
def build_station_badges():
    sheet = Image.new("RGBA", (24 * 7, 24 * 5), PAL["clear"])
    state_ring = [None, PAL["white"], PAL["w3"], PAL["gold"], PAL["d3"]]
    for row in range(5):
        for col in range(7):
            cell = Image.new("RGBA", (24, 24), PAL["clear"])
            d = ImageDraw.Draw(cell)
            # Outer state glow ring
            ring = state_ring[row]
            if ring:
                if row == 2:  # Dashed belief candidate ring
                    for a in range(0, 360, 30):
                        rx = int(round(11.5 + 10.2 * math.cos(math.radians(a))))
                        ry = int(round(11.5 + 10.2 * math.sin(math.radians(a))))
                        d.rectangle([rx, ry, rx + 1, ry + 1], fill=ring)
                else:
                    d.ellipse([1, 1, 22, 22], outline=ring)
                    if row == 3:
                        d.ellipse([2, 2, 21, 21], outline=PAL["red"])

            # Main badge body (3-split color + shape double coding)
            cx, cy = 12, 12
            if col == 0:  # taxi_only (amber circle)
                d.ellipse([4, 4, 19, 19], fill=PAL["taxi"], outline=PAL["bg0"])
            elif col == 1:  # taxi_bus (top amber / bottom teal)
                d.pieslice([4, 4, 19, 19], 180, 360, fill=PAL["taxi"], outline=PAL["bg0"])
                d.pieslice([4, 4, 19, 19], 0, 180, fill=PAL["bus"], outline=PAL["bg0"])
            elif col == 2:  # taxi_subway (amber + crimson diamond corners)
                d.pieslice([4, 4, 19, 19], 180, 360, fill=PAL["taxi"], outline=PAL["bg0"])
                d.pieslice([4, 4, 19, 19], 0, 180, fill=PAL["sub"], outline=PAL["bg0"])
                d.rectangle([10, 2, 13, 4], fill=PAL["subL"], outline=PAL["bg0"])
            elif col == 3:  # taxi_bus_subway (3-split iconic ring)
                d.pieslice([3, 3, 20, 20], 180, 300, fill=PAL["taxi"], outline=PAL["bg0"])
                d.pieslice([3, 3, 20, 20], 300, 60, fill=PAL["bus"], outline=PAL["bg0"])
                d.pieslice([3, 3, 20, 20], 60, 180, fill=PAL["sub"], outline=PAL["bg0"])
            elif col == 4:  # corridor_dock (3-split + Sincheon cyan dock bar)
                d.pieslice([3, 3, 20, 20], 180, 360, fill=PAL["taxi"], outline=PAL["bg0"])
                d.pieslice([3, 3, 20, 20], 0, 180, fill=PAL["bus"], outline=PAL["bg0"])
                d.rectangle([5, 17, 18, 21], fill=PAL["w3"], outline=PAL["bg0"])
            elif col == 5:  # mega_transfer (octagonal double rim)
                d.rectangle([3, 3, 20, 20], fill=PAL["sub"], outline=PAL["gold"])
                d.rectangle([5, 5, 18, 18], fill=PAL["taxi"], outline=PAL["bg0"])
                d.rectangle([5, 12, 18, 18], fill=PAL["bus"])
            elif col == 6:  # start_hub (amber + gold corner rivets)
                d.ellipse([4, 4, 19, 19], fill=PAL["taxi"], outline=PAL["bg0"])
                for rx, ry in [(3, 3), (19, 3), (3, 19), (19, 19)]:
                    d.point((rx, ry), fill=PAL["gold"])

            # Clean inner slate window for crisp station number contrast
            d.ellipse([7, 7, 16, 16], fill=PAL["bg1"], outline=PAL["bg0"])
            sheet.paste(cell, (col * 24, row * 24))
    sheet.save(OUT_DIR / "station_badges_sheet.png")

# -----------------------------------------------------------------------------
# 3. PAWNS SHEET (8 units x 2 idle frames, 24x32 cells -> 192x64)
# -----------------------------------------------------------------------------
def add_rim_highlight(cell, rim_color):
    """Adds a subtle 1px top/side luminous rim outside dark outline for instant separation on dark noir maps."""
    w, h = cell.size
    src = cell.load()
    out = cell.copy()
    dst = out.load()
    for y in range(h - 7):  # Rim around hat, shoulders & coat/cape (not feet/shadow)
        for x in range(w):
            if src[x, y][3] == 0:
                # Top or side edge adjacent to opaque silhouette
                for dx, dy in [(0, 1), (-1, 0), (1, 0)]:
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h - 7 and src[nx, ny][3] > 200:
                        dst[x, y] = rim_color
                        break
    return out

def brighten(rgba, amount=48):
    r, g, b, a = rgba
    return (min(255, r + amount), min(255, g + amount), min(255, b + amount), a)

def darken(rgba, amount=42):
    r, g, b, a = rgba
    return (max(0, r - amount), max(0, g - amount), max(0, b - amount), a)

def draw_pawn(coat_color, hat_color, is_mrx=False, is_bobby=False, frame=0):
    cell = Image.new("RGBA", (24, 32), PAL["clear"])
    d = ImageDraw.Draw(cell)
    bob = -1 if frame == 1 else 0
    coat_hi = brighten(coat_color, 55)
    coat_lo = darken(coat_color, 45)
    hat_hi = brighten(hat_color, 55)

    # Subtle ground shadow
    d.ellipse([6, 27, 17, 30], fill=(8, 12, 22, 165))

    if is_mrx:
        # ICONIC PHANTOM K: Tall Phantom Top-Hat + Glowing Gold Eyes + Neon-Violet Flared Cape!
        cape_outer = hex_rgba("#3B0764")   # Deep royal violet cloak (NOT background black!)
        cape_mid   = hex_rgba("#6D28D9")   # Vivid phantom violet body
        cape_inner = hex_rgba("#E879F9")   # Luminous neon-magenta cape lining
        cape_edge  = hex_rgba("#F5D0FE")   # Crisp lavender-white shoulder & collar flare
        crimson    = hex_rgba("#F43F5E")   # Signature crimson-gold hatband & cravat

        # Boots
        d.rectangle([8, 24 + bob, 10, 28], fill=hex_rgba("#1E1B4B"))
        d.rectangle([13, 24 + bob, 15, 28], fill=hex_rgba("#1E1B4B"))

        # Dramatic flared phantom cape (wider silhouette in active frame 1!)
        flare = 1 if frame == 1 else 0
        d.polygon([
            (6 - flare, 13 + bob), (17 + flare, 13 + bob),
            (20 + flare, 24 + bob), (3 - flare, 24 + bob)
        ], fill=cape_outer)
        # Luminous inner magenta cape panels + violet suit center
        d.polygon([
            (7, 14 + bob), (16, 14 + bob),
            (18 + flare, 23 + bob), (5 - flare, 23 + bob)
        ], fill=cape_mid)
        # Bright neon-magenta cape lapels & collar flare
        d.line([(6 - flare, 14 + bob), (4 - flare, 23 + bob)], fill=cape_inner)
        d.line([(17 + flare, 14 + bob), (19 + flare, 23 + bob)], fill=cape_inner)
        # High upturned phantom collar
        d.polygon([(5, 11 + bob), (8, 13 + bob), (6, 15 + bob)], fill=cape_inner)
        d.polygon([(18, 11 + bob), (15, 13 + bob), (17, 15 + bob)], fill=cape_inner)
        # Crisp white shirt V + crimson-gold Phantom cravat jewel
        d.polygon([(10, 14 + bob), (13, 14 + bob), (12, 18 + bob), (11, 18 + bob)], fill=PAL["white"])
        d.rectangle([11, 15 + bob, 12, 17 + bob], fill=crimson)
        d.point((11, 15 + bob), fill=PAL["gold"])

        # Masked shadow face + bright glowing golden phantom eyes
        d.rectangle([8, 8 + bob, 15, 13 + bob], fill=hex_rgba("#170B2B"))
        # Domino mask highlight
        d.line([(8, 10 + bob), (15, 10 + bob)], fill=hex_rgba("#4C1D95"))
        eye_c = PAL["white"] if frame == 1 else PAL["gold"]
        d.rectangle([9, 10 + bob, 10, 10 + bob], fill=eye_c)
        d.rectangle([13, 10 + bob, 14, 10 + bob], fill=eye_c)
        d.point((9, 10 + bob), fill=PAL["gold"])
        d.point((14, 10 + bob), fill=PAL["gold"])

        # Iconic Tall Phantom Top-Hat / Fedora with bright crimson + gold band
        d.rectangle([4, 7 + bob, 19, 8 + bob], fill=cape_mid)       # Wide brim
        d.line([(5, 7 + bob), (18, 7 + bob)], fill=cape_edge)      # Brim top glint
        d.rectangle([7, 2 + bob, 16, 6 + bob], fill=cape_outer)    # Tall crown
        d.rectangle([8, 2 + bob, 15, 3 + bob], fill=cape_mid)      # Crown highlight
        d.line([(7, 6 + bob), (16, 6 + bob)], fill=crimson)        # Crimson band
        d.rectangle([10, 5 + bob, 13, 6 + bob], fill=PAL["gold"])  # Gold buckle

        outlined = outline_sprite(cell, outline_color=hex_rgba("#090412"))
        rim = hex_rgba("#F0ABFC", 235) if frame == 1 else hex_rgba("#E879F9", 210)
        return add_rim_highlight(outlined, rim)

    # Legs / boots
    d.rectangle([8, 23 + bob, 10, 27], fill=PAL["bg1"])
    d.rectangle([13, 23 + bob, 15, 27], fill=PAL["bg1"])

    # Trench coat / Patrol uniform torso with 3-tone 16-bit shading
    d.polygon([(6, 13 + bob), (17, 13 + bob), (19, 24 + bob), (4, 24 + bob)], fill=coat_color)
    # Shoulder specular highlight + hem shadow
    d.line([(7, 13 + bob), (16, 13 + bob)], fill=coat_hi)
    d.line([(5, 23 + bob), (18, 23 + bob)], fill=coat_lo)
    d.line([(18, 15 + bob), (19, 23 + bob)], fill=coat_lo)

    # Crisp white shirt collar + dark tie + golden detective/police chest badge!
    d.polygon([(10, 13 + bob), (13, 13 + bob), (12, 17 + bob), (11, 17 + bob)], fill=PAL["white"])
    d.line([(11, 14 + bob), (11, 22 + bob)], fill=PAL["bg0"])
    d.rectangle([14, 15 + bob, 15, 16 + bob], fill=PAL["gold"])   # Gleaming badge
    d.point((8, 15 + bob), fill=PAL["white"])                     # Lapel glint
    if frame == 1:
        # Active frame: gleaming gold lantern/lens glint at side
        d.rectangle([17, 16 + bob, 19, 18 + bob], fill=PAL["gold"])
        d.point((18, 17 + bob), fill=PAL["white"])

    # Expressive face / head with chin shadow
    d.rectangle([8, 8 + bob, 15, 13 + bob], fill=PAL["skin"])
    d.line([(8, 13 + bob), (15, 13 + bob)], fill=PAL["skinD"])
    d.rectangle([9, 10 + bob, 10, 11 + bob], fill=PAL["bg0"])
    d.rectangle([13, 10 + bob, 14, 11 + bob], fill=PAL["bg0"])
    d.point((9, 10 + bob), fill=PAL["white"])   # Eye catchlight
    d.point((13, 10 + bob), fill=PAL["white"])

    # Hat (Police Peaked Cap vs Noir Detective Fedora)
    if is_bobby:
        d.rectangle([6, 4 + bob, 17, 7 + bob], fill=hat_color)
        d.line([(7, 4 + bob), (16, 4 + bob)], fill=hat_hi)
        d.rectangle([5, 7 + bob, 18, 8 + bob], fill=PAL["bg1"])     # Dark visor
        d.rectangle([11, 5 + bob, 12, 6 + bob], fill=PAL["gold"])   # Gold police emblem
        d.line([(6, 13 + bob), (8, 13 + bob)], fill=PAL["white"])   # White epaulets
        d.line([(15, 13 + bob), (17, 13 + bob)], fill=PAL["white"])
    else:
        d.rectangle([4, 7 + bob, 19, 8 + bob], fill=hat_color)      # Wide Fedora brim
        d.line([(5, 7 + bob), (18, 7 + bob)], fill=hat_hi)          # Brim highlight
        d.rectangle([7, 3 + bob, 16, 6 + bob], fill=hat_color)      # Crown
        d.line([(8, 3 + bob), (15, 3 + bob)], fill=hat_hi)          # Crown top glint
        d.line([(7, 6 + bob), (16, 6 + bob)], fill=PAL["white"])    # Crisp white hatband

    outlined = outline_sprite(cell, outline_color=PAL["bg0"])
    rim_c = PAL["gold"] if frame == 1 else hex_rgba("#F8FAFC", 205)
    return add_rim_highlight(outlined, rim_c)

def build_pawns():
    sheet = Image.new("RGBA", (24 * 8, 32 * 2), PAL["clear"])
    patrol_coat = hex_rgba("#60A5FA")  # Crisp visible Police Sky-Steel
    patrol_cap  = hex_rgba("#3B82F6")
    patrol_cap2 = hex_rgba("#93C5FD")
    specs = [
        (PAL["d1"], PAL["d1"], False, False),
        (PAL["d2"], PAL["d2"], False, False),
        (PAL["d3"], PAL["d3"], False, False),
        (PAL["d4"], PAL["d4"], False, False),
        (PAL["d5"], PAL["d5"], False, False),
        (patrol_coat, patrol_cap, False, True),
        (patrol_coat, patrol_cap2, False, True),
        (PAL["mrx"], PAL["mrx"], True, False),
    ]
    for row in range(2):
        for col, (coat, hat, is_mrx, is_bobby) in enumerate(specs):
            sprite = draw_pawn(coat, hat, is_mrx=is_mrx, is_bobby=is_bobby, frame=row)
            sheet.paste(sprite, (col * 24, row * 32))
    sheet.save(OUT_DIR / "pawns_sheet.png")

# -----------------------------------------------------------------------------
# 4. TICKETS & SKETCHPAD MARKERS (8x2 grid of 16x16 -> 128x32)
# -----------------------------------------------------------------------------
def build_tickets_and_markers():
    sheet = Image.new("RGBA", (16 * 8, 16 * 2), PAL["clear"])

    def ticket_cell(bg, accent, label):
        c = Image.new("RGBA", (16, 16), PAL["clear"])
        d = ImageDraw.Draw(c)
        d.rectangle([1, 3, 14, 12], fill=bg, outline=PAL["bg0"])
        d.rectangle([2, 4, 13, 5], fill=accent)
        # Ticket notches
        d.point((1, 7), fill=PAL["clear"])
        d.point((14, 7), fill=PAL["clear"])
        draw_pixel_text(c, label, 4 if len(label) == 2 else 6, 7, PAL["bg0"] if bg != PAL["bg1"] else PAL["gold"])
        return c

    row0 = [
        ticket_cell(PAL["taxi"], PAL["taxiL"], "T"),
        ticket_cell(PAL["bus"], PAL["busL"], "B"),
        ticket_cell(PAL["sub"], PAL["subL"], "M"),
        ticket_cell(PAL["bg1"], PAL["mrx"], "?"),
        ticket_cell(PAL["gold"], PAL["white"], "2X"),
    ]
    # Slot frames: normal, reveal gold, pulse
    for border, inner in [(PAL["bg4"], PAL["bg2"]), (PAL["gold"], PAL["bg1"]), (PAL["w3"], PAL["bg2"])]:
        c = Image.new("RGBA", (16, 16), PAL["clear"])
        d = ImageDraw.Draw(c)
        d.rectangle([1, 1, 14, 14], fill=inner, outline=border)
        if border == PAL["gold"]:
            for rx, ry in [(2, 2), (13, 2), (2, 13), (13, 13)]:
                d.point((rx, ry), fill=PAL["white"])
        row0.append(c)

    for col, cell in enumerate(row0):
        sheet.paste(cell, (col * 16, 0))

    # Row 1: Sketchpad markers & Move Grades
    row1_specs = [
        ("?", PAL["gold"]),
        ("X", PAL["red"]),
        ("W", PAL["w3"]),
        (">", PAL["d3"]),
        ("*", PAL["taxiL"]),
        ("!!", PAL["w3"]),
        ("!", PAL["d3"]),
        ("??", PAL["red"]),
    ]
    for col, (sym, colr) in enumerate(row1_specs):
        c = Image.new("RGBA", (16, 16), PAL["clear"])
        d = ImageDraw.Draw(c)
        if sym == ">":
            d.polygon([(3, 5), (9, 5), (9, 2), (14, 8), (9, 14), (9, 11), (3, 11)], fill=colr, outline=PAL["bg0"])
        elif sym == "*":
            d.line([(8, 1), (8, 14)], fill=colr)
            d.line([(1, 8), (14, 8)], fill=colr)
            d.line([(3, 3), (12, 12)], fill=PAL["gold"])
            d.line([(12, 3), (3, 12)], fill=PAL["gold"])
        else:
            d.ellipse([1, 1, 14, 14], fill=PAL["bg1"], outline=colr)
            tx = 4 if len(sym) == 2 else 6
            draw_pixel_text(c, sym, tx, 5, colr)
        sheet.paste(c, (col * 16, 16))

    sheet.save(OUT_DIR / "tickets_and_markers_sheet.png")

# -----------------------------------------------------------------------------
# 5. OFFICIAL STAMPS SHEET (3x2 grid of 64x32 -> 192x64)
# -----------------------------------------------------------------------------
def build_stamps():
    sheet = Image.new("RGBA", (64 * 3, 32 * 2), PAL["clear"])
    stamps = [
        ("ARRESTED", PAL["red"]),
        ("AIDED", PAL["blue"]),
        ("ESCAPED", PAL["cream"]),
        ("BRILLIANT", PAL["w3"]),
        ("BLUNDER", PAL["d1"]),
        ("SECRET", PAL["gold"]),
    ]
    for idx, (label, color) in enumerate(stamps):
        cell = Image.new("RGBA", (64, 32), PAL["clear"])
        d = ImageDraw.Draw(cell)
        d.rectangle([2, 4, 61, 27], fill=(11, 15, 26, 210), outline=color)
        d.rectangle([4, 6, 59, 25], outline=color)
        # Pixel distressed ink speckles on stamp frame
        for sx in range(6, 58, 7):
            d.point((sx, 4), fill=PAL["clear"])
            d.point((sx + 2, 27), fill=PAL["clear"])
        text_w = len(label) * 4 - 1
        scale = 2 if text_w * 2 <= 52 else 1
        tx = (64 - (len(label) * 4 * scale - scale)) // 2
        ty = (32 - 5 * scale) // 2
        draw_pixel_text(cell, label, tx, ty, color, scale=scale)
        sheet.paste(cell, ((idx % 3) * 64, (idx // 3) * 32))
    sheet.save(OUT_DIR / "stamps_sheet.png")

# -----------------------------------------------------------------------------
# 6. PORTRAITS SHEET (6 x 48x48 -> 288x48)
# -----------------------------------------------------------------------------
def draw_portrait(kind):
    c = Image.new("RGBA", (48, 48), PAL["bg1"])
    d = ImageDraw.Draw(c)
    # Noir backdrop + subtle diagonal rain streaks
    d.rectangle([0, 0, 47, 47], fill=PAL["bg2"], outline=PAL["bg5"])
    for rx in range(4, 46, 9):
        d.line([(rx, 2), (rx - 3, 12)], fill=PAL["bg3"])

    # Shoulders & trench coat
    coat = {
        "chief_neutral": PAL["bg4"],
        "chief_impressed": PAL["bg4"],
        "chief_shocked": PAL["bg4"],
        "mrx": PAL["bg0"],
        "detective": PAL["w2"],
        "boss_sincheon": PAL["w1"],
    }[kind]
    d.polygon([(6, 46), (41, 46), (36, 33), (11, 33)], fill=coat, outline=PAL["bg0"])
    d.polygon([(20, 33), (27, 33), (24, 42)], fill=PAL["cream"])  # Shirt/tie V
    d.line([(24, 35), (24, 44)], fill=PAL["red"] if "chief" in kind else PAL["mrx"])

    # Head
    face_c = PAL["bg0"] if kind in ("mrx", "boss_sincheon") else PAL["skin"]
    d.rectangle([15, 15, 32, 33], fill=face_c, outline=PAL["bg0"])
    if face_c == PAL["skin"]:
        d.rectangle([15, 29, 32, 33], fill=PAL["skinD"])  # Jaw shadow

    # Hat / Hair
    if kind in ("mrx", "boss_sincheon"):
        hat_c = PAL["bg1"] if kind == "mrx" else PAL["w0"]
        band_c = PAL["mrx"] if kind == "mrx" else PAL["w3"]
        d.rectangle([8, 14, 39, 17], fill=hat_c, outline=PAL["bg0"])
        d.rectangle([13, 6, 34, 14], fill=hat_c, outline=PAL["bg0"])
        d.rectangle([14, 12, 33, 14], fill=band_c)
        # Glowing glasses/eyes
        d.rectangle([17, 21, 22, 23], fill=PAL["white"] if kind == "mrx" else PAL["w3"])
        d.rectangle([25, 21, 30, 23], fill=PAL["white"] if kind == "mrx" else PAL["w3"])
    elif "chief" in kind:
        # Silver-streaked veteran police chief hair + mustache
        d.rectangle([14, 10, 33, 16], fill=PAL["bobby"], outline=PAL["bg0"])
        d.rectangle([17, 26, 30, 28], fill=PAL["bobby"])  # Mustache
        # Eyes & expression
        if kind == "chief_neutral":
            d.rectangle([18, 20, 20, 22], fill=PAL["bg0"])
            d.rectangle([27, 20, 29, 22], fill=PAL["bg0"])
        elif kind == "chief_impressed":
            d.rectangle([18, 19, 20, 22], fill=PAL["gold"])
            d.rectangle([27, 19, 29, 22], fill=PAL["gold"])
            draw_pixel_text(c, "!!", 36, 6, PAL["w3"])
        elif kind == "chief_shocked":
            d.rectangle([17, 19, 21, 23], fill=PAL["white"], outline=PAL["bg0"])
            d.rectangle([26, 19, 30, 23], fill=PAL["white"], outline=PAL["bg0"])
            d.point((19, 21), fill=PAL["bg0"])
            d.point((28, 21), fill=PAL["bg0"])
            d.rectangle([21, 29, 26, 31], fill=PAL["bg0"])
            draw_pixel_text(c, "??", 35, 6, PAL["red"])
    else:  # detective lead
        d.rectangle([10, 13, 37, 16], fill=PAL["d2"], outline=PAL["bg0"])
        d.rectangle([14, 7, 33, 13], fill=PAL["d2"], outline=PAL["bg0"])
        d.rectangle([18, 20, 20, 22], fill=PAL["bg0"])
        d.rectangle([27, 20, 29, 22], fill=PAL["bg0"])
        d.line([(21, 28), (26, 28)], fill=PAL["bg0"])

    # Inner frame highlight
    d.rectangle([1, 1, 46, 46], outline=PAL["bg0"])
    return c

def build_portraits():
    sheet = Image.new("RGBA", (48 * 6, 48), PAL["clear"])
    kinds = ["chief_neutral", "chief_impressed", "chief_shocked", "mrx", "detective", "boss_sincheon"]
    for idx, k in enumerate(kinds):
        sheet.paste(draw_portrait(k), (idx * 48, 0))
    sheet.save(OUT_DIR / "portraits_sheet.png")

# -----------------------------------------------------------------------------
# 7. DAEGU LANDMARKS SHEET (6 x 32x32 -> 192x32)
# -----------------------------------------------------------------------------
def build_landmarks():
    sheet = Image.new("RGBA", (32 * 6, 32), PAL["clear"])

    # 0: 83 Tower
    c0 = Image.new("RGBA", (32, 32), PAL["clear"])
    d = ImageDraw.Draw(c0)
    d.line([(16, 2), (16, 8)], fill=PAL["red"])
    d.rectangle([12, 8, 20, 13], fill=PAL["bg5"], outline=PAL["bg0"])
    d.line([(13, 10), (19, 10)], fill=PAL["gold"])
    d.polygon([(14, 13), (18, 13), (20, 29), (12, 29)], fill=PAL["bg4"], outline=PAL["bg0"])
    sheet.paste(outline_sprite(c0), (0, 0))

    # 1: Banwoldang Metro Dome
    c1 = Image.new("RGBA", (32, 32), PAL["clear"])
    d = ImageDraw.Draw(c1)
    d.pieslice([4, 10, 27, 30], 180, 360, fill=PAL["bg4"], outline=PAL["bg0"])
    d.rectangle([4, 20, 27, 28], fill=PAL["bg3"], outline=PAL["bg0"])
    d.rectangle([8, 22, 14, 25], fill=PAL["L1"])
    d.rectangle([17, 22, 23, 25], fill=PAL["L2"])
    sheet.paste(outline_sprite(c1), (32, 0))

    # 2: Suseong Lake Pavilion
    c2 = Image.new("RGBA", (32, 32), PAL["clear"])
    d = ImageDraw.Draw(c2)
    d.ellipse([2, 18, 29, 29], fill=PAL["w2"], outline=PAL["w3"])
    d.polygon([(8, 14), (16, 8), (24, 14)], fill=PAL["bg5"], outline=PAL["bg0"])
    d.rectangle([11, 14, 21, 20], fill=PAL["taxiL"], outline=PAL["bg0"])
    sheet.paste(outline_sprite(c2), (64, 0))

    # 3: Dongdaegu KTX Train
    c3 = Image.new("RGBA", (32, 32), PAL["clear"])
    d = ImageDraw.Draw(c3)
    d.rectangle([2, 14, 29, 24], fill=PAL["cream"], outline=PAL["bg0"])
    d.polygon([(22, 14), (29, 19), (29, 24), (22, 24)], fill=PAL["DK"])
    d.line([(3, 19), (27, 19)], fill=PAL["DK"])
    d.rectangle([6, 16, 10, 18], fill=PAL["bg1"])
    d.rectangle([13, 16, 17, 18], fill=PAL["bg1"])
    sheet.paste(outline_sprite(c3), (96, 0))

    # 4: Sincheon Bridge Arch
    c4 = Image.new("RGBA", (32, 32), PAL["clear"])
    d = ImageDraw.Draw(c4)
    d.rectangle([2, 21, 29, 28], fill=PAL["w1"])
    d.arc([4, 9, 27, 26], 180, 360, fill=PAL["w3"])
    d.rectangle([2, 19, 29, 21], fill=PAL["bg5"], outline=PAL["bg0"])
    sheet.paste(outline_sprite(c4), (128, 0))

    # 5: Line 3 Monorail Skybeam
    c5 = Image.new("RGBA", (32, 32), PAL["clear"])
    d = ImageDraw.Draw(c5)
    d.rectangle([2, 18, 29, 20], fill=PAL["bg4"])
    d.rectangle([8, 20, 10, 29], fill=PAL["bg3"])
    d.rectangle([21, 20, 23, 29], fill=PAL["bg3"])
    d.rectangle([6, 11, 25, 17], fill=PAL["L3"], outline=PAL["bg0"])
    d.rectangle([9, 13, 13, 15], fill=PAL["bg1"])
    d.rectangle([16, 13, 20, 15], fill=PAL["bg1"])
    sheet.paste(outline_sprite(c5), (160, 0))

    sheet.save(OUT_DIR / "landmarks_daegu_sheet.png")

# -----------------------------------------------------------------------------
# 8. DAEGU 100-NODE PIXEL NOIR MAP PREVIEW (512x512 Bayer 4x4 Dithered Terrain)
# -----------------------------------------------------------------------------
BAYER_4X4 = [
    [0,  8,  2, 10],
    [12, 4, 14,  6],
    [3, 11,  1,  9],
    [15, 7, 13,  5],
]

def build_daegu_map_preview():
    pack = json.loads(DAEGU_JSON.read_text(encoding="utf-8"))
    W, H = 512, 512
    img = Image.new("RGBA", (W, H), PAL["bg0"])
    px = img.load()

    # Bayer 4x4 dithered Noir urban basin + mountain contours (Palgongsan N, Apsan S)
    for y in range(H):
        for x in range(W):
            dx = (x - 256) / 256.0
            dy = (y - 260) / 256.0
            dist_center = math.hypot(dx * 0.95, dy * 1.05)
            # Subtle urban density falloff
            val = max(0.0, min(1.0, 1.0 - dist_center))
            bayer = BAYER_4X4[y & 3][x & 3] / 16.0
            if val > 0.65 + bayer * 0.18:
                c = PAL["bg2"]
            elif val > 0.35 + bayer * 0.22:
                c = PAL["bg1"]
            else:
                c = PAL["bg0"]
            # Faint city grid micro-blocks in central basin
            if val > 0.38 and ((x % 16 == 0) or (y % 16 == 0)) and ((x + y) % 4 == 0):
                c = PAL["bg3"]
            px[x, y] = c

    d = ImageDraw.Draw(img)
    # Geumho River (North arc) & Sincheon River (South-North spine)
    geumho = [(0, 185), (90, 150), (190, 125), (305, 105), (410, 140), (511, 195)]
    sincheon = [(290, 480), (282, 405), (325, 388), (302, 286), (302, 240), (288, 184), (240, 146), (308, 105)]
    d.line(geumho, fill=PAL["w1"], width=10)
    d.line(geumho, fill=PAL["w2"], width=4)
    d.line(sincheon, fill=PAL["w1"], width=9)
    d.line(sincheon, fill=PAL["w2"], width=4)

    nodes = {n["id"]: (n["x"] // 2, n["y"] // 2, n) for n in pack["nodes"]}
    line_colors = {"L1": PAL["L1"], "L2": PAL["L2"], "L3": PAL["L3"], "DK": PAL["DK"]}

    # Draw edges strictly by zPosition order: Taxi -> Bus -> Subway -> Sincheon Corridor
    for e in pack["edges"]:
        if e["transport"] == "taxi":
            p1, p2 = nodes[e["from"]][:2], nodes[e["to"]][:2]
            d.line([p1, p2], fill=PAL["bg4"], width=1)
    for e in pack["edges"]:
        if e["transport"] == "bus":
            p1, p2 = nodes[e["from"]][:2], nodes[e["to"]][:2]
            d.line([p1, p2], fill=PAL["bus"], width=1)
    for e in pack["edges"]:
        if e["transport"] == "subway":
            p1, p2 = nodes[e["from"]][:2], nodes[e["to"]][:2]
            lc = line_colors.get(e["line"], PAL["sub"])
            d.line([p1, p2], fill=PAL["bg0"], width=4)
            d.line([p1, p2], fill=lc, width=2)
    for e in pack["edges"]:
        if e["transport"] == "corridor":
            p1, p2 = nodes[e["from"]][:2], nodes[e["to"]][:2]
            d.line([p1, p2], fill=PAL["w3"], width=2)

    # Draw crisp pixel stations (3-split/coded dots)
    for nid, (x, y, n) in nodes.items():
        trans = set(n["availableTransports"])
        if "corridor" in trans:
            d.rectangle([x - 4, y - 4, x + 4, y + 4], fill=PAL["w3"], outline=PAL["bg0"])
            d.rectangle([x - 2, y - 2, x + 2, y + 2], fill=PAL["bg1"])
        elif len(n["metroLines"]) >= 2:
            d.rectangle([x - 4, y - 4, x + 4, y + 4], fill=PAL["gold"], outline=PAL["bg0"])
            d.rectangle([x - 2, y - 2, x + 2, y + 2], fill=PAL["sub"])
        elif "subway" in trans:
            d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=PAL["sub"], outline=PAL["bg0"])
        elif "bus" in trans:
            d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=PAL["bus"], outline=PAL["bg0"])
        else:
            d.rectangle([x - 2, y - 2, x + 2, y + 2], fill=PAL["taxi"], outline=PAL["bg0"])

    img.save(OUT_DIR / "daegu_map_preview.png")

if __name__ == "__main__":
    build_lut_palettes()
    build_station_badges()
    build_pawns()
    build_tickets_and_markers()
    build_stamps()
    build_portraits()
    build_landmarks()
    build_daegu_map_preview()
    for p in sorted(OUT_DIR.glob("*.png")):
        im = Image.open(p)
        print(f"Built {p.name:30s} {im.size[0]:4d}x{im.size[1]:<4d} ({p.stat().st_size} bytes)")
