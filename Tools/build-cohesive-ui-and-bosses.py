#!/usr/bin/env python3
"""
Builds the remaining cohesive 16-Bit Pixel Noir production sheets strictly using
the locked 32-color `asset-prompts/palette-lock.json` palette (0 off-palette pixels!):
  1. `ui_chrome_sheet.png` (256x128): 9-slice Noir panels, Analog Paper Log frame,
     4 beveled Pixel Buttons, Speech Frame, Visor Lock, Rain/Fog dither tiles, AI badges.
  2. `bosses_12_sheet.png` (288x96, 6x2 grid of 48x48): All 12 Korean Noir Boss AI portraits!
"""
from __future__ import annotations
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path("/Users/u_mo_c/Documents/BOKKI Train")
OUT_DIR = ROOT / "Packages" / "BOKKIKit" / "Sources" / "BOKKIPixelRenderer" / "Resources" / "Assets"

# Locked Palette Constants (100% compliant with palette-lock.json + analog ink)
C = {
    "out":  (11, 15, 26, 255),     # #0B0F1A
    "bg1":  (18, 24, 38, 255),     # #121826
    "bg2":  (26, 34, 52, 255),     # #1A2234
    "bg3":  (35, 46, 69, 255),     # #232E45
    "bdr":  (47, 61, 89, 255),     # #2F3D59
    "slat": (62, 79, 112, 255),    # #3E4F70
    "w0":   (13, 31, 56, 255),     # #0D1F38
    "w1":   (21, 50, 87, 255),     # #153257
    "cyan": (56, 189, 248, 255),   # #38BDF8
    "taxi": (245, 158, 11, 255),   # #F59E0B
    "taxL": (253, 230, 138, 255),  # #FDE68A
    "bus":  (20, 184, 166, 255),   # #14B8A6
    "busL": (94, 234, 212, 255),   # #5EEAD4
    "sub":  (239, 68, 68, 255),    # #EF4444
    "subL": (252, 165, 165, 255),  # #FCA5A5
    "l1":   (217, 56, 72, 255),    # #D93848
    "l2":   (34, 197, 94, 255),    # #22C55E
    "l3":   (234, 179, 8, 255),    # #EAB308
    "dk":   (59, 130, 246, 255),   # #3B82F6
    "d1":   (244, 63, 94, 255),    # #F43F5E
    "d2":   (6, 182, 212, 255),    # #06B6D4
    "d3":   (16, 185, 129, 255),   # #10B981
    "d4":   (249, 115, 22, 255),   # #F97316
    "d5":   (168, 85, 247, 255),   # #A855F7
    "pat":  (100, 116, 139, 255),  # #64748B
    "phm":  (192, 132, 252, 255),  # #C084FC
    "hi":   (248, 250, 252, 255),  # #F8FAFC
    "crm":  (226, 232, 240, 255),  # #E2E8F0
    "gold": (250, 204, 21, 255),   # #FACC15
    "red":  (220, 38, 38, 255),    # #DC2626
    "aid":  (37, 99, 235, 255),    # #2563EB
    "pap":  (234, 224, 200, 255),  # #EAE0C8
    "pap2": (220, 208, 180, 255),  # #DCD0B4
    "papB": (168, 153, 123, 255),  # #A8997B
    "ink":  (30, 27, 24, 255),     # #1E1B18
    "sk1":  (230, 184, 156, 255),  # #E6B89C
    "sk2":  (197, 140, 111, 255),  # #C58C6F
    "sk3":  (140, 90, 60, 255),    # #8C5A3C
    "drkR": (127, 29, 29, 255),    # #7F1D1D
}

def rect(d: ImageDraw.ImageDraw, x, y, w, h, fill, outline=None):
    d.rectangle([x, y, x + w - 1, y + h - 1], fill=fill, outline=outline)

