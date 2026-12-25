import numpy as np
from lib import *

def dead_crop():
    m = Model("tw_dead_crop", 31)
    # one dried stalk about 0.6 m tall with three drooping leaf blades (instanced across the field)
    m.tube("straw", [(0, 0, 0), (0.012, 0.22, 0.01), (0.03, 0.42, 0.0), (0.07, 0.58, -0.01)], 0.012, 0.006, 4, 0.3, cap_end=True)
    rng = m.rng
    for k in range(3):
        a = k * 2.1 + 0.4
        d = np.array([np.cos(a), 0, np.sin(a)]); side = np.array([-d[2], 0, d[0]])
        y0 = 0.18 + 0.12 * k
        def fn(u, v, d=d, side=side, y0=y0):
            L = 0.34 + 0.02 * k
            w = 0.024 * np.sin(np.pi * (0.15 + 0.85 * (1 - v))) * (1 - 0.3 * v) * (u * 2 - 1)
            t = v * L
            p = np.array([0.015, y0, 0.0]) + d * t + np.array([0, 0.09 * np.sin(v * 2.0) - 0.18 * v * v, 0]) + side * w
            return tuple(p)
        m.grid("straw", 1, 3, fn, tile=0.3, double=True)
    return m

def plot():
    m = Model("tw_plot", 32)
    # tilled bed 1.4 x 1.4 m: low edge boards, raked mound rows
    S = 1.4
    for sx in (-1, 1):
        m.box("steel_dark", (0.04, 0.1, S), (sx * (S/2 - 0.02), 0.05, 0), tile=0.5)
        m.box("steel_dark", (S - 0.08, 0.1, 0.04), (0, 0.05, sx * (S/2 - 0.02)), tile=0.5)
    def fn(u, v):
        x = -S/2 + 0.06 + (S - 0.12) * u; z = -S/2 + 0.06 + (S - 0.12) * v
        y = 0.07 + 0.035 * np.sin(x * 17.0) + 0.012 * np.sin(z * 11 + x * 3)
        return (x, y, z)
    m.grid("soil", 24, 16, fn, tile=1.0)
    for sx in (-1, 1):
        for sz in (-1, 1):
            m.cyl("steel_dark", (sx*(S/2-0.02), 0, sz*(S/2-0.02)), (sx*(S/2-0.02), 0.14, sz*(S/2-0.02)), 0.025, 0.025, 6)
    return m

def pen_rail(length, name):
    m = Model(name, 33)
    # pipe-and-rail panel, 1.2 m high, long axis X, centred; posts at the ends
    H = 1.2
    for sx in (-1, 1):
        m.cyl("steel_dark", (sx*(length/2 - 0.04), 0, 0), (sx*(length/2 - 0.04), H, 0), 0.035, 0.032, 8)
        m.sphere("steel_dark", 0.04, (sx*(length/2 - 0.04), H + 0.01, 0), seg=8)
    for h in (0.32, 0.72, 1.12):
        m.cyl("metal_gray", (-length/2 + 0.04, h, 0), (length/2 - 0.04, h, 0), 0.02, 0.02, 8)
    # wire mesh: vertical stays and a diagonal brace
    n = max(3, int(length / 0.22))
    for i in range(1, n):
        x = -length/2 + length * i / n
        m.cyl("steel_dark", (x, 0.04, 0), (x, 1.1, 0), 0.008, 0.008, 4, False)
    m.cyl("metal_gray", (-length/2 + 0.04, 0.34, 0), (length/2 - 0.04, 1.1, 0), 0.014, 0.014, 6)
    return m
def pen_rail_h(): return pen_rail(1.016, "tw_pen_rail_h")
def pen_rail_v(): return pen_rail(1.386, "tw_pen_rail_v")

