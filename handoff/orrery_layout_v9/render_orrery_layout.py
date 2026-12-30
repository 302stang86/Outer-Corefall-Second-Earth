# Orrery Pit layout v9: Mitchell's hand sketch (Dec 29) turned into a map. Sketch pixels -> feet, X east, Z south, origin = crater centre.
import numpy as np, random, math, json, sys
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Circle, Rectangle, Polygon, Ellipse
OUT = sys.argv[1] if len(sys.argv) > 1 else "orrery_pit_layout_v9.png"
S = 5.5; CX, CY = 473.0, 361.0           # feet per sketch pixel; sketch centre of the outer oval
FLOOR = 2100.0; WALL_TOP = 2584.0
def F(x, y): return ((x - CX) * S, (y - CY) * S)
def FP(pts): return [F(*p) for p in pts]
rnd = random.Random(8)

fig = plt.figure(figsize=(22, 22), dpi=110)
ax = fig.add_axes([0.02, 0.02, 0.96, 0.93]); ax.set_aspect("equal")
ax.set_xlim(-2750, 2750); ax.set_ylim(2750, -2750)
ax.set_facecolor("#6f737a")
# ground
ax.add_patch(Circle((0, 0), WALL_TOP, fc="#8b8f97", ec="#555", lw=2))
ax.add_patch(Circle((0, 0), FLOOR, fc="#cdd7a6", ec="black", lw=5))
# faint fields texture
for _ in range(220):
    a = rnd.uniform(0, 2 * math.pi); r = FLOOR * math.sqrt(rnd.uniform(0, 1))
    ax.add_patch(Circle((r * math.cos(a), r * math.sin(a)), rnd.uniform(25, 70), fc="#c3cf98", ec="none", alpha=0.6, zorder=1))
ax.add_patch(Circle((0, 0), 2342, fc="none", ec="#b04040", lw=1.2, ls=(0, (6, 6)), zorder=2))
ax.text(0, -2342 - 30, "thin air starts (2,342 ft)", ha="center", fontsize=9, color="#b04040")

def road(pts, w_ft, col, z=4, ls="-", cap="butt"):
    xs, ys = zip(*FP(pts))
    # linewidth in points: feet -> axes data -> points
    pt = w_ft * (ax.get_window_extent().width / 5500.0) * 72.0 / fig.dpi
    ax.plot(xs, ys, color=col, lw=pt, solid_capstyle=cap, solid_joinstyle="round", zorder=z, ls=ls)
def raw(pts_ft, w_ft, col, z=4, ls="-"):
    xs, ys = zip(*pts_ft)
    pt = w_ft * (ax.get_window_extent().width / 5500.0) * 72.0 / fig.dpi
    ax.plot(xs, ys, color=col, lw=pt, solid_capstyle="round", solid_joinstyle="round", zorder=z, ls=ls)

PAVED, GRAVEL, DIRT = "#6c6c70", "#c9bb98", "#9b7a52"
CITY_C = np.array([532.0, 355.0]); CITY_A, CITY_B = 225.0, 215.0
# city ground
th = np.linspace(0, 2 * math.pi, 400)
poly = [(CITY_C[0] + CITY_A * math.cos(t), CITY_C[1] + CITY_B * math.sin(t)) for t in th]
# NW square corner
sq = [(310, 140), (532, 140)] ; 
city_pts = [p for p in poly if not (p[0] < 532 and p[1] < 355)] 
city = [(310, 140), (532, 140)] + [(CITY_C[0] + CITY_A * math.cos(t), CITY_C[1] + CITY_B * math.sin(t)) for t in np.linspace(-math.pi / 2, math.pi, 300)] + [(310, 355)]
ax.add_patch(Polygon(FP(city), fc="#e6dcc2", ec="none", zorder=2))

