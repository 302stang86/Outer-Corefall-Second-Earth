#!/usr/bin/env python3
import os
# Generates scripts/tw_orrery_arch_data_extra.gd: the buildings Mitchell asked for after the V3 package (vehicle rental, town hall,
# post office, hardware store, bar, bakery, second diner). Same table layout as tw_orrery_arch_data.gd. Feet.
# id: (name, x, z, w, d, stories, front, wall_h, roof, top, ridge, shed, wall, accent, roof_mat, frame, glaze, door_style)
B = {
 "V1": ("Vehicle rental", 600, 733, 100, 48, 1, "S", 14, "gable", 20, "X", "none", "wall_slate_siding", "painted_dark_steel", "roof_charcoal_standing_seam", "painted_dark_steel", "glass_smoke_blue", "garage"),
 "T1": ("Town hall", 625, -350, 80, 56, 2, "S", 22, "hip", 32, "X", "none", "wall_cream_stucco", "wall_precast_blocks", "roof_bronze_corrugated", "painted_dark_steel", "glass_smoke_blue", "civic"),
 "T2": ("Post office", 480, -338, 60, 45, 1, "S", 12, "gable", 18, "Z", "none", "wall_russet_brick", "painted_dark_steel", "roof_charcoal_standing_seam", "painted_dark_steel", "glass_smoke_blue", "shop"),
 "H1": ("Hardware store", 735, -343, 70, 50, 1, "S", 13, "gable", 19, "X", "none", "wall_slate_siding", "timber_planks", "roof_bronze_corrugated", "painted_dark_steel", "glass_smoke_blue", "shop"),
 "B1": ("Bar", 830, -338, 55, 45, 1, "S", 12, "flat parapet", 14, "none", "none", "wall_russet_brick", "painted_dark_steel", "roof_charcoal_standing_seam", "painted_dark_steel", "glass_smoke_blue", "shop"),
 "B2": ("Bakery", -380, -236, 45, 38, 1, "N", 12, "gable", 17, "Z", "none", "wall_cream_stucco", "canvas_sand", "roof_bronze_corrugated", "painted_dark_steel", "glass_smoke_blue", "shop"),
 "R1": ("Second diner", -300, -236, 60, 42, 1, "N", 12, "shed", 15, "none", "N", "wall_verdant_sage", "painted_dark_steel", "roof_charcoal_standing_seam", "painted_dark_steel", "glass_smoke_blue", "shop"),
}
ops = []; det = []
def front_x(side, L, xc, w):    # left corner of an item centred at xc measured from the centre line, viewed from outside
    return L / 2.0 - w / 2.0 + (xc if side in "NE" else xc)  # centre offset sign handled by caller