def hand_pump():
    m = Model("tw_hand_pump", 34)
    # concrete pad with drain, cast-iron body, spout, long handle with counterweight, bucket and drip stones
    m.box("concrete", (0.95, 0.12, 0.95), (0, 0.06, 0), taper=(0.92, 0.92), tile=0.9)
    m.box("concrete", (0.5, 0.05, 0.5), (0, 0.145, 0), taper=(0.9, 0.9))
    m.lathe("steel_dark", [(0.001, 0.0), (0.13, 0.0), (0.13, 0.05), (0.09, 0.09), (0.085, 0.12), (0.075, 0.35), (0.085, 0.4),
                           (0.085, 0.9), (0.1, 0.94), (0.095, 1.05), (0.11, 1.1), (0.0001, 1.12)], 14, (0, 0.17, 0))
    m.lathe("metal_rust", [(0.001, 1.0), (0.17, 1.02), (0.19, 1.18), (0.17, 1.28), (0.13, 1.3), (0.001, 1.31)], 14, (0, 0.17, 0), scale=(1, 0.8, 1))   # head
    # spout
    m.tube("steel_dark", [(0.06, 1.0, 0.0), (0.2, 1.0, 0.0), (0.33, 0.97, 0.0), (0.4, 0.93, 0.0)], 0.05, 0.035, 10)
    m.cyl("metal_rust", (0.39, 1.1 - 0.17, 0.0), (0.45, 1.1 - 0.17, 0.0), 0.058, 0.05, 10)
    # handle pivot lugs and lever
    for z in (-0.07, 0.07):
        m.box("steel_dark", (0.1, 0.12, 0.03), (-0.1, 1.44, z))
    m.cyl("steel_dark", (-0.1, 1.44, -0.1), (-0.1, 1.44, 0.1), 0.02, 0.02, 8)
    ang = 0.5
    p0 = np.array([-0.1, 1.44, 0.0]); dirv = np.array([np.cos(ang), np.sin(ang), 0]) * 0
    m.tube("steel_dark", [p0 + (-0.35, 0.18, 0), p0, p0 + (0.55, -0.12, 0), p0 + (0.85, -0.28, 0), p0 + (1.0, -0.4, 0)], 0.022, 0.016, 8)
    m.sphere("steel_dark", 0.07, p0 + (-0.4, 0.2, 0), seg=10)                              # counterweight
    m.cyl("wood_dark", p0 + (0.78, -0.25, 0), p0 + (1.05, -0.43, 0), 0.03, 0.028, 8)           # grip
    # bucket and stones
    m.lathe("metal_gray", [(0.001, 0.0), (0.11, 0.0), (0.145, 0.26), (0.15, 0.27)], 14, (0.1, 0.17, 0.33))
    m.torus("steel_dark", 0.15, 0.01, (0.1, 0.44, 0.33), (0, 0, 0), 14, 5)
    m.tube("steel_dark", [(-0.05, 0.44, 0.33), (0.1, 0.65, 0.33), (0.25, 0.44, 0.33)], 0.006, 0.006, 5, cap_end=False)
    for i in range(5):
        a = i * 1.3
        m.box("concrete", (0.12, 0.07, 0.1), (0.55 + np.cos(a)*0.15, 0.04, 0.1 + np.sin(a)*0.35), (0, a, 0.1), tile=0.3)
    return m

def _wheel(m, pos, r=0.34, w=0.22, flat=0.08):
    x, y, z = pos
    m.lathe("rubber", [(r*0.62, -w/2), (r*0.92, -w/2 + 0.01), (r, -w*0.35), (r, w*0.35), (r*0.92, w/2 - 0.01), (r*0.62, w/2)], 20, (x, y - flat, z), (0, 0, np.pi/2), scale=(1, 1, 1))
    m.cyl("metal_rust", (x - w*0.45*np.sign(x), y - flat, z), (x + w*0.1*np.sign(x), y - flat, z), r*0.62, r*0.62, 14)
    m.cyl("steel_dark", (x - w*0.5*np.sign(x), y - flat, z), (x - w*0.35*np.sign(x), y - flat, z), r*0.2, r*0.2, 8)