# ---------- outer roads (suggested) ----------
RING_R = 327.0 * S
ring = [(RING_R * math.cos(t), RING_R * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 400)]
raw(ring, 16, DIRT, z=3)                                        # outer ring track (dirt)
road([(300, 313), (250, 360), (240, 450), (240, 555)], 22, GRAVEL, 3)   # mine road
road([(300, 313), (230, 330), (168, 352)], 22, GRAVEL, 3)             # west gate road to the ring
road([(756, 352), (800, 352), (835, 352), (870, 350)], 16, DIRT, 3)   # east road (raider encounter beyond the ring)
road([(535, 572), (528, 640), (520, 690)], 22, GRAVEL, 3)             # south gate road to the ring
# ---------- city roads ----------
road([(300, 313), (445, 313)], 40, PAVED, 5)                              # west gate
road([(445, 175), (445, 490)], 40, PAVED, 5)
road([(445, 232), (583, 232), (583, 312)], 40, PAVED, 5)
road([(535, 352), (756, 352)], 40, PAVED, 5)
road([(535, 352), (535, 572)], 40, PAVED, 5)
road([(625, 352), (625, 420)], 40, PAVED, 5)
road([(445, 490), (627, 490)], 40, PAVED, 5)
road([(445, 313), (583, 311), (724, 311), (724, 352)], 40, PAVED, 5)     # NEW: Main Street joins the west and east gate roads
# wall lane (gravel, inside the wall)
wl = [(CITY_C[0] + (CITY_A - 9) * math.cos(t), CITY_C[1] + (CITY_B - 9) * math.sin(t)) for t in np.linspace(math.radians(8), math.radians(82), 40)]
wl2 = [(CITY_C[0] + (CITY_A - 9) * math.cos(t), CITY_C[1] + (CITY_B - 9) * math.sin(t)) for t in np.linspace(math.radians(98), math.radians(178), 40)]
wl3 = [(CITY_C[0] + (CITY_A - 9) * math.cos(t), CITY_C[1] + (CITY_B - 9) * math.sin(t)) for t in np.linspace(math.radians(-88), math.radians(-8), 40)]
for w in (wl, wl2, wl3): road(w, 12, GRAVEL, 4)
road([(319, 150), (319, 292)], 12, GRAVEL, 4); road([(320, 146), (528, 146)], 12, GRAVEL, 4)
# gravel alleys behind blocks
road([(534, 200), (534, 232)], 14, GRAVEL, 4); road([(527, 245), (527, 300)], 14, GRAVEL, 4)
road([(690, 311), (690, 232)], 14, GRAVEL, 4); road([(536, 410), (536, 480)], 14, GRAVEL, 4)
# central square (plaza)
ax.add_patch(Circle(F(583, 311), 17 * S, fc="#a9a9ad", ec="#555", lw=1.5, zorder=6))
ax.text(*F(583, 311), "square", ha="center", va="center", fontsize=8, zorder=7)

# ---------- named areas ----------
def rect(x0, y0, x1, y1, fc, ec, lw=2.5, z=5, label=None, fs=10, tc="black", ls="-", alpha=1.0):
    (a, b), (c, d) = F(x0, y0), F(x1, y1)
    ax.add_patch(Rectangle((a, b), c - a, d - b, fc=fc, ec=ec, lw=lw, zorder=z, ls=ls, alpha=alpha))
    if label: ax.text((a + c) / 2, (b + d) / 2, label, ha="center", va="center", fontsize=fs, color=tc, zorder=z + 3)
# farm with furrows
rect(338, 205, 424, 278, "#7cc16f", "#1c9a3c", 3, 5)
for i in range(1, 6): ax.plot(*zip(F(340, 205 + i * 12), F(422, 205 + i * 12)), color="#5aa44f", lw=1.2, zorder=6)
ax.text(*F(381, 232), "FARM\n(crops)", ha="center", va="center", fontsize=11, zorder=9, weight="bold", color="#16451f")
# cemetery with lanes
rect(348, 340, 424, 438, "#9fb0e0", "#3a45c8", 3, 5)
road([(392, 341), (392, 437)], 12, GRAVEL, 6); road([(350, 400), (422, 400)], 10, GRAVEL, 6)
for gx in range(354, 420, 12):
    for gy in range(348, 434, 14):
        if abs(gx - 392) > 9 and abs(gy - 400) > 8 and not (353 < gx + 5 and gx < 373 and 391 < gy + 3 and gy < 421):
            ax.add_patch(Rectangle(F(gx, gy), 2.2 * S * 0.55, 3 * S * 0.55, fc="#6d77aa", ec="none", zorder=7))
ax.text(*F(386, 351), "CEMETERY", ha="center", fontsize=11, weight="bold", color="#1d2466", zorder=9)
rect(353, 391, 371, 421, "#c18a5b", "#7a4a25", 2, 8, "chapel", 7)
rect(342, 282, 384, 304, "#c18a5b", "#7a4a25", 2, 8, "FARM STORE\nquad for sale", 6)
ax.add_patch(Rectangle(F(386, 286), 9, 14, fc="#444", ec="none", zorder=9))
# station
rect(543, 503, 628, 537, "#a0a0a5", "#404040", 3, 5, "SHIP & SHUTTLE STATION\n(landing pad + shuttle stop)", 8)
# mine
ax.add_patch(Circle(F(235, 590), 38 * S, fc="#c97a7a", ec="#8b0020", lw=3.5, zorder=5))
ax.text(*F(235, 590), "ABANDONED\nMINE", ha="center", va="center", fontsize=11, weight="bold", color="#4a0010", zorder=9)
rect(430, 500, 520, 531, "#d9a0a0", "#8b0020", 3, 5, "mine depot?", 8)
# ---------- city blocks ----------
BR, BE = "#cfa27a", "#7a4a25"
blocks = [
 ("farm gate house", 318, 150, 360, 183), ("Clinic", 455, 178, 520, 220), ("Verdant office", 531, 181, 626, 219),
 ("Houses", 455, 242, 525, 300), ("Houses", 538, 242, 574, 300), ("MARKET\n(food, medical)", 592, 238, 694, 302),
 ("WEAPONS SHOP", 540, 318, 624, 344), ("PAWN SHOP", 631, 318, 719, 344), ("Inn", 453, 320, 528, 395),
 ("Diner", 540, 365, 616, 398), ("JAKE'S REPAIRS\n(Owen)", 632, 364, 684, 400), ("Houses", 455, 405, 530, 478),
 ("REFINERY\n(Mellissa)", 541, 411, 613, 481), ("Houses", 637, 413, 683, 485),
 ("gate", 315, 320, 331, 338), ("gate", 725, 358, 743, 376), ("gate", 498, 543, 520, 559)]
