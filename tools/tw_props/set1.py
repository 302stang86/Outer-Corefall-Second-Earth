import numpy as np
from lib import *

def tractor():
    m = Model("tw_tractor", 11)
    # hull footprint ~1.5 x 2.6 m, +z is the front, burnt down to bare steel, tyres sagged into the ground
    # chassis rails and cross members
    for x in (-0.32, 0.32):
        m.box("steel_dark", (0.12, 0.2, 2.5), (x, 0.55, 0.0))
    for z in (-0.9, -0.2, 0.5, 1.15):
        m.box("steel_dark", (0.8, 0.1, 0.1), (0, 0.5, z))
    # engine block and burnt-open hood
    m.box("steel_dark", (0.62, 0.5, 0.95), (0, 0.9, 0.7))
    m.box("metal_rust", (0.7, 0.05, 1.15), (0.0, 1.22, 0.78), rot=(0.06, 0, 0))             # hood sheet, sagging
    m.box("metal_rust", (0.05, 0.42, 1.1), (-0.37, 1.0, 0.78), rot=(0, 0, -0.08))
    m.box("metal_rust", (0.05, 0.3, 1.0), (0.37, 0.94, 0.8), rot=(0, 0, 0.12))              # one side flap bent out
    for i in range(7):                                                                   # grille slats
        m.box("metal_gray", (0.5, 0.035, 0.03), (0, 0.72 + i * 0.07, 1.33))
    m.box("steel_dark", (0.62, 0.55, 0.05), (0, 0.95, 1.31))
    for x in (-0.28, 0.28):                                                              # headlight sockets
        m.cyl("steel_dark", (x, 1.08, 1.31), (x, 1.08, 1.4), 0.07, 0.09, 12)
    m.cyl("steel_dark", (0.22, 1.2, 0.95), (0.22, 1.85, 0.95), 0.045, 0.045, 10)             # exhaust stack
    m.cyl("metal_rust", (0.22, 1.85, 0.95), (0.3, 1.97, 0.95), 0.045, 0.05, 10)
    m.cyl("steel_dark", (0, 0.5, 1.45), (0, 0.5, 1.6), 0.06, 0.06, 10)                      # front hitch pin
    # front axle and small wheels
    m.box("steel_dark", (1.15, 0.1, 0.12), (0, 0.46, 0.95))
    for s in (-1, 1):
        x = s * 0.62
        m.lathe("rubber", [(0.18, -0.13), (0.43, -0.12), (0.46, -0.07), (0.46, 0.07), (0.43, 0.12), (0.18, 0.13)], 20, (x, 0.44, 0.95), (0, 0, np.pi/2))
        m.cyl("metal_rust", (x - 0.14*s, 0.44, 0.95), (x + 0.14*s, 0.44, 0.95), 0.2, 0.2, 14)
        for k in range(14):                                                              # tread blocks
            t = 2*np.pi*k/14
            m.box("rubber", (0.2, 0.05, 0.07), (x, 0.44 + 0.46*np.cos(t), 0.95 + 0.46*np.sin(t)), (t, 0, 0) if False else (-t, 0, 0))
    # driver platform and cab frame (roof folded down on one side)
    m.box("metal_rust", (1.15, 0.05, 1.1), (0, 0.72, -0.6))
    for (x, z) in ((-0.55, -0.1), (0.55, -0.1), (-0.55, -1.1), (0.55, -1.1)):
        h = 1.15 if z < -0.5 else 1.1
        m.box("steel_dark", (0.06, h, 0.06), (x, 0.72 + h/2, z), rot=(0, 0, 0.05 * np.sign(x)))
    m.box("metal_rust", (1.35, 0.04, 1.3), (0.0, 1.9, -0.62), rot=(0.02, 0, 0.1))                  # buckled roof
    m.box("steel_dark", (1.1, 0.05, 0.05), (0, 1.55, -1.12))
    m.box("steel_dark", (0.5, 0.35, 0.45), (0, 0.98, -0.7))                                  # burnt seat base
    m.box("steel_dark", (0.48, 0.5, 0.08), (0, 1.35, -0.93), rot=(-0.15, 0, 0))
    m.cyl("steel_dark", (0, 0.9, -0.1), (0, 1.35, -0.28), 0.03, 0.03, 8)                      # steering column
    m.torus("steel_dark", 0.17, 0.018, (0, 1.37, -0.3), (0.5, 0, 0), 18, 6)
    # rear mudguards and big wheels
    for s in (-1, 1):
        x = s * 0.85
        m.lathe("rubber", [(0.28, -0.19), (0.66, -0.18), (0.71, -0.1), (0.71, 0.1), (0.66, 0.18), (0.28, 0.19)], 26, (x, 0.64, -0.8), (0, 0, np.pi/2))
        m.cyl("metal_rust", (x - 0.22*s, 0.64, -0.8), (x + 0.22*s, 0.64, -0.8), 0.3, 0.3, 14)
        m.cyl("steel_dark", (x - 0.25*s, 0.64, -0.8), (x + 0.25*s, 0.64, -0.8), 0.08, 0.08, 10)
        for k in range(18):
            t = 2*np.pi*k/18
            m.box("rubber", (0.34, 0.06, 0.1), (x, 0.64 + 0.71*np.cos(t), -0.8 + 0.71*np.sin(t)), (-t, 0, 0))
        # fender: arch over the wheel
        pts = [(x + s*0.0, 0.64 + 0.78*np.cos(a), -0.8 + 0.78*np.sin(a)) for a in np.linspace(-1.2, 1.2, 9)]
        for p, q in zip(pts[:-1], pts[1:]):
            mid = ((p[0]+q[0])/2, (p[1]+q[1])/2, (p[2]+q[2])/2)
            ln = np.linalg.norm(np.array(q) - np.array(p))
            ang = np.arctan2(q[1]-p[1], q[2]-p[2])
            m.box("metal_rust", (0.4, 0.03, ln + 0.01), mid, (-ang, 0, 0))
    m.box("steel_dark", (0.14, 0.12, 0.7), (0, 0.5, -1.5))                                  # drawbar
    m.cyl("steel_dark", (0, 0.55, -1.85), (0, 0.55, -1.65), 0.05, 0.05, 8)
    # scorch and rubble at the base
    for i in range(6):
        a = i * 1.1
        m.box("steel_dark", (0.2 + 0.05*i % 0.2, 0.08, 0.15), (np.cos(a)*1.0, 0.04, np.sin(a)*1.6), (0.1, a, 0.15))
    return m