def old_truck():
    m = Model("tw_old_truck", 35)
    # generic rusted pickup: 5.0 m long (front +z), 1.9 m wide, flat tyres, glass long gone, driver door hanging open
    W = 1.85
    m.box("steel_dark", (0.12, 0.18, 4.5), (-0.6, 0.45, 0.1)); m.box("steel_dark", (0.12, 0.18, 4.5), (0.6, 0.45, 0.1))      # chassis
    m.box("metal_rust", (W, 0.12, 1.3), (0, 0.62, 1.55), taper=(1, 0.9))                                           # engine bay floor
    # hood (crumpled, raised at the rear, hinge side up) and fenders
    m.box("metal_rust", (1.7, 0.06, 1.2), (0.0, 1.05, 1.62), (0.22, 0, 0.04), tile=1.0)
    for s in (-1, 1):
        m.box("metal_rust", (0.32, 0.05, 1.5), (s*0.86, 0.95, 1.55), (0, 0, s*-0.12), tile=1.0)
        m.box("metal_rust", (0.05, 0.38, 1.5), (s*0.98, 0.78, 1.55), tile=1.0)
        m.box("metal_rust", (0.05, 0.5, 1.3), (s*0.93, 0.85, -0.2), tile=1.0)                                      # cab side lower
    m.box("steel_dark", (1.3, 0.55, 0.9), (0, 0.9, 1.5))                                                     # engine block, no hood over it
    m.box("steel_dark", (1.7, 0.45, 0.06), (0, 0.8, 2.28)); 
    for i in range(6): m.box("metal_gray", (1.5, 0.03, 0.03), (0, 0.65 + i * 0.07, 2.3))
    m.box("metal_gray", (1.85, 0.12, 0.14), (0, 0.55, 2.4))                                                   # bumper
    for s in (-1, 1): m.cyl("steel_dark", (s*0.62, 0.88, 2.28), (s*0.62, 0.88, 2.36), 0.12, 0.15, 12)         # headlight buckets
    # cab: roof, pillars, back panel, seat, dash, steering wheel
    for sx in (-1, 1):
        m.box("metal_rust", (0.06, 0.08, 1.5), (sx*0.88, 1.4, -0.1), (0, 0, 0))
        for z, hh in ((0.55, 0.85), (-0.7, 0.9)):
            m.box("metal_rust", (0.07, hh, 0.07), (sx*0.88, 0.95 + hh/2 - 0.0, z), (0, 0, 0))
    m.box("metal_rust", (1.8, 0.05, 1.45), (0, 1.77, -0.1), (0.02, 0, 0.03), tile=1.0)                              # roof
    m.box("metal_rust", (1.7, 0.7, 0.06), (0, 1.35, -0.88))                                                    # rear cab wall with empty window hole
    m.box("steel_dark", (1.7, 0.28, 0.06), (0, 1.06, -0.88))
    m.box("steel_dark", (0.5, 0.45, 0.5), (-0.4, 1.05, -0.35))                                                # seat (burst)
    m.box("fabric_a", (0.5, 0.3, 0.12), (-0.4, 1.35, -0.62), (-0.2, 0, 0), taper=(0.95, 0.9))
    m.box("steel_dark", (0.9, 0.25, 0.1), (-0.35, 1.2, 0.5))                                                  # dash
    m.torus("steel_dark", 0.18, 0.02, (-0.4, 1.28, 0.3), (-0.9, 0, 0), 16, 6)
    # doors: passenger shut with a gap where the glass was, driver's hanging open on the hinge
    m.box("metal_rust", (0.05, 0.55, 1.15), (0.93, 1.0, -0.1))
    m.box("metal_rust", (0.05, 0.5, 1.2), (-1.35, 1.0, 0.1), (0, 0.75, 0), tile=1.0)
    m.box("metal_gray", (0.04, 0.03, 0.18), (-1.52, 1.17, 0.45), (0, 0.75, 0))
    # flatbed with low sides, a missing tailgate, spare tyre
    m.box("wood_gray", (1.85, 0.06, 2.0), (0, 0.72, -2.0), tile=0.8)
    for s in (-1, 1):
        m.box("metal_rust", (0.05, 0.38, 2.0), (s*0.92, 0.93, -2.0), tile=1.0)
    m.box("metal_rust", (1.85, 0.38, 0.05), (0, 0.93, -0.98), tile=1.0)
    m.box("metal_rust", (1.8, 0.2, 0.05), (0, 0.18, -3.05), (1.2, 0, 0))                                       # fallen tailgate
    _wheel(m, (-0.93, 0.34, 1.55)); _wheel(m, (0.93, 0.34, 1.55)); _wheel(m, (-0.93, 0.36, -1.55), 0.37, 0.3, 0.1); _wheel(m, (0.93, 0.36, -1.55), 0.37, 0.3, 0.1)
    m.lathe("rubber", [(0.12, -0.1), (0.34, -0.1), (0.38, 0.0), (0.34, 0.1), (0.12, 0.1)], 18, (0.2, 0.92, -2.35), (np.pi/2 - 0.3, 0, 0))
    # tall dry weeds grown through the engine bay
    for i in range(8):
        a = i * 0.8
        m.tube("straw", [(np.cos(a)*0.4, 0.4, 1.4+np.sin(a)*0.3), (np.cos(a)*0.5, 0.8, 1.4+np.sin(a)*0.3), (np.cos(a)*0.7, 1.1, 1.4+np.sin(a)*0.4)], 0.01, 0.004, 4)
    return m