for name, x0, y0, x1, y1 in blocks:
    rect(x0, y0, x1, y1, BR, BE, 2, 7, None)
    ax.text(*F((x0 + x1) / 2, (y0 + y1) / 2), name, ha="center", va="center", fontsize=7 if name != "gate" else 5.5, zorder=12, weight="bold" if name.isupper() or "(" in name else "normal")
# filler houses inside the house blocks (40 x 30 ft)
def houses_in(x0, y0, x1, y1, n):
    (a, b), (c, d) = F(x0 + 3, y0 + 3), F(x1 - 3, y1 - 3)
    for _ in range(n):
        for _try in range(30):
            hx = rnd.uniform(a, c - 45); hy = rnd.uniform(b, d - 35)
            ax.add_patch(Rectangle((hx, hy), 40, 30, fc="#b5763f", ec="#5b3317", lw=0.8, zorder=9)); break
for blk in [(455, 242, 525, 300, 5), (538, 242, 574, 300, 3), (455, 405, 530, 478, 6), (637, 413, 683, 485, 4)]: houses_in(*blk[:4], blk[4])
# ---------- city wall ----------
def wall(pts, w=7): 
    xs, ys = zip(*FP(pts)); ax.plot(xs, ys, color="black", lw=w, zorder=11, solid_capstyle="butt")
wall([(310, 296), (310, 140), (532, 140)])
def arc(t0, t1): return [(CITY_C[0] + CITY_A * math.cos(t), CITY_C[1] + CITY_B * math.sin(t)) for t in np.linspace(math.radians(t0), math.radians(t1), 120)]
wall(arc(270, 356)); wall(arc(4, 84)); wall(arc(96, 185))
for lbl, p in (("WEST GATE", (300, 300)), ("EAST GATE", (780, 372)), ("SOUTH GATE", (560, 580))):
    ax.text(*F(*p), lbl, ha="center", fontsize=8, weight="bold", zorder=13, color="#222")
# ---------- outside: houses, farms, landmarks ----------
roads_out = [[(RING_R * math.cos(t) / S + CX, RING_R * math.sin(t) / S + CY) for t in np.linspace(0, 2 * math.pi, 200)],
             [(300, 313), (250, 360), (240, 450), (240, 555)], [(756, 352), (870, 350)], [(535, 572), (520, 690)], [(300, 313), (168, 352)]]
def nearest(px, py):
    best = (1e9, None)
    for pl in roads_out:
        for (x0, y0), (x1, y1) in zip(pl[:-1], pl[1:]):
            dx, dy = x1 - x0, y1 - y0; L = dx * dx + dy * dy
            t = 0 if L == 0 else max(0, min(1, ((px - x0) * dx + (py - y0) * dy) / L))
            qx, qy = x0 + t * dx, y0 + t * dy; d = (px - qx) ** 2 + (py - qy) ** 2
            if d < best[0]: best = (d, (qx, qy))
    return best[1]
out_houses = {
 "North-east homesteads": [(665, 98), (702, 126), (727, 152)],
 "East homesteads": [(812, 300), (822, 402), (792, 460)],
 "South homesteads": [(585, 648), (610, 620), (440, 640)],
 "Miners' row": [(292, 558), (302, 598), (190, 555), (262, 518)],
 "North-west farms": [(140, 262), (150, 302), (190, 170)],
 "Lone cabins": [(110, 382), (420, 60), (140, 480)],
}
n_out = 0
for grp, pts in out_houses.items():
    for (px, py) in pts:
        q = nearest(px, py); ax.plot(*zip(F(px, py), F(*q)), color=DIRT if grp != "Miners' row" else GRAVEL, lw=2.2, zorder=3)
        hx, hy = F(px, py); ax.add_patch(Rectangle((hx - 30, hy - 22), 60, 44, fc="#b5763f", ec="#5b3317", lw=1.2, zorder=9)); n_out += 1
    cx = np.mean([F(*p)[0] for p in pts]); cy = np.mean([F(*p)[1] for p in pts])
    ax.text(cx, cy + (150 if grp.startswith("East") else -95), grp, ha="center", fontsize=8, style="italic", zorder=10, color="#3a2a14")
