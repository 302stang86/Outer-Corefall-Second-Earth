import numpy as np
from lib import *

def _ruin_wall(name, seed, length=5.0, height=2.0, thick=0.3):
    """Broken brick wall with plaster patches, jagged top, a rubble apron. Long axis X, base on y=0, centred in X and Z."""
    m = Model(name, seed); rng = m.rng
    ncol = int(length / 0.25)
    cw = length / ncol
    # concrete footing
    m.box("concrete", (length + 0.1, 0.12, thick + 0.1), (0, 0.06, 0), tile=1.0)
    # brick columns with a jagged, stepped top (a few holes where bricks were kicked out low down)
    prof = []
    h = height * 0.85
    for i in range(ncol):
        h += rng.normal(0, 0.16)
        h = float(np.clip(h, height * 0.38, height))
        if i in (ncol // 3, ncol // 3 + 1) and seed % 2 == 0: h = height * 0.34
        prof.append(h)
    for i, hh in enumerate(prof):
        x = -length/2 + cw*(i + 0.5)
        # stepped top inside the column: a full block and a smaller broken block
        m.box("brick", (cw - 0.004, hh - 0.12, thick), (x, 0.12 + (hh - 0.12)/2, 0), tile=0.9)
        if rng.random() < 0.5:
            m.box("brick", (cw*0.55, 0.12 + rng.random()*0.1, thick*0.8), (x + rng.normal(0, 0.03), hh + 0.05, 0), (0, rng.normal(0, 0.2), rng.normal(0, 0.15)), tile=0.9)
        if rng.random() < 0.18:                                                           # exposed rebar
            m.cyl("steel_dark", (x, hh, 0.02), (x + 0.04, hh + 0.35 + rng.random()*0.2, 0.05), 0.01, 0.01, 5, False)
    # plaster skin on one face in patches
    for k in range(9):
        px = -length/2 + 0.3 + rng.random()*(length - 0.6)
        pw = 0.25 + rng.random()*0.45
        ph = prof[min(int((px + length/2) / cw), ncol-1)] * (0.25 + rng.random()*0.35)
        y0 = 0.12 + rng.random()*0.25
        m.box("plaster_in", (pw, ph, 0.016), (px, y0 + ph/2, thick/2 + 0.009), (0, 0, rng.normal(0, 0.05)), tile=0.9)
    # soot above a dark patch
    m.box("hull_sooty", (0.7, 0.6, 0.012), (length*0.2, 0.9, -thick/2 - 0.007))
    # rubble apron both sides
    for k in range(26):
        side = rng.choice([-1, 1])
        x = rng.uniform(-length/2, length/2); z = side * (thick/2 + 0.08 + rng.random()*0.55)
        sz = rng.uniform(0.08, 0.26)
        m.box("brick" if rng.random() < 0.7 else "concrete", (sz*1.4, sz*0.8, sz), (x, sz*0.38, z), (rng.normal(0, .2), rng.random()*3, rng.normal(0, .2)), tile=0.5)
    return m

def ruin_wall_a(): return _ruin_wall("tw_ruin_wall_a", 21)
def ruin_wall_b(): return _ruin_wall("tw_ruin_wall_b", 22)

def bed():
    m = Model("tw_bed", 23)
    # still made: steel frame, slat base, mattress, folded blanket, pillow, a small toy bear (Examine text is in the game)
    L, W = 1.9, 0.9
    for sx in (-1, 1):
        m.box("steel_dark", (0.05, 0.3, L), (sx*W/2, 0.27, 0))                              # side rails
        for sz in (-1, 1):
            m.cyl("steel_dark", (sx*W/2, 0.0, sz*(L/2-0.03)), (sx*W/2, 0.28, sz*(L/2-0.03)), 0.025, 0.025, 8)
    for sz, hh in ((-1, 0.75), (1, 0.55)):                                                # headboard (west end) and footboard
        m.box("steel_dark", (W + 0.05, 0.05, 0.05), (0, 0.15 + hh*0.5 + 0.1, sz*(L/2-0.03)))
        m.box("metal_gray", (W, hh - 0.2, 0.03), (0, 0.45 + (hh-0.2)/2 - 0.1, sz*(L/2-0.03)))
        for sx in (-1, 1):
            m.cyl("steel_dark", (sx*W/2, 0.25, sz*(L/2-0.03)), (sx*W/2, 0.25 + hh, sz*(L/2-0.03)), 0.025, 0.025, 8)
    for i in range(9):                                                                   # slats
        m.box("wood_brown", (W - 0.06, 0.02, 0.08), (0, 0.3, -L/2 + 0.2 + i * 0.19), tile=0.5)
    m.box("fabric_a", (W - 0.05, 0.16, L - 0.1), (0, 0.4, 0), taper=(0.97, 0.98), tile=0.8)       # mattress
    m.box("fabric_b", (W - 0.08, 0.04, 1.2), (0, 0.5, 0.25), (0, 0, 0), tile=0.8)                 # blanket
    m.box("fabric_b", (W - 0.08, 0.02, 0.2), (0, 0.52, -0.37), tile=0.8)                         # fold
    m.sphere("plastic_white", 0.15, (0, 0.57, -L/2 + 0.28), (1.7, 0.45, 1.0), seg=12)                 # pillow
    # toy bear on the pillow
    t = np.array([0.0, 0.63, -L/2 + 0.28])
    m.sphere("toy_red", 0.07, t + (0, 0.04, 0), (1, 1, 0.9), seg=10)
    m.sphere("toy_red", 0.055, t + (0, 0.12, 0.02), seg=10)
    for sx in (-1, 1):
        m.sphere("toy_red", 0.022, t + (sx*0.04, 0.17, 0.0), seg=8)
        m.cyl("toy_red", t + (sx*0.06, 0.05, 0.03), t + (sx*0.12, 0.04, 0.08), 0.02, 0.018, 6)
    return m

def dinner_table():
    m = Model("tw_dinner_table", 24)
    TW, TD, TH = 1.8, 1.0, 0.75
    m.box("wood_brown", (TW, 0.05, TD), (0, TH, 0), tile=0.9)
    m.box("wood_dark", (TW - 0.1, 0.07, TD - 0.1), (0, TH - 0.06, 0), tile=0.9)                 # apron
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.box("wood_dark", (0.07, TH - 0.03, 0.07), (sx*(TW/2 - 0.1), (TH-0.03)/2, sz*(TD/2 - 0.1)), taper=(0.7, 0.7))
    # cloth runner and four plates, cups, a candle stub, a bowl
    m.box("fabric_a", (TW - 0.5, 0.008, 0.38), (0, TH + 0.03, 0), tile=0.5)
    for (x, z) in ((-0.4, -0.3), (-0.4, 0.3), (0.4, -0.3), (0.4, 0.3)):
        m.lathe("ceramic", [(0.001, 0.0), (0.09, 0.0), (0.115, 0.018), (0.135, 0.022)], 18, (x, TH + 0.03, z))
        m.lathe("ceramic", [(0.07, 0.005), (0.075, 0.04), (0.09, 0.05)], 14, (x + 0.2*np.sign(x)*0, TH + 0.03, z + (0.16 if z < 0 else -0.16)) )
        m.box("chrome", (0.015, 0.004, 0.16), (x + 0.15, TH + 0.032, z), tile=0.5)
    m.lathe("ceramic", [(0.001, 0.0), (0.1, 0.0), (0.12, 0.07), (0.115, 0.09)], 16, (0.0, TH + 0.03, 0.0))
    m.cyl("plastic_white", (0.0, TH+0.03, -0.2), (0.0, TH+0.12, -0.2), 0.022, 0.02, 8)
    # chairs: two upright, one knocked over (the old box on the floor)
    def chair(pos, yaw, fallen=False):
        sub = Model("c", 1)
        sub.box("wood_brown", (0.42, 0.04, 0.42), (0, 0.45, 0), tile=0.5)
        for sx in (-1, 1):
            for sz in (-1, 1):
                sub.box("wood_dark", (0.04, 0.45, 0.04), (sx*0.18, 0.225, sz*0.18))
        for sx in (-1, 1):
            sub.box("wood_dark", (0.04, 0.45, 0.04), (sx*0.18, 0.68, -0.19))
        sub.box("wood_brown", (0.4, 0.14, 0.03), (0, 0.78, -0.19), tile=0.5)
        sub.box("wood_brown", (0.4, 0.1, 0.03), (0, 0.6, -0.19), tile=0.5)
        rot = (0, yaw, 0) if not fallen else (0, yaw, 1.45)
        for mat, (Vs, Fs, Ns, UVs) in sub.parts.items():
            m._add(mat, np.vstack(Vs), np.vstack(Fs), np.vstack(Ns), np.vstack(UVs), pos, rot)
    chair((-0.55, 0.0, 0.82), np.pi, False)
    chair((0.5, 0.0, -0.82), 0.0, False)
    chair((1.45, 0.22, 0.6), 0.4, True)
    return m

def fallen_door():
    m = Model("tw_fallen_door", 25)
    W, H, T = 0.95, 2.05, 0.045
    # panel door lying on the ground (face up), frame stub still attached on the hinge side
    m.box("paint_blue", (W, T, H), (0, T/2 + 0.03, 0), tile=0.9)                              # skin
    for (x, z, w, h) in ((0, -0.7, W - 0.3, 0.55), (0, 0.15, W - 0.3, 0.8), (0, 0.78, W - 0.3, 0.3)):
        m.box("paint_blue", (w, 0.01, h), (x, T + 0.034, z), tile=0.5)                           # raised panels
    for sx in (-1, 1):
        m.box("wood_dark", (0.07, T + 0.02, H), (sx*(W/2 - 0.035), T/2 + 0.03, 0))
    m.cyl("steel_dark", (0.3, T + 0.03, 0.05), (0.3, T + 0.07, 0.05), 0.028, 0.02, 10)         # knob
    m.box("steel_dark", (0.05, 0.02, 0.18), (0.3, T + 0.04, 0.05))
    for z in (-0.7, 0.7):
        m.box("steel_dark", (0.04, 0.02, 0.12), (-W/2 + 0.02, T + 0.04, z))                       # hinge leaves
    # splintered jamb where the lock was kicked out
    m.box("wood_gray", (0.05, 0.08, 0.5), (W/2 + 0.02, 0.07, 0.05), (0, 0, 0.5))
    for i in range(5):
        m.box("wood_gray", (0.02, 0.03, 0.25 + 0.05*i), (W/2 + 0.05 + 0.03*i, 0.04, 0.0 + 0.08*(i-2)), (0, 0.25*(i-2), 0))
    return m

def pax_seat():
    m = Model("tw_pax_seat", 26)
    # ripped-out passenger seat: tube frame, two cushions, headrest, torn belts, bent mounting feet
    for sx in (-1, 1):
        m.tube("steel_dark", [(sx*0.28, 0.0, -0.22), (sx*0.28, 0.22, -0.22), (sx*0.28, 0.25, 0.2), (sx*0.28, 0.05, 0.26)], 0.016, 0.016, 8)
        m.tube("steel_dark", [(sx*0.28, 0.25, -0.2), (sx*0.28, 0.6, -0.34), (sx*0.28, 0.98, -0.4)], 0.016, 0.014, 8)
    m.box("steel_dark", (0.56, 0.02, 0.02), (0, 0.18, -0.22)); m.box("steel_dark", (0.56, 0.02, 0.02), (0, 0.22, 0.2))
    m.box("fabric_b", (0.52, 0.09, 0.5), (0, 0.3, 0.0), taper=(0.96, 0.94), tile=0.5)             # seat cushion
    m.box("fabric_b", (0.52, 0.55, 0.1), (0, 0.62, -0.3), (-0.3, 0, 0), taper=(0.96, 0.9), tile=0.5)   # back cushion
    m.box("fabric_b", (0.3, 0.2, 0.1), (0, 1.0, -0.42), (-0.3, 0, 0), taper=(0.9, 0.9), tile=0.5)      # headrest
    for sx in (-1, 1):                                                                   # arm rests
        m.box("steel_dark", (0.05, 0.04, 0.4), (sx*0.31, 0.46, -0.05))
    # torn lap belt hanging, and the broken feet pointing up
    m.box("tarp", (0.05, 0.01, 0.45), (-0.2, 0.28, 0.32), (0.1, 0, 0.3), tile=0.5)
    m.box("tarp", (0.05, 0.01, 0.35), (0.2, 0.26, 0.28), (0.5, 0, -0.2), tile=0.5)
    m.box("chrome", (0.06, 0.03, 0.05), (-0.2, 0.28, 0.55)); 
    for sx in (-1, 1):
        for z in (-0.22, 0.26):
            m.cyl("steel_dark", (sx*0.28, 0.02, z), (sx*0.28 + 0.03, -0.0, z + 0.1), 0.02, 0.02, 6)
    return m

def covered_body():
    m = Model("tw_covered_body", 27)
    rng = m.rng
    # a tarp pulled over a still form (kept brief and respectful): lumps for head, shoulders, hips, legs, feet
    lumps = [((-0.78, 0.0), 0.13, 0.13, 0.11), ((-0.5, 0.0), 0.3, 0.17, 0.09), ((-0.15, 0.0), 0.24, 0.17, 0.08), ((0.25, -0.07), 0.3, 0.1, 0.075), ((0.25, 0.08), 0.3, 0.1, 0.075), ((0.72, -0.07), 0.18, 0.08, 0.05), ((0.72, 0.07), 0.18, 0.08, 0.05)]
    def hf(x, z):
        h = 0.0
        for (cx, cz), rx, rz, hh in lumps:
            d = ((x - cx) / rx) ** 2 + ((z - cz) / rz) ** 2
            h = max(h, hh * max(0.0, 1.0 - d) ** 0.6)
        return h
    L, Wd = 2.0, 0.9
    def fn(u, v):
        x = -L/2 + L*u; z = -Wd/2 + Wd*v
        edge = min(u, 1-u, v, 1-v)
        fall = np.clip(edge / 0.12, 0, 1)
        h = hf(x, z) * 1.0
        # wavy folds near the edge and small wrinkles
        h += (0.012*np.sin(x*9 + z*5) + 0.008*np.sin(z*14 - x*3)) * fall
        return (x, 0.006 + h * fall + 0.01 * (1-fall)*0, z)
    m.grid("tarp", 28, 12, fn, tile=0.8, double=True)
    # weights at the corners
    for (x, z) in ((-0.95, -0.4), (0.95, -0.42), (-0.9, 0.4), (0.92, 0.38)):
        s = 0.07 + rng.random()*0.04
        m.box("concrete", (s*1.6, s, s*1.2), (x, s*0.4, z), (0, rng.random()*3, 0.1), tile=0.4)
    return m

def cache():
    m = Model("tw_cache", 28)
    # hidden stash: half-buried crate under a scrap of tarp, a tied sack beside it, stones and a bit of cloth
    m.box("MI_Props_Crates", (0.52, 0.26, 0.38), (0.05, 0.13, 0.0), (0, 0.15, 0), tile=0.5)
    for z in (-0.12, 0.12):
        m.box("wood_dark", (0.54, 0.03, 0.04), (0.05, 0.27, z), (0, 0.15, 0))
    m.box("tarp", (0.7, 0.012, 0.5), (0.0, 0.3, 0.02), (0.15, 0.2, -0.12), tile=0.6)
    # sack: squashed ellipsoid with tied neck
    m.sphere("fabric_a", 0.17, (-0.42, 0.16, 0.12), (1.0, 0.95, 0.85), seg=12)
    m.cyl("fabric_a", (-0.42, 0.3, 0.12), (-0.42, 0.4, 0.12), 0.05, 0.03, 8)
    m.torus("steel_dark", 0.04, 0.008, (-0.42, 0.33, 0.12), (0, 0, 0), 10, 5)
    for i in range(6):
        a = i * 1.4
        s = 0.05 + 0.03 * ((i * 7) % 4) / 3
        m.box("concrete", (s*1.5, s, s*1.2), (np.cos(a)*0.4 + 0.1, s*0.4, np.sin(a)*0.36), (0.1, a, 0.1), tile=0.4)
    return m

def door_jamb():
    m = Model("tw_door_jamb", 29)
    # what is left of a kicked-in door frame: 2.0 m jamb, splintered at the lock side, hinge leaves, a strip of trim
    m.box("wood_gray", (0.14, 2.0, 0.14), (0, 1.0, 0), (0, 0, 0.0), tile=0.8)
    m.box("wood_gray", (0.05, 1.9, 0.05), (0.07, 1.0, 0.05), tile=0.6)
    for z, hh in ((0.0, 0.6), (0.05, 0.4), (-0.05, 0.3)):
        m.box("wood_gray", (0.04, hh, 0.03), (0.08, 1.9 - hh/2 + 0.12, z), (0.1, 0, 0.35), tile=0.4)
    for y in (0.3, 1.0, 1.7):
        m.box("steel_dark", (0.03, 0.18, 0.1), (-0.085, y, 0.0))
        m.cyl("steel_dark", (-0.1, y - 0.09, 0.0), (-0.1, y + 0.09, 0.0), 0.02, 0.02, 8)
    m.box("plaster_in", (0.03, 1.8, 0.2), (0.0, 0.95, -0.12), tile=0.9)
    m.box("concrete", (0.3, 0.06, 0.3), (0, 0.03, 0), tile=0.5)
    return m

ALL = [ruin_wall_a, ruin_wall_b, door_jamb, bed, dinner_table, fallen_door, pax_seat, covered_body, cache]