def old_car():
    m = Model("tw_old_car", 36)
    # generic rusted sedan under dust, 4.4 m long, doors off, rear window gone, boot lid sprung
    W = 1.7
    m.box("steel_dark", (W - 0.2, 0.15, 4.0), (0, 0.38, 0))
    m.box("metal_rust", (W, 0.5, 4.3), (0, 0.65, 0), taper=(0.97, 0.98), tile=1.0)                                      # body shell lower
    m.box("metal_rust", (1.7, 0.05, 1.15), (0, 0.95, 1.4), (0.1, 0, 0.03))                                      # hood
    m.box("metal_rust", (1.62, 0.05, 0.9), (0, 0.95, -1.7), (-0.35, 0, 0.05))                                   # boot lid sprung
    for sx in (-1, 1):
        for z in (0.55, -0.55):
            m.box("metal_rust", (0.06, 0.55, 0.07), (sx*0.78, 1.22, z))
        m.box("metal_rust", (0.06, 0.06, 1.3), (sx*0.78, 1.5, 0.0))
    m.box("metal_rust", (1.65, 0.06, 1.4), (0, 1.52, 0.0), (0, 0, 0.02))                                         # roof
    m.box("steel_dark", (1.4, 0.35, 0.6), (0, 0.95, 1.3))                                                      # engine under raised hood
    m.box("fabric_a", (1.3, 0.2, 0.5), (0, 0.85, -0.3), taper=(0.97, 0.9)); m.box("fabric_a", (1.3, 0.55, 0.15), (0, 1.15, -0.62), (-0.2, 0, 0))
    m.box("fabric_a", (0.55, 0.2, 0.5), (-0.4, 0.85, 0.3)); m.box("fabric_a", (0.55, 0.5, 0.15), (-0.4, 1.12, 0.1), (-0.2, 0, 0))
    m.box("metal_gray", (1.7, 0.1, 0.12), (0, 0.45, 2.2)); m.box("metal_gray", (1.7, 0.1, 0.12), (0, 0.45, -2.2))
    for s in (-1, 1): m.cyl("steel_dark", (s*0.55, 0.78, 2.1), (s*0.55, 0.78, 2.18), 0.1, 0.13, 10)
    # one door leaning against the car
    m.box("metal_rust", (0.05, 0.6, 1.1), (1.45, 0.4, 0.2), (0, 0, 0.35))
    _wheel(m, (-0.88, 0.3, 1.3), 0.3, 0.2, 0.06); _wheel(m, (0.88, 0.3, 1.3), 0.3, 0.2, 0.06)
    _wheel(m, (-0.88, 0.3, -1.3), 0.3, 0.2, 0.1); _wheel(m, (0.88, 0.3, -1.3), 0.3, 0.2, 0.1)
    return m