def handcart():
    m = Model("tw_handcart", 12)
    # small wooden child's cart: bed 0.9 x 1.3 m
    for i in range(6):                                                                   # floor planks
        m.box("wood_brown", (0.15, 0.03, 1.28), (-0.37 + i * 0.148, 0.5, 0), tile=0.5)
    for s in (-1, 1):                                                                    # side boards, two high
        for h in (0.0, 0.14):
            m.box("wood_gray", (0.03, 0.12, 1.28), (s * 0.45, 0.6 + h, 0), tile=0.5)
    for z in (-0.64, 0.64):                                                              # end boards
        for h in (0.0, 0.14):
            m.box("wood_gray", (0.9, 0.12, 0.03), (0, 0.6 + h, z), tile=0.5)
    for sx in (-1, 1):                                                                   # corner posts and metal straps
        for sz in (-1, 1):
            m.box("wood_dark", (0.05, 0.4, 0.05), (sx * 0.45, 0.62, sz * 0.64))
    for s in (-1, 1):
        m.box("steel_dark", (0.035, 0.03, 1.1), (s * 0.43, 0.46, 0))
    m.box("paint_red", (0.04, 0.18, 0.5), (0.466, 0.62, 0.0), tile=0.5)                       # a painted board, child's cart
    # axle and wheels (left one bent)
    m.cyl("steel_dark", (-0.62, 0.34, 0.1), (0.62, 0.34, 0.1), 0.025, 0.025, 8)
    for s, tilt in ((1, 0.0), (-1, 0.42)):
        x = s * 0.55
        rim = [(0.0, 0.34 + 0.0, 0.1)]
        m.torus("wood_dark", 0.33, 0.035, (x, 0.34, 0.1), (0, 0, np.pi/2 + tilt * s), 22, 6)
        for k in range(8):                                                               # spokes
            t = np.pi * k / 4
            c = (x, 0.34, 0.1)
            d = np.array([0, np.cos(t), np.sin(t)])
            Rz = rotmat(0, 0, tilt * s)
            d2 = Rz @ d
            m.cyl("wood_brown", c, np.array(c) + d2 * 0.32, 0.015, 0.015, 6, caps=False)
        m.cyl("steel_dark", (x - 0.04*np.cos(tilt*s), 0.34, 0.1), (x + 0.04*np.cos(tilt*s), 0.34, 0.1), 0.045, 0.045, 10)
    # handle: two poles up to a cross grip
    for s in (-1, 1):
        m.tube("wood_brown", [(s*0.3, 0.55, 0.62), (s*0.26, 0.75, 1.1), (s*0.2, 0.92, 1.3)], 0.022, 0.02, 6)
    m.cyl("wood_dark", (-0.2, 0.92, 1.3), (0.2, 0.92, 1.3), 0.025, 0.025, 8)
    return m