for i, (n, x, z, w, d, st, fr, wh, roof, top, ridge, shed, wall, acc, rm, frm, gl, style) in B.items():
    L = {"N": w, "S": w, "E": d, "W": d}
    def add(side, typ, xl, sill, ww, hh):
        ops.append((i, side, typ, round(xl, 2), sill, ww, hh))
    lf = L[fr]
    # front wall
    if style == "garage":
        for k in range(3):
            add(fr, "garage", 6 + k * 18, 0.0, 14, 10)
        add(fr, "door", 70, 0.0, 4, 7)
        add(fr, "window", 79, 3.0, 8, 5)
        add(fr, "window", 90, 3.0, 6, 5)
    elif style == "civic":
        add(fr, "double_door", lf / 2 - 4, 0.0, 8, 9)
        for k in (0, 1):
            for xs in (8, 22, 44, 58):
                add(fr, "window", xs - (0 if xs < lf / 2 else 0) + (lf - 80) / 2, 3.0 + 11.0 * k, 5, 6)
    else:
        add(fr, "door", lf / 2 - 2.5, 0.0, 5, 7.5)
        add(fr, "display", 5, 2.5, lf / 2 - 10, 6.5)
        add(fr, "display", lf / 2 + 6, 2.5, lf / 2 - 11, 6.5)
    # other walls: windows
    for side in "NESW":
        if side == fr:
            continue
        Ls = L[side]
        k = max(int(Ls // 14), 1)
        for j in range(k):
            xl = (j + 0.5) * Ls / k - 2.0
            for f in range(st):
                add(side, "window", xl, 4.0 + 11.0 * f, 4, 4.5)
        if side == {"N": "S", "S": "N", "E": "W", "W": "E"}[fr] and style != "garage":
            add(side, "door", 6, 0.0, 3.5, 7)
    if style == "garage":
        add({"N": "S", "S": "N", "E": "W", "W": "E"}[fr], "door", 6, 0.0, 3.5, 7)
    # details: awning over the shop door and a sign plate above
    if style == "shop":
        det.append((i, fr, "awning", 3.0, 9.5, lf - 6.0, 0.4, 5.0, 0.0))
        det.append((i, fr, "existing sign plate", lf / 2 - 5.0, 10.2, 10.0, 2.5, 0.2, 0.0))
    elif style == "garage":
        det.append((i, fr, "existing sign plate", 10.0, 11.0, 12.0, 3.0, 0.2, 0.0))
    else:
        det.append((i, fr, "porch canopy", lf / 2 - 7.0, 10.0, 14.0, 0.5, 6.0, 0.0))
        det.append((i, fr, "existing sign plate", lf / 2 - 8.0, 31.0 - 22.0 + 12.0, 16.0, 4.0, 0.2, 0.0))
# ---- ChatGPT Ground V4 package: front openings and front details supersede the placeholders above
PKG = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "handoff", "orrery_ground_v4", "per_building") + "/"
import csv
TYPE = {"display_window": "display", "roll_up_door": "garage", "office_door": "door", "door": "door", "double_door": "double_door", "window": "window"}
if os.path.isdir(PKG):
    for i in B:
        fr = B[i][6]
        ops = [o for o in ops if not (o[0] == i and o[1] == fr)]
        det = [d_ for d_ in det if d_[0] != i]
        for r in csv.DictReader(open(PKG + i + "/openings.csv")):
            ops.append((i, r["side"], TYPE[r["type"]], float(r["x_left_ft"]), float(r["sill_ft"]), float(r["width_ft"]), float(r["height_ft"])))
        for r in csv.DictReader(open(PKG + i + "/details.csv")):
            t = r["type"]
            if t == "sign":
                det.append((i, fr, "existing sign plate", float(r["x_left_ft"]), float(r["bottom_or_underside_ft"]), float(r["width_ft"]), float(r["height_ft"]), float(r["projection_ft"]), 0.0))
            elif t == "awning_or_canopy":
                kind = "steel canopy" if i in ("T1", "V1") else "awning"
                det.append((i, fr, kind, float(r["x_left_ft"]), float(r["bottom_or_underside_ft"]), float(r["width_ft"]), float(r["height_ft"]), float(r["projection_ft"]), 0.0))
    # town hall: three low steps (Mitchell's choice), 1.5 ft rise over 4.5 ft run, with a smooth ramp collider
    det.append(("T1", "S", "steps", 33.0, 0.0, 14.0, 1.5, 4.5, 0.0))
out = ["# Generated by tools/gen_orrery_extra_buildings.py. Feet. Do not edit by hand.", "extends RefCounted", "", "const BLD := {"]
for i, (n, x, z, w, d, st, fr, wh, roof, top, ridge, shed, wall, acc, rm, frm, gl, style) in B.items():
    out.append('\t"%s": {"name": "%s", "w": %s, "d": %s, "st": %d, "front": "%s", "wh": %s, "roof": "%s", "top": %s, "ridge": "%s", "shed": "%s", "wall": "%s", "accent": "%s", "rmat": "%s", "frame": "%s", "glaze": "%s"},' % (i, n, float(w), float(d), st, fr, float(wh), roof, float(top), ridge, shed, wall, acc, rm, frm, gl))
out.append("}\n\nconst POS := {")
for i, v in B.items():
    out.append('\t"%s": Vector2(%s, %s),' % (i, float(v[1]), float(v[2])))
out.append("}\n\nconst OPENINGS := [")
for o in ops:
    out.append('\t["%s", "%s", "%s", %s, %s, %s, %s],' % (o[0], o[1], o[2], float(o[3]), float(o[4]), float(o[5]), float(o[6])))
out.append("]\n\nconst DETAILS := [")
for d_ in det:
    out.append('\t["%s", "%s", "%s", %s, %s, %s, %s, %s, %s],' % (d_[0], d_[1], d_[2], float(d_[3]), float(d_[4]), float(d_[5]), float(d_[6]), float(d_[7]), float(d_[8])))
out.append("]")
open("scripts/tw_orrery_arch_data_extra.gd", "w").write("\n".join(out) + "\n")
print(len(ops), "openings", len(det), "details")
