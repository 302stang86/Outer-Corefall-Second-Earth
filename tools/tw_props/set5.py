"""Test World weapon rack: one free-standing panel (repeated side by side) and the padded hook that holds a weapon. Painted roles."""
import numpy as np
from lib import Model

def rack_panel():
    m = Model("tw_rack_panel", 51)
    W, H = 1.62, 2.12
    for x in (-W/2 + 0.05, W/2 - 0.05):
        m.box("wood_dark", (0.10, H + 0.22, 0.10), (x, (H - 0.22)/2 + 0.02, 0.05), tile=0.8)                     # posts, going into the ground
        m.box("steel_dark", (0.112, 0.045, 0.112), (x, H + 0.03, 0.05), tile=0.6)
        m.tube("wood_dark", [(x, 1.25, 0.10), (x, -0.12, 0.62)], 0.040, 0.044, 8, tile=0.7)                       # rear brace
        for y in (0.12, 0.62): m.box("steel_dark", (0.118, 0.05, 0.118), (x, y, 0.05), tile=0.6)
        for y in (0.12, 0.62): m.cyl("metal_gray", (x, y, -0.008), (x, y, -0.022), 0.012, 0.010, 8)
    n = 9
    for i in range(n):                                                                                          # back boards with small gaps
        y = 0.30 + (i + 0.5)*(H - 0.34)/n
        m.box("wood_brown" if i % 3 else "wood_gray", (W - 0.20 + 0.012*np.sin(i*2.3), (H - 0.34)/n - 0.0035, 0.030), (0.006*np.cos(i*1.9), y, 0.045), (0, 0, 0.002*((i*7) % 3 - 1)), tile=7.0)
        for x in (-W/2 + 0.16, W/2 - 0.16): m.cyl("metal_gray", (x, y, 0.030), (x, y, 0.024), 0.009, 0.007, 8)
    m.box("wood_dark", (W + 0.06, 0.09, 0.13), (0, H - 0.02, 0.045), tile=0.8)                                    # top rail
    m.box("steel_dark", (W + 0.10, 0.016, 0.17), (0, H + 0.033, 0.045), tile=0.7)
    m.box("wood_dark", (W - 0.10, 0.09, 0.08), (0, 0.24, 0.05), tile=0.8)
    for i in range(3): m.box("wood_gray", (W - 0.06, 0.026, 0.115), (0, 0.205, -0.075 + 0.0*i - i*0.0 + (i-1)*0.122), tile=0.9)   # low shelf
    for x in (-W/2 + 0.10, W/2 - 0.10): m.tube("steel_dark", [(x, 0.20, -0.24), (x, 0.42, 0.0)], 0.011, 0.011, 8)
    return m

def rack_hook():
    """Origin is where the weapon rests; the arm runs back (+Z) to the boards."""
    m = Model("tw_rack_hook", 52)
    m.tube("steel_dark", [(0, 0.030, -0.040), (0, 0.004, -0.036), (0, -0.010, -0.020), (0, -0.011, 0.02), (0, -0.011, 0.104)], 0.0062, 0.0070, 10, tile=0.5)
    m.tube("fabric_b", [(0, 0.031, -0.0405), (0, 0.004, -0.0362), (0, -0.0095, -0.020), (0, -0.0105, 0.036)], 0.0088, 0.0088, 10, tile=0.5)
    m.box("steel_dark", (0.030, 0.070, 0.008), (0, -0.012, 0.104), tile=0.5)
    for y in (-0.036, 0.012): m.cyl("metal_gray", (0, y, 0.100), (0, y, 0.094), 0.0052, 0.0045, 8)
    return m

ALL = [rack_panel, rack_hook]