def water_tower():
    m = Model("tw_water_tower", 13)
    R = 1.3
    # tank lying on its side along X, centred at y=1.3 (the tank was dry and rusted open)
    prof = [(0.001, -1.95), (0.55, -1.93), (1.0, -1.86), (1.25, -1.78), (R, -1.62), (R, 1.62), (1.25, 1.78), (1.0, 1.86), (0.55, 1.93), (0.001, 1.95)]
    m.lathe("metal_rust", prof, 28, (0, R, 0), (0, 0, np.pi/2), tile=1.2)
    for x in (-1.3, -0.45, 0.45, 1.3):                                                    # steel bands
        m.cyl("steel_dark", (x - 0.05, R, 0), (x + 0.05, R, 0), R + 0.035, R + 0.035, 28, caps=False)
    for k in range(6):                                                                   # long seams
        a = np.pi * 0.2 + k * 0.45
        m.box("metal_gray", (3.2, 0.03, 0.06), (0, R + np.sin(a) * (R + 0.01), np.cos(a) * (R + 0.01)), (a, 0, 0) if False else (-(a - np.pi/2), 0, 0))
    m.cyl("steel_dark", (0.2, R + R - 0.02, 0.3), (0.2, R + R + 0.12, 0.3), 0.32, 0.3, 14)       # manhole collar, lid ajar
    m.box("metal_rust", (0.68, 0.04, 0.68), (0.28, R + R + 0.2, 0.38), (0.3, 0.4, 0.2))
    m.cyl("steel_dark", (-1.8, 0.35, 0.0), (-2.4, 0.35, 0.0), 0.12, 0.1, 10)                   # outlet pipe stub and flange
    m.cyl("steel_dark", (-2.0, 0.35, 0.0), (-2.06, 0.35, 0.0), 0.2, 0.2, 12)
    for i in range(9):                                                                   # ladder up the end
        m.cyl("steel_dark", (1.97, 0.5 + i * 0.28, -0.25), (1.97, 0.5 + i * 0.28, 0.25), 0.015, 0.015, 6)
    for z in (-0.25, 0.25):
        m.cyl("steel_dark", (1.97, 0.45, z), (1.97, 2.6, z), 0.02, 0.02, 6)
    # three broken legs with cross braces, lying where they fell
    for i in range(3):
        p0 = np.array([-2.2 - i * 0.7, 0.9 + i * 0.25, (i - 1) * 1.1])
        ang = np.array([-1.7 - i*0.15, 0.2 - i*0.1, 0.15 * (i - 1)])
        path = [p0 + ang * t for t in np.linspace(0, 1, 6)]
        m.tube("steel_dark", path, 0.07, 0.065, 8)
        m.cyl("metal_rust", path[0] - ang*0.02, path[0] + ang*0.05, 0.12, 0.12, 10)         # sheared flange
        mid = path[3]
        m.cyl("steel_dark", mid + np.array([0, 0.1, -0.4]), mid + np.array([-0.4, 0.05, 0.4]), 0.025, 0.025, 6)
    for i in range(2):                                                                   # bent diagonal brace rod
        a = np.array([-2.5 - i*0.8, 0.1, -1.4 + i * 0.4]); b = a + np.array([-0.2, 0.15, 2.4])
        m.tube("metal_rust", [a, (a+b)/2 + np.array([0, 0.18, 0.1]), b], 0.02, 0.02, 6)
    for i in range(10):                                                                  # rust flakes and rubble
        a = i * 0.9
        m.box("metal_rust", (0.14, 0.04, 0.1), (np.cos(a)*(1.5+0.2*i%1), 0.02, np.sin(a)*1.7), (0, a, 0))
    return m