def corrugated_shed():
    m = Model("tw_corrugated_shed", 37)
    # lean-to workshop of corrugated sheet: 5.0 m wide, 3.6 m deep, back wall 2.8 m, front 2.2 m; roller door half open
    Wd, D, HB, HF = 5.0, 3.6, 2.8, 2.2
    def sheet(mat, p0, p1, up, n_waves, amp=0.025):
        p0 = np.array(p0, float); p1 = np.array(p1, float); up = np.array(up, float)
        along = p1 - p0; L = np.linalg.norm(along); au = along / L
        nrm = np.cross(au, up / np.linalg.norm(up)); nrm /= np.linalg.norm(nrm)
        H = np.linalg.norm(up)
        def fn(u, v):
            wave = amp * np.sin(u * n_waves * 2 * np.pi)
            return tuple(p0 + along * u + up * v + nrm * wave)
        m.grid(mat, n_waves * 6, 1, fn, tile=1.0, double=True)
    # posts and rafters
    for x in (-Wd/2, 0, Wd/2):
        m.box("steel_dark", (0.1, HB, 0.1), (x, HB/2, -D/2))
        m.box("steel_dark", (0.1, HF, 0.1), (x, HF/2, D/2))
        m.tube("steel_dark", [(x, HB, -D/2), (x, (HB+HF)/2 + 0.05, 0.0), (x, HF, D/2)], 0.05, 0.05, 6)
    for z in (-D/2, 0, D/2):
        pass
    m.box("steel_dark", (Wd + 0.2, 0.08, 0.08), (0, HB, -D/2)); m.box("steel_dark", (Wd + 0.2, 0.08, 0.08), (0, HF, D/2))
    # roof sheets (slope down toward the front) with a lifted corner
    sheet("metal_rust", (-Wd/2, HB + 0.05, -D/2 - 0.1), (Wd/2, HB + 0.05, -D/2 - 0.1), (0, HF - HB, D + 0.3), 16)
    # back and side walls
    sheet("metal_gray", (-Wd/2, 0, -D/2), (Wd/2, 0, -D/2), (0, HB, 0), 16)
    sheet("metal_rust", (-Wd/2, 0, -D/2), (-Wd/2, 0, D/2), (0, 2.5, 0), 10)
    sheet("metal_gray", (Wd/2, 0, -D/2), (Wd/2, 0, D/2), (0, 2.5, 0), 10)
    # front: sheets either side of a wide doorway, and a roller door raised halfway
    sheet("metal_gray", (-Wd/2, 0, D/2), (-Wd/2 + 1.0, 0, D/2), (0, HF, 0), 4)
    sheet("metal_gray", (Wd/2 - 1.0, 0, D/2), (Wd/2, 0, D/2), (0, HF, 0), 4)
    # roller door rolled up into its drum above the opening (the shed is open, you can walk in)
    m.cyl("steel_dark", (-Wd/2 + 1.0, HF - 0.12, D/2 + 0.1), (Wd/2 - 1.0, HF - 0.12, D/2 + 0.1), 0.13, 0.13, 14)
    for x in (-Wd/2 + 1.0, Wd/2 - 1.0):
        m.box("steel_dark", (0.06, HF, 0.1), (x, HF/2, D/2 + 0.02))
    m.box("steel_dark", (Wd - 2.0, 0.1, 0.1), (0, HF - 0.02, D/2 + 0.0))
    # inside: bench with a vise, barrels, a shelf of cans
    m.box("wood_brown", (2.0, 0.06, 0.6), (-1.2, 0.9, -D/2 + 0.4), tile=0.8)
    for x in (-2.1, -0.3): m.box("steel_dark", (0.06, 0.9, 0.5), (x, 0.45, -D/2 + 0.4))
    m.box("steel_dark", (0.14, 0.12, 0.2), (-2.0, 1.0, -D/2 + 0.3))
    for (x, z) in ((1.5, -1.1), (1.85, -0.75)):
        m.lathe("MI_Props_Crates", [(0.001, 0.0), (0.26, 0.0), (0.29, 0.1), (0.29, 0.8), (0.26, 0.9), (0.001, 0.9)], 14, (x, 0, z))
        for h in (0.2, 0.7): m.cyl("steel_dark", (x, h, z), (x, h + 0.04, z), 0.3, 0.3, 14, False)
    m.box("wood_dark", (1.2, 0.04, 0.3), (1.4, 1.3, -D/2 + 0.2)); m.box("wood_dark", (1.2, 0.04, 0.3), (1.4, 1.75, -D/2 + 0.2))
    for i in range(5):
        m.cyl("paint_orange" if i % 2 else "paint_blue", (0.95 + i * 0.2, 1.32, -D/2 + 0.2), (0.95 + i * 0.2, 1.52, -D/2 + 0.2), 0.05, 0.05, 8)
    return m

ALL = [dead_crop, plot, pen_rail_h, pen_rail_v, hand_pump, old_truck, old_car, corrugated_shed]