# farm plots near the north-west farms and research plot
rect(172, 198, 218, 232, "#7cc16f", "#1c9a3c", 2, 5, "RESEARCH\nPLOT", 7)
for k, (a, b) in enumerate([(120, 215), (120, 238), (232, 262), (95, 330), (205, 300)]):
    rect(a, b, a + 28, b + 16, "#9ccf86", "#5aa44f", 1, 4)
# sample fields (search area)
rect(585, 560, 695, 625, "#b8c88f", "#6b8a3a", 2, 4, "SAMPLE FIELDS\n(search area)", 8, ls=(0, (4, 3)))
# orrery rings (decoration)
rings = [(-1250, -100), (-300, -1500), (800, -1300), (-500, 1500), (1350, 950)]
for (rx, rz) in rings:
    for r, lw in ((55, 4), (38, 3), (21, 3)): ax.add_patch(Circle((rx, rz), r, fc="none", ec="#e9edf3", lw=lw, zorder=8))
    ax.add_patch(Circle((rx, rz), 55, fc="none", ec="#7b8794", lw=1, zorder=7)); ax.text(rx, rz + 85, "orrery ring", ha="center", fontsize=7, zorder=9)
# patrol post, pump, first raider encounter
rect(762, 322, 778, 338, "#c18a5b", "#7a4a25", 2, 9)
ax.text(*F(783, 312), "Verdant patrol post", fontsize=7, zorder=12)
ax.add_patch(Circle(F(430, 246), 9 * S, fc="#4aa3d6", ec="#14507a", lw=1.5, zorder=9)); ax.text(*F(430, 258), "pump", fontsize=7, ha="center", zorder=12)
ax.add_patch(Circle(F(840, 352), 26, fc="#ff7b7b", ec="#8b0020", lw=2, zorder=9)); ax.text(*F(840, 335), "first raider\nencounter", fontsize=7, ha="center", va="bottom", zorder=12)
# ---------- legend, scale, compass, title ----------
from matplotlib.lines import Line2D
leg = [Line2D([0], [0], color=PAVED, lw=8, label="paved road (city streets)"), Line2D([0], [0], color=GRAVEL, lw=6, label="gravel path"),
       Line2D([0], [0], color=DIRT, lw=5, label="dirt track / lane"), Line2D([0], [0], color="black", lw=5, label="city wall (3 gates)"),
       Rectangle((0, 0), 1, 1, fc="#cfa27a", ec=BE, label="shop / house / block"), Rectangle((0, 0), 1, 1, fc="#b5763f", ec="#5b3317", label="small house"),
       Rectangle((0, 0), 1, 1, fc="#7cc16f", ec="#1c9a3c", label="farm / field"), Rectangle((0, 0), 1, 1, fc="#9fb0e0", ec="#3a45c8", label="cemetery")]
ax.legend(handles=leg, loc="lower left", fontsize=12, framealpha=0.95, bbox_to_anchor=(0.005, 0.005))
ax.plot([1600, 2600], [2600, 2600], color="black", lw=4, zorder=20); ax.text(2100, 2560, "1,000 ft", ha="center", fontsize=12, zorder=20)
ax.annotate("N", xy=(2550, -2350), xytext=(2550, -2150), ha="center", fontsize=18, weight="bold", arrowprops=dict(arrowstyle="-|>", lw=3), zorder=20)
fig.suptitle("Orrery Pit (second crater): layout v9, from Mitchell's sketch. Origin = crater centre, X east, Z south. Floor radius 2,100 ft.", fontsize=17, y=0.985)
fig.savefig(OUT, dpi=110, facecolor="white")
# ---------- data table ----------
def ft(x, y): a, b = F(x, y); return round(a), round(b)
data = {"scale_ft_per_sketch_px": S, "city_centre_ft": ft(*CITY_C), "city_radius_ft": [round(CITY_A * S), round(CITY_B * S)], "outside_houses": n_out,
        "farm_ft": [ft(338, 205), ft(424, 278)], "cemetery_ft": [ft(348, 340), ft(424, 438)], "station_ft": [ft(543, 503), ft(628, 537)],
        "mine_centre_ft": ft(235, 590), "mine_radius_ft": round(38 * S), "ring_road_radius_ft": round(RING_R), "rings_ft": rings,
        "gates_ft": {"west": ft(310, 315), "east": ft(758, 352), "south": ft(533, 572)}}
json.dump(data, open(OUT.replace(".png", ".json"), "w"), indent=1); print(json.dumps(data))