def dead_tree():
    m = Model("tw_dead_tree", 14)
    rng = m.rng
    bark = "bark_char"
    # trunk, flared at the foot, snapped at the top
    prof = [(0.34, 0.0), (0.27, 0.25), (0.22, 0.9), (0.2, 2.0), (0.17, 3.1), (0.13, 3.9), (0.06, 4.1)]
    m.lathe(bark, prof, 12, tile=0.8)
    for k in range(5):                                                                   # surface roots
        a = k * 1.3 + 0.4
        d = np.array([np.cos(a), 0, np.sin(a)])
        path = [d*0.22 + np.array([0, 0.35, 0]), d*0.5 + np.array([0, 0.12, 0]), d*0.9 + np.array([0, 0.02, 0]), d*1.25 + np.array([0, -0.02, 0])]
        m.tube(bark, path, 0.12, 0.03, 6, 0.8)
    def branch(p, d, length, r, depth):
        pts = [p]; cur = np.array(p, float); dd = np.array(d, float); dd /= np.linalg.norm(dd)
        n = 5
        for i in range(n):
            dd = dd + rng.normal(0, 0.12, 3) + np.array([0, -0.02, 0]); dd /= np.linalg.norm(dd)
            cur = cur + dd * length / n
            pts.append(cur.copy())
        m.tube(bark, pts, r, r * 0.45, 6, 0.8)
        if depth > 0:
            for t in (0.45, 0.75):
                i = int(t * n)
                side = np.cross(dd, [0, 1, 0]); side /= np.linalg.norm(side)
                nd = pts[min(i+1, n)] - pts[i]; nd /= np.linalg.norm(nd)
                nd = nd + side * rng.choice([-1, 1]) * 0.9 + np.array([0, 0.25, 0])
                branch(pts[i], nd, length * 0.5, r * 0.5, depth - 1)
    for i in range(6):                                                                   # main limbs, as the old trunk had
        a = i * 1.1
        base = np.array([0.0, 2.6 + i * 0.22, 0.0]) + np.array([np.cos(a), 0, np.sin(a)]) * 0.15
        d = np.array([np.cos(a) * 0.9, 0.55 + 0.1 * (i % 3), np.sin(a) * 0.9])
        branch(base, d, 1.7 + 0.2 * (i % 3), 0.07, 2)
    # stub of a snapped limb and a few dead twigs on the top
    branch(np.array([0, 3.95, 0]), np.array([0.2, 1.0, 0.1]), 0.5, 0.05, 1)
    return m

def sign():
    m = Model("tw_sign", 15)
    # steel post with a weathered board hung on two brackets; the words are a Label3D added in the game
    m.cyl("steel_dark", (0, 0, 0), (0, 1.95, 0), 0.045, 0.045, 10)
    m.cyl("concrete", (0, 0, 0), (0, 0.18, 0), 0.16, 0.12, 12)
    m.box("steel_dark", (1.62, 0.05, 0.05), (0, 1.97, 0.04))                              # top rail
    m.box("steel_dark", (0.06, 0.1, 0.1), (0, 1.97, 0.0))
    # board: 1.5 x 0.8, three boards, tilted a little like the old one
    tilt = 0.05
    for i in range(4):
        m.box("plastic_white", (1.5, 0.2, 0.04), (0, 1.55 + (1.5 - i) * 0.2 - 0.0, 0.065), (0, 0, tilt), tile=0.8)
    m.box("steel_dark", (1.56, 0.04, 0.07), (0, 1.99 - 0.0, 0.06), (0, 0, tilt))
    m.box("steel_dark", (1.56, 0.04, 0.07), (0, 1.12, 0.06), (0, 0, tilt))
    for x in (-0.7, 0.7):
        m.cyl("steel_dark", (x, 1.96, 0.04), (x, 1.85, 0.06), 0.012, 0.012, 6, False)
    return m

ALL = [tractor, handcart, water_tower, dead_tree, sign]