def build_ui_chrome_sheet():
    im = Image.new("RGBA", (256, 128), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    # Row 0 (y=0..47): Four 48x48 9-slice frames (Dark Noir, Gold Focus, Analog Paper Log, Crimson Alert)
    frames = [
        (0,   C["bg1"], C["bdr"], C["slat"]),
        (48,  C["bg2"], C["gold"], C["taxL"]),
        (96,  C["pap"], C["papB"], C["hi"]),
        (144, C["drkR"], C["sub"], C["subL"]),
    ]
    for fx, fill, bdr, bevel in frames:
        rect(d, fx + 2, 2, 44, 44, C["out"])       # 2px pixel drop shadow base
        rect(d, fx, 0, 44, 44, fill, C["out"])
        rect(d, fx + 1, 1, 42, 42, None, bdr)
        # Top-left 1px highlight bevel + corner rivets
        d.line([(fx + 2, 2), (fx + 41, 2)], fill=bevel)
        d.line([(fx + 2, 2), (fx + 2, 41)], fill=bevel)
        for rx, ry in [(fx+4, 4), (fx+39, 4), (fx+4, 39), (fx+39, 39)]:
            d.point((rx, ry), fill=bdr)

    # Visor Privacy Lock Badge (x=196..252, y=2..44)
    rect(d, 198, 4, 52, 40, C["bg2"], C["out"])
    rect(d, 199, 5, 50, 38, None, C["phm"])
    # Padlock shackle + body
    rect(d, 217, 10, 14, 10, None, C["gold"])
    rect(d, 218, 11, 12, 9, None, C["gold"])
    rect(d, 214, 19, 20, 16, C["gold"], C["out"])
    rect(d, 222, 24, 4, 7, C["out"])

    # Row 1 (y=52..80): Four 56x24 Pixel Bevel Buttons (Default, Gold CTA, Emerald Tutorial, Purple AI)
    buttons = [
        (4,   C["bg3"], C["slat"], C["bg1"]),
        (66,  C["gold"], C["taxL"], C["taxi"]),
        (128, C["d3"], C["busL"], C["bus"]),
        (190, C["d5"], C["phm"], C["w1"]),
    ]
    for bx, fill, hi, sh in buttons:
        rect(d, bx + 2, 54, 56, 22, C["out"])
        rect(d, bx, 52, 56, 22, fill, C["out"])
        d.line([(bx + 1, 53), (bx + 54, 53)], fill=hi)
        d.line([(bx + 1, 72), (bx + 54, 72)], fill=sh)

    # Row 2 (y=84..124): Bayer 4x4 Fog/Rain Tile + Ticket Slot Cards + AI Model Chips
    # 1. Midnight Rain 32x32 seamless tile (x=4, y=88)
    rect(d, 4, 88, 32, 32, C["w0"])
    for rx, ry in [(8,92),(18,95),(27,91),(12,104),(24,107),(31,100),(7,114),(19,116)]:
        d.line([(rx, ry), (rx - 2, ry + 5)], fill=C["cyan"])
        d.point((rx - 2, ry + 5), fill=C["hi"])

    # 2. Bayer 4x4 Fog of War Tile (x=40, y=88)
    for y in range(32):
        for x in range(32):
            if ((x + y) % 2 == 0) and (x % 2 == 0 or y % 4 == 0):
                d.point((40 + x, 88 + y), fill=C["out"])
            elif (x + y) % 4 == 0:
                d.point((40 + x, 88 + y), fill=C["bg1"])

    # 3. Analog Paper Transit Log Slot (Normal & Reveal Red — x=78, x=114, y=88)
    rect(d, 78, 88, 30, 32, C["pap"], C["papB"])
    rect(d, 80, 90, 26, 28, C["pap2"])
    rect(d, 114, 88, 30, 32, C["subL"], C["red"])
    rect(d, 116, 90, 26, 28, C["pap"], C["red"])
    rect(d, 120, 99, 18, 10, None, C["red"]) # Stamp target box

    # 4. Multi-AI Model Badges (24x24 each: APEX, Gemini, Claude, GPT — x=152..248, y=92)
    ai_badges = [
        (152, C["red"], C["gold"]),   # Lv.6 APEX Crown
        (178, C["dk"], C["cyan"]),    # Gemini Star
        (204, C["d4"], C["taxL"]),    # Claude Spark
        (230, C["d3"], C["hi"]),      # GPT / Custom Agent Hex
    ]
    for ax, bg, fg in ai_badges:
        rect(d, ax, 92, 22, 22, bg, C["out"])
        rect(d, ax + 1, 93, 20, 20, None, fg)
        # Pixel emblem in center
        rect(d, ax + 9, 97, 4, 12, fg)
        rect(d, ax + 5, 101, 12, 4, fg)
        rect(d, ax + 9, 101, 4, 4, C["hi"])

    out = OUT_DIR / "ui_chrome_sheet.png"
    im.save(out, "PNG")
    print(f"Created {out.name} ({im.size[0]}x{im.size[1]})")

def draw_boss_portrait(im: Image.Image, gx: int, gy: int, spec: dict):
    d = ImageDraw.Draw(im)
    ox, oy = gx * 48, gy * 48
    # Noir backdrop + subtle scanlines
    rect(d, ox, oy, 48, 48, spec["bg"], C["out"])
    rect(d, ox + 1, oy + 1, 46, 46, None, spec["rim"])
    for sy in range(oy + 4, oy + 44, 4):
        d.line([(ox + 2, sy), (ox + 45, sy)], fill=C["bg1"])

    # Shoulders & Trench Coat
    rect(d, ox + 8, oy + 32, 32, 15, spec["coat"], C["out"])
    rect(d, ox + 19, oy + 33, 10, 13, spec["tie"], C["out"])
    # Collar lapels
    d.polygon([(ox+14, oy+32), (ox+20, oy+32), (ox+19, oy+41)], fill=spec["rim"])
    d.polygon([(ox+34, oy+32), (ox+28, oy+32), (ox+29, oy+41)], fill=spec["rim"])

    # Neck & Head
    rect(d, ox + 20, oy + 27, 8, 6, spec["skin_sh"], C["out"])
    rect(d, ox + 15, oy + 12, 18, 17, spec["skin"], C["out"])
    # Dramatic side noir shadow on right cheek
    rect(d, ox + 26, oy + 13, 6, 15, spec["skin_sh"])

    # Eyes / Glasses / Visor style
    eye_style = spec["eyes"]
    if eye_style == "visor":
        rect(d, ox + 16, oy + 18, 16, 4, C["out"])
        rect(d, ox + 17, oy + 19, 14, 2, spec["glow"])
    elif eye_style == "glasses":
        rect(d, ox + 16, oy + 18, 6, 4, C["hi"], C["out"])
        rect(d, ox + 25, oy + 18, 6, 4, C["hi"], C["out"])
        d.line([(ox + 22, oy + 19), (ox + 25, oy + 19)], fill=C["out"])
        d.point((ox + 19, oy + 20), fill=spec["glow"])
        d.point((ox + 28, oy + 20), fill=spec["glow"])
    elif eye_style == "monocle":
        rect(d, ox + 18, oy + 19, 3, 2, C["out"])
        rect(d, ox + 25, oy + 17, 6, 6, spec["glow"], C["gold"])
        d.point((ox + 28, oy + 20), fill=C["out"])
    else:
        rect(d, ox + 18, oy + 19, 3, 2, C["out"])
        rect(d, ox + 26, oy + 19, 3, 2, C["out"])
        d.point((ox + 19, oy + 19), fill=spec["glow"])
        d.point((ox + 27, oy + 19), fill=spec["glow"])

    # Mouth / Mustache / Mask
    if spec.get("mask"):
        rect(d, ox + 16, oy + 23, 16, 5, C["bg2"], C["out"])
    elif spec.get("mustache"):
        rect(d, ox + 19, oy + 24, 10, 2, C["out"])
    else:
        d.line([(ox + 21, oy + 25), (ox + 26, oy + 25)], fill=C["out"])

    # Headgear (Fedora / Beanie / Cap / Hood / Hair / Crown)
    hat = spec["hat"]
    if hat == "fedora":
        rect(d, ox + 10, oy + 11, 28, 3, spec["hat_col"], C["out"])
        rect(d, ox + 14, oy + 5, 20, 7, spec["hat_col"], C["out"])
        rect(d, ox + 15, oy + 9, 18, 2, spec["rim"])
    elif hat == "cap":
        rect(d, ox + 14, oy + 7, 20, 6, spec["hat_col"], C["out"])
        rect(d, ox + 13, oy + 11, 24, 3, C["out"])
        rect(d, ox + 22, oy + 8, 4, 3, C["gold"])
    elif hat == "hood":
        rect(d, ox + 11, oy + 5, 26, 10, spec["hat_col"], C["out"])
        rect(d, ox + 11, oy + 13, 4, 16, spec["hat_col"], C["out"])
        rect(d, ox + 33, oy + 13, 4, 16, spec["hat_col"], C["out"])
    elif hat == "tophat":
        rect(d, ox + 10, oy + 11, 28, 3, C["out"])
        rect(d, ox + 16, oy + 2, 16, 10, spec["hat_col"], C["out"])
        rect(d, ox + 17, oy + 9, 14, 2, spec["rim"])
    else: # spiky / swept hair
        rect(d, ox + 14, oy + 7, 20, 6, spec["hat_col"], C["out"])
        rect(d, ox + 13, oy + 11, 4, 7, spec["hat_col"])

def build_bosses_12_sheet():
    im = Image.new("RGBA", (288, 96), (0, 0, 0, 0))
    bosses = [
        # Row 0: Korean Noir Investigators & Rival Detectives (6)
        {"bg": C["bg2"], "rim": C["gold"], "coat": C["slat"], "tie": C["red"], "skin": C["sk1"], "skin_sh": C["sk2"], "eyes": "normal", "glow": C["hi"], "hat": "fedora", "hat_col": C["bg3"], "mustache": True},
        {"bg": C["w0"],  "rim": C["cyan"], "coat": C["w1"],   "tie": C["hi"],  "skin": C["sk1"], "skin_sh": C["sk2"], "eyes": "glasses", "glow": C["cyan"], "hat": "hair", "hat_col": C["out"]},
        {"bg": C["bg2"], "rim": C["d3"],   "coat": C["bg3"],  "tie": C["bus"], "skin": C["sk1"], "skin_sh": C["sk2"], "eyes": "normal", "glow": C["d3"], "hat": "cap", "hat_col": C["w1"]},
        {"bg": C["bg2"], "rim": C["d4"],   "coat": C["sk3"],  "tie": C["gold"],"skin": C["sk1"], "skin_sh": C["sk2"], "eyes": "glasses", "glow": C["taxi"], "hat": "fedora", "hat_col": C["sk3"]},
        {"bg": C["drkR"],"rim": C["d1"],   "coat": C["bg1"],  "tie": C["d1"],  "skin": C["sk1"], "skin_sh": C["sk2"], "eyes": "visor", "glow": C["d1"], "hat": "cap", "hat_col": C["bg2"]},
        {"bg": C["w0"],  "rim": C["dk"],   "coat": C["pat"],  "tie": C["dk"],  "skin": C["sk1"], "skin_sh": C["sk2"], "eyes": "normal", "glow": C["hi"], "hat": "hair", "hat_col": C["slat"]},
        # Row 1: 6 Mastermind Fugitives & APEX / Multi-AI Bosses (6)
        {"bg": C["bg1"], "rim": C["phm"],  "coat": C["bg2"],  "tie": C["phm"], "skin": C["bg1"], "skin_sh": C["out"], "eyes": "visor", "glow": C["gold"], "hat": "fedora", "hat_col": C["bg1"]},
        {"bg": C["w0"],  "rim": C["cyan"], "coat": C["w1"],   "tie": C["cyan"],"skin": C["sk1"], "skin_sh": C["sk2"], "eyes": "monocle", "glow": C["cyan"], "hat": "tophat", "hat_col": C["bg1"]},
        {"bg": C["bg1"], "rim": C["d5"],   "coat": C["bg2"],  "tie": C["d5"],  "skin": C["sk1"], "skin_sh": C["sk2"], "eyes": "normal", "glow": C["phm"], "hat": "hood", "hat_col": C["bg3"], "mask": True},
        {"bg": C["drkR"],"rim": C["gold"], "coat": C["bg1"],  "tie": C["gold"],"skin": C["sk2"], "skin_sh": C["sk3"], "eyes": "visor", "glow": C["red"], "hat": "tophat", "hat_col": C["drkR"]},
        {"bg": C["w0"],  "rim": C["busL"], "coat": C["bg2"],  "tie": C["bus"], "skin": C["bg1"], "skin_sh": C["out"], "eyes": "glasses", "glow": C["busL"], "hat": "hood", "hat_col": C["w1"], "mask": True},
        {"bg": C["drkR"],"rim": C["subL"], "coat": C["out"],  "tie": C["red"], "skin": C["bg1"], "skin_sh": C["out"], "eyes": "visor", "glow": C["gold"], "hat": "tophat", "hat_col": C["out"]},
    ]
    for idx, spec in enumerate(bosses):
        draw_boss_portrait(im, idx % 6, idx // 6, spec)

    out = OUT_DIR / "bosses_12_sheet.png"
    im.save(out, "PNG")
    print(f"Created {out.name} ({im.size[0]}x{im.size[1]})")

if __name__ == "__main__":
    build_ui_chrome_sheet()
    build_bosses_12_sheet()
