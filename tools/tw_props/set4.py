"""Test World shooting range: a workbench for the guns, and a hanging steel target. Materials use the painted roles."""
import numpy as np
from lib import Model

def gun_bench():
    m = Model("tw_gun_bench", 41)
    W, D, H = 2.3, 0.78, 0.92
    for i in range(5):                                        # plank top with small gaps and uneven ends
        z = -D/2 + (i + 0.5) * D/5
        m.box("wood_brown" if i % 2 else "wood_gray", (W + 0.05*np.sin(i*2.1), 0.05, D/5 - 0.009), (0.012*np.cos(i*1.7), H - 0.025, z), (0, 0, 0.0015*(i-2)), tile=0.9)
    for x in (-W/2 + 0.14, W/2 - 0.14):
        for z in (-D/2 + 0.09, D/2 - 0.09):
            m.box("wood_dark", (0.09, H - 0.05, 0.09), (x, (H - 0.05)/2, z), tile=0.8)
            m.cyl("steel_dark", (x, H*0.80, z + 0.046*np.sign(z)), (x, H*0.80, z + 0.056*np.sign(z)), 0.013, 0.013, 8)
        m.box("wood_dark", (0.05, 0.09, D - 0.1), (x, H - 0.10, 0), tile=0.8); m.box("wood_dark", (0.05, 0.07, D - 0.1), (x, 0.20, 0), tile=0.8)
    for z in (-D/2 + 0.09, D/2 - 0.09): m.box("wood_dark", (W - 0.2, 0.09, 0.045), (0, H - 0.10, z), tile=0.8)
    for i in range(4): m.box("wood_gray", (W - 0.22, 0.03, 0.14), (0, 0.25, -0.24 + i*0.16), tile=0.9)      # low shelf
    m.tube("steel_dark", [(-W/2+0.2, 0.30, D/2-0.12), (0, H-0.2, D/2-0.12), (W/2-0.2, 0.30, D/2-0.12)][:0] or [(-W/2+0.18, 0.28, -D/2+0.07), (W/2-0.18, H-0.16, -D/2+0.07)], 0.011, 0.011, 8)
    m.tube("steel_dark", [(W/2-0.18, 0.28, -D/2+0.055), (-W/2+0.18, H-0.16, -D/2+0.055)], 0.011, 0.011, 8)
    return m

def target_frame():
    m = Model("tw_target_frame", 42)
    for x in (-0.52, 0.52):
        m.tube("wood_dark", [(x*1.05, 0.0, 0.0), (x, 1.0, 0.0), (x*0.99, 2.06, 0.0)], 0.055, 0.046, 10, tile=0.7)
        m.tube("wood_dark", [(x*1.05, 0.02, -0.62), (x*1.0, 1.15, -0.03)], 0.038, 0.032, 8, tile=0.7)
        m.lathe("steel_dark", [(0.050, 0), (0.055, 0.01), (0.055, 0.06), (0.050, 0.07)], 14, (x, 1.86, 0))
        m.sphere("concrete", 0.12, (x*1.05, 0.03, 0.02), (1.3, 0.5, 1.1)); m.sphere("concrete", 0.09, (x*1.05 + 0.13, 0.02, 0.07), (1.1, 0.6, 1.2)); m.sphere("concrete", 0.08, (x*1.05 - 0.12, 0.02, -0.02), (1.2, 0.6, 1.0))
    m.tube("wood_dark", [(-0.68, 1.95, 0.0), (0.0, 1.965, 0.0), (0.68, 1.95, 0.0)], 0.045, 0.043, 10, tile=0.7)
    return m

def target_plate():
    """Hangs from its own origin (the top pivot), so the game can swing it."""
    m = Model("tw_target_plate", 43)
    R, y0 = 0.36, -0.66
    face = (np.pi/2, 0, 0)
    m.lathe("steel_dark", [(0.001, -0.014), (R-0.012, -0.014), (R, -0.004), (R, 0.004), (R-0.012, 0.014), (0.001, 0.014)], 40, (0, y0, 0), face, tile=0.6)
    for r0, r1, mat in ((0.262, 0.340, "plastic_white"), (0.158, 0.250, "metal_rust"), (0.068, 0.146, "plastic_white"), (0.001, 0.056, "paint_orange")):
        m.lathe(mat, [(r0, -0.0165), (r1 - 0.003, -0.0165), (r1, -0.0145), (r1, 0.0145), (r1 - 0.003, 0.0165), (r0, 0.0165)], 40, (0, y0, 0), face, tile=0.6)      # painted rings, both sides
    for x in (-0.20, 0.20):
        top = y0 + np.sqrt(R*R - x*x) - 0.035
        n = 9; ys = np.linspace(0.0, top, n + 1)
        for i in range(n):                                    # real chain links, each turned a quarter from the last
            c = (ys[i] + ys[i+1])/2; h = (ys[i] - ys[i+1])*0.62; t = np.linspace(0, 2*np.pi, 13)
            pts = [((0.011*np.cos(a) if i % 2 else 0) + x, c + h*np.sin(a), (0 if i % 2 else 0.011*np.cos(a))) for a in t]
            m.tube("metal_gray", pts, 0.0034, 0.0034, 6, cap_end=False)
        m.cyl("metal_gray", (x, top, -0.022), (x, top, 0.022), 0.012, 0.012, 8)
    return m

ALL = [gun_bench, target_frame, target_plate]
