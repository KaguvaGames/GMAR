"""Makes the models of the demo's pages out of formulas (see ar_mesh.py).

    python tools/make_models.py [dragon] [wall] [face] [toys] [fast]        needs numpy and scikit-image; some minutes

Writes source/GMAR_gml/datafiles/ar/<scene>.bin. Metres, +Y up. Ours, free to use.
Matter: 0 plain, 1 leaves, 2 stone, 3 scales, 4 gold, 5 glows, 6 skin that light shines through (wings), 7 smooth and glossy.
The dragon and the long neck lie straight along z, nose at 0: the shader bends them along a line of points.
"""
import multiprocessing as mp
import os
import sys
from ar_mesh import *

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "source", "GMAR_gml", "datafiles", "ar")
FAST = "fast" in sys.argv


def fill(p, c): return np.tile(np.array(c, float), (len(p), 1))
def mix(a, b, k): k = np.clip(k, 0, 1)[:, None]; return a * (1 - k) + np.array(b) * k
def hexc(h): return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]) ** 2.2
def paint_where(c, m, where, colour, matter): c[where] = colour; m[where] = matter
def curve(x, xs, ys):                # a smooth line through points
    xs, ys = np.array(xs, float), np.array(ys, float); i = np.clip(np.searchsorted(xs, x) - 1, 0, len(xs) - 2); t = np.clip((x - xs[i]) / (xs[i + 1] - xs[i]), 0, 1)
    m = np.gradient(ys, xs); h = xs[i + 1] - xs[i]; t2, t3 = t * t, t * t * t
    return (2*t3 - 3*t2 + 1) * ys[i] + (t3 - 2*t2 + t) * h * m[i] + (3*t2 - 2*t3) * ys[i + 1] + (t3 - t2) * h * m[i + 1]
def mirror(p): q = p.copy(); q[:, 0] = np.abs(q[:, 0]); return q


# ---------------------------------------------------------------- the dragon: 1 long
RED, BELLY, HORN, DEEP = hexc("c8321e"), hexc("f2b45a"), hexc("f4e2c0"), hexc("5a0f24")
R_Z = [0.00, 0.10, 0.17, 0.26, 0.34, 0.43, 0.52, 0.62, 0.74, 0.88, 1.00]
R_R = [0.02, 0.034, 0.030, 0.033, 0.050, 0.076, 0.070, 0.042, 0.024, 0.012, 0.004]
def dr_body(p):
    z = np.clip(p[:, 2], 0.10, 0.97); r = curve(z, R_Z, R_R); return np.sqrt(p[:, 0] ** 2 + (p[:, 1] * 0.94) ** 2 + (p[:, 2] - z) ** 2) - r
def dr_head(q):
    d = egg(q - V(0, 0.016, 0.098), (0.050, 0.044, 0.056)); d = smin(d, egg(q - V(0, 0.004, 0.040), (0.031, 0.021, 0.044)), 0.030)
    d = smin(d, egg(q - V(0.034, 0.030, 0.078), (0.018, 0.010, 0.026)), 0.012)                             # brows
    return smin(d, ball(q - V(0.015, 0.018, 0.012), 0.010), 0.008)
def dr_horns(q):
    d = rod(q, (0.026, 0.046, 0.120), (0.046, 0.078, 0.172), 0.0125, 0.008); d = np.minimum(d, rod(q, (0.046, 0.078, 0.172), (0.044, 0.112, 0.214), 0.008, 0.001))
    d = np.minimum(d, rod(q, (0.046, 0.018, 0.120), (0.082, 0.024, 0.160), 0.008, 0.001)); return np.minimum(d, rod(q, (0.0, 0.026, 0.020), (0, 0.046, 0.016), 0.006, 0.001))
def dr_spikes(p):
    d = np.full(len(p), 9.0)
    for z in np.linspace(0.165, 0.93, 24):
        r = float(curve(np.array([z]), R_Z, R_R)[0]); s = 0.014 + 0.34 * r
        d = np.minimum(d, rod(p * V(1.9, 1, 1), (0, r * 0.90, z), (0, r + s * 1.35, z + s * 0.85), s * 0.46, 0.0008))
    return d * 0.6
def dr_legs(q):
    d = smin(egg(q - V(0.052, -0.030, 0.520), (0.030, 0.040, 0.050)), rod(q, (0.062, -0.045, 0.535), (0.066, -0.085, 0.575), 0.017, 0.012), 0.02)
    d = smin(d, rod(q, (0.066, -0.085, 0.575), (0.066, -0.100, 0.615), 0.011, 0.012), 0.008)
    e = smin(rod(q, (0.050, -0.030, 0.375), (0.062, -0.075, 0.395), 0.018, 0.012), rod(q, (0.062, -0.075, 0.395), (0.060, -0.095, 0.365), 0.011, 0.009), 0.010)
    return np.minimum(d, e)
def dr_claws(q):
    d = np.full(len(q), 9.0)
    for o in (-0.009, 0, 0.009):
        d = np.minimum(d, rod(q, (0.066 + o, -0.104, 0.622), (0.066 + 1.5 * o, -0.114, 0.644), 0.0055, 0.0008)); d = np.minimum(d, rod(q, (0.060 + o, -0.098, 0.360), (0.060 + 1.5 * o, -0.112, 0.345), 0.0048, 0.0008))
    return d
def dr_spade(p): return np.maximum(np.abs(p[:, 0]) * 0.9 + np.maximum(0.955 - p[:, 2], (p[:, 2] - 0.955) * 0.72) - 0.040, np.abs(p[:, 1]) - 0.0045) * 0.7
DR_EYE = V(0.037, 0.020, 0.072)
def d_dragon(p):
    q = mirror(p); d = smin(dr_body(p), dr_head(q), 0.022); d = smin(d, dr_legs(q), 0.014)
    d = np.maximum(d, -(np.maximum(np.abs(q[:, 1] + 0.010 + 0.10 * (q[:, 2] - 0.03) ** 2) - 0.0022, q[:, 2] - 0.082)))      # the mouth
    d = np.minimum(np.minimum(d, dr_horns(q)), np.minimum(dr_spikes(p), dr_claws(q))); d = np.minimum(d, dr_spade(p)); return np.minimum(d, ball(q - DR_EYE, 0.0165)) * 0.8
def c_dragon(p, n):
    q = mirror(p); r = curve(np.clip(p[:, 2], 0.1, 0.97), R_Z, R_R); up = p[:, 1] / r
    c = mix(fill(p, RED), DEEP, np.clip(up * 0.5 - 0.05, 0, 0.75) * (0.65 + 0.5 * noise(p * 45))); m = np.full(len(p), 3.0)
    c = mix(c, hexc("e8641e"), np.clip(0.55 - np.abs(up + 0.05) * 1.2, 0, 1) * 0.6)
    under = (up < -0.50 - 0.35 * (np.abs(p[:, 0]) / r) ** 2) & (np.abs(p[:, 0]) < r * 0.72) & (p[:, 2] > 0.10) & (dr_legs(q) > 0.004); seam = np.abs(((p[:, 2] / 0.020) % 1) - 0.5) < 0.40
    c[under] = BELLY * 0.95; m[under] = 7; c[under & ~seam] = BELLY * 0.45
    h = dr_head(q) < 0.006; low = h & (p[:, 1] < -0.008) & (p[:, 2] < 0.10); c[low] = mix(c[low], BELLY, 0.85 + 0 * p[low, 0])
    horn = (dr_horns(q) < 0.0012) | (dr_claws(q) < 0.0012); c[horn] = mix(fill(p[horn], HORN), hexc("8a5a3a"), 0.9 - (p[horn, 1] - 0.03) * 12); m[horn] = 7
    paint_where(c, m, dr_spikes(p) < 0.0012, hexc("ffb13c"), 7); paint_where(c, m, dr_spade(p) < 0.001, hexc("ffa030"), 7)
    e = ball(q - DR_EYE, 0.0165) < 0.0012; look = unit(V(0.80, 0.16, -0.58)); w = unit(q - DR_EYE); k = (w * look).sum(1)
    m[e] = 7; c[e] = DEEP * 0.7; c[e & (k > 0.52)] = hexc("ffc21e")
    side = np.cross(look, V(0, 1, 0)); side /= np.linalg.norm(side); c[e & (np.abs((w * side).sum(1)) < 0.20) & (k > 0.72)] = hexc("0a0408")
    c[e & ((w * unit(V(0.62, 0.62, -0.48))).sum(1) > 0.955)] = 1.0
    return c, m
def d_jaw(p): q = mirror(p); return np.maximum(smin(egg(q - V(0, -0.016, 0.050), (0.026, 0.011, 0.044)), rod(q, (0.022, -0.012, 0.086), (0.0, -0.016, 0.05), 0.010), 0.01), q[:, 1] + 0.0125 + 0.10 * (q[:, 2] - 0.03) ** 2)
def c_jaw(p, n): c = mix(fill(p, BELLY), RED, (p[:, 1] + 0.024) * 60); c[n[:, 1] > 0.6] = hexc("b02040"); return c, np.full(len(p), 7.0)

W_EL, W_WR = V(0.17, 0, -0.055), V(0.29, 0, -0.095)
W_TIPS = [V(0.66, 0, 0.02), V(0.545, 0, 0.19), V(0.37, 0, 0.27), V(0.19, 0, 0.27)]
W_END = V(0.0, 0, 0.19)
def wing_bones(p):
    d = np.minimum(rod(p, (0, 0, 0), W_EL, 0.015, 0.011), rod(p, W_EL, W_WR, 0.011, 0.009))
    for t in W_TIPS: d = np.minimum(d, rod(p, W_WR, t, 0.0065, 0.0016))
    return np.minimum(d, rod(p, W_WR, W_WR + V(0.022, 0, -0.045), 0.006, 0.0006))
def wing_skin(p):
    x, z = p[:, 0], p[:, 2]; line = [V(0, 0, 0), W_EL, W_WR] + W_TIPS + [W_END]; poly = np.array([(a[0], a[2]) for a in line]); q = np.stack([x, z], 1)
    d = np.full(len(p), 9.0); s = np.ones(len(p))
    for i in range(len(poly)):       # distance to the outline, with its sign
        a, b = poly[i], poly[(i + 1) % len(poly)]; e = b - a; w = q - a; h = np.clip((w @ e) / (e @ e), 0, 1); d = np.minimum(d, length(w - h[:, None] * e))
        c1, c2, c3 = q[:, 1] >= a[1], q[:, 1] < b[1], e[0] * w[:, 1] > e[1] * w[:, 0]; s[(c1 & c2 & c3) | (~c1 & ~c2 & ~c3)] *= -1
    d = d * s; ends = W_TIPS + [W_END]
    for a, b in zip(ends[:-1], ends[1:]):       # the skin hangs in between the fingers
        mid = (a + b) / 2; out = mid - W_WR * 0.9; out /= np.linalg.norm(out); w = np.linalg.norm(a - b); c = mid + out * w * 0.42; d = np.maximum(d, np.hypot(w / 2, w * 0.42) - np.hypot(x - c[0], z - c[2]))
    return d
def d_wing(p):
    sag = -0.010 * np.sin(np.clip(p[:, 0] / 0.6, 0, 1) * np.pi); return np.minimum(wing_bones(p), np.maximum(wing_skin(p), np.abs(p[:, 1] - sag) - 0.0030)) * 0.9
def c_wing(p, n):
    skin = wing_bones(p) > 0.0014; r = length(p - W_WR) / 0.38; c = mix(fill(p, hexc("ff8a1e")), hexc("b01840"), 1.05 - r + 0.25 * (noise(p * 26) - 0.5)); m = np.full(len(p), 6.0)
    c[~skin] = RED * 0.9; m[~skin] = 3; return c, m


# ---------------------------------------------------------------- the wall that breaks: bricks, and what lives behind it
BW, BH, BT = 0.21, 0.075, 0.13                       # a brick with its mortar
def hole_r(a): return 0.60 * (1 + 0.07 * np.sin(3 * a + 1.0) + 0.06 * np.sin(5 * a + 2.0) + 0.04 * np.sin(8 * a))
def cells():                                         # obj_ar_wall makes the same list: the bricks that fall
    out = []
    for j in range(-12, 13):
        for i in range(-7, 8):
            x, y = (i + 0.5 * (j % 2)) * BW, j * BH
            if np.hypot(x, y) < hole_r(np.arctan2(y, x)) - 0.055: out.append((x, y))
    return np.array(out)
CELLS = cells()
BRICK = hexc("a8452c")
def brick_at(p):
    j = np.round(p[:, 1] / BH); off = 0.5 * (j % 2) * BW; i = np.round((p[:, 0] - off) / BW); return i * BW + off, j * BH, i, j
def d_rim(p):                                        # z = 0 is the room's side of the wall, the wall goes to -z
    x, y, i, j = brick_at(p); gone = np.full(len(p), 9.0)
    for cx, cy in CELLS: gone = np.minimum(gone, np.maximum(np.abs(p[:, 0] - cx) - BW / 2, np.abs(p[:, 1] - cy) - BH / 2))
    b = box(np.stack([p[:, 0] - x, p[:, 1] - y, p[:, 2] + BT / 2 - 0.002 - 0.004 * hash3(np.stack([i, j, j * 0], 1))], 1), (BW / 2 - 0.006, BH / 2 - 0.005, BT / 2), 0.006)
    b = np.minimum(b, np.maximum(np.abs(p[:, 2] + BT / 2) - BT / 2 + 0.004, -gone)); r = np.hypot(p[:, 0], p[:, 1]); a = np.arctan2(p[:, 1], p[:, 0])
    edge = r - hole_r(a) - 0.055 - 0.13 * noise(np.stack([np.cos(a) * 3, np.sin(a) * 3, a * 0], 1)) ** 1.4 - 0.02 * noise(p * 30)
    return np.maximum(np.maximum(b, -gone + 0.001), edge) + 0.0012 * noise(p * 90)
def c_rim(p, n):
    x, y, i, j = brick_at(p); inb = np.maximum(np.abs(p[:, 0] - x) - BW / 2 + 0.006, np.abs(p[:, 1] - y) - BH / 2 + 0.005) < 0
    c = BRICK * (0.65 + 0.6 * hash3(np.stack([i, j, i * 0 + 5], 1)))[:, None]; c[~inb] = hexc("a89a86"); return c, np.full(len(p), 2.0)
def d_brick(p): return box(p, (BW / 2 - 0.004, BH / 2 - 0.004, BT / 2), 0.007) + 0.004 * noise(p * 32) - 0.002
def c_brick(p, n):
    c = BRICK * (0.75 + 0.4 * noise(p * 30))[:, None]; c[p[:, 2] > BT / 2 - 0.009] = hexc("c2a47a"); return c, np.full(len(p), 2.0)

GREEN, CREAM = hexc("4f9a5a"), hexc("e6dca0")
N_Z = [0.0, 0.34, 0.60, 1.0, 1.5, 2.2]; N_R = [0.1, 0.098, 0.096, 0.125, 0.19, 0.30]
def ln_neck(p): z = np.clip(p[:, 2], 0.30, 2.2); return np.sqrt(p[:, 0] ** 2 + p[:, 1] ** 2 + (p[:, 2] - z) ** 2) - curve(z, N_Z, N_R)
def ln_head(q):
    d = smin(egg(q - V(0, 0.030, 0.265), (0.112, 0.105, 0.140)), egg(q - V(0, -0.005, 0.120), (0.088, 0.062, 0.120)), 0.07); d = smin(d, egg(q - V(0.040, 0.035, 0.055), (0.030, 0.026, 0.036)), 0.03)
    return smin(d, egg(q - V(0.072, 0.075, 0.215), (0.045, 0.040, 0.055)), 0.03)
LN_EYE = V(0.085, 0.072, 0.205)
def ln_lip(q): return q[:, 1] + 0.030 - 0.5 * np.maximum(q[:, 2] - 0.16, 0) ** 2 + 0.25 * np.maximum(0.05 - q[:, 2], 0)
def d_longneck(p):
    q = mirror(p); d = smin(ln_neck(p), ln_head(q), 0.09); d = smax(d, -ball(q - V(0.046, 0.048, 0.022), 0.011), 0.008); d = np.maximum(d, -np.maximum(np.abs(ln_lip(q)) - 0.0035, q[:, 2] - 0.245))
    for z in np.linspace(0.42, 2.1, 15): d = smin(d, egg(p - V(0, float(curve(np.array([z]), N_Z, N_R)[0]) + 0.004, z), (0.014, 0.030, 0.042)), 0.012)
    return np.minimum(d, ball(q - LN_EYE, 0.041)) * 0.85
def c_longneck(p, n):
    q = mirror(p); r = curve(np.clip(p[:, 2], 0.3, 2.2), N_Z, N_R); up = p[:, 1] / r; c = mix(fill(p, GREEN), hexc("1f5a52"), np.clip(up * 0.6, 0, 0.8)); m = np.full(len(p), 3.0)
    c = mix(c, CREAM, np.clip(-up * 1.5 - 0.35, 0, 0.95)); c = mix(c, hexc("18443e"), np.clip((noise(p * 11 + 3) - 0.58) * 12, 0, 0.65) * (up > -0.1))
    head = p[:, 2] < 0.20; c[head] = mix(c[head], hexc("7cbf6a"), 0.45 - 1.5 * p[head, 2]); lip = (p[:, 2] < 0.24) & (np.abs(ln_lip(q)) < 0.010); c[lip] = mix(c[lip], hexc("2a5a44"), 0.5 + 0 * up[lip])
    e = ball(q - LN_EYE, 0.041) < 0.002; look = unit(V(0.80, 0.10, -0.59)); w = unit(q - LN_EYE); k = (w * look).sum(1); m[e] = 7; c[e] = hexc("fff8e8")
    c[e & (k < 0.30)] = GREEN * 0.9; c[e & (w[:, 1] > 0.50)] = GREEN * 0.8; c[e & (k > 0.76) & (w[:, 1] <= 0.50)] = hexc("c86a14"); c[e & (k > 0.87)] = hexc("0c0604"); c[e & ((w * unit(V(0.62, 0.42, -0.66))).sum(1) > 0.965)] = 1.0
    return c, m
def d_lnjaw(p): q = mirror(p); return np.maximum(smin(egg(q - V(0, -0.040, 0.130), (0.072, 0.034, 0.112)), rod(q, (0.05, -0.03, 0.22), (0, -0.045, 0.15), 0.030), 0.03), q[:, 1] + 0.036 - 0.5 * np.maximum(q[:, 2] - 0.16, 0) ** 2)
def c_lnjaw(p, n): c = fill(p, CREAM * 0.85); c[n[:, 1] > 0.5] = hexc("c85068"); return c, np.full(len(p), 7.0)

def d_ground(p):
    h = -0.35 + 0.10 * np.sin(p[:, 0] * 1.1 + 1) * np.cos(p[:, 2] * 0.7) + 0.055 * p[:, 2] + 0.20 * noise(p * V(.5, 0, .5)) + 0.05 * noise(p * V(3, 0, 3)); return (p[:, 1] - h) * 0.7
def c_ground(p, n): return mix(fill(p, hexc("5f9a34")), hexc("2f6a2c"), noise(p * 2.2) * 1.2 - 0.1), np.full(len(p), 1.0)
def d_fern(p):                                       # a tuft of leaves that arch
    q, k = around(p, 9); turn = 0.8 + 0.5 * hash3(np.stack([k, k * 0, k * 0], 1)); x = q[:, 0]; u = np.clip(x / (0.52 * turn), 0, 1); y = 0.50 * turn * np.sin(u * 2.3) * 0.75
    w = 0.085 * np.sin(np.pi * (0.06 + 0.94 * u)) ** 0.8 * (0.62 + 0.38 * np.abs(np.sin(u * 24)))
    return np.maximum(np.maximum(np.abs(q[:, 1] - y + 1.2 * np.abs(q[:, 2])) * 0.6 - 0.011, np.abs(q[:, 2]) - w), np.maximum(-x, x - 0.52 * turn)) * 0.6
def c_fern(p, n): r = np.hypot(p[:, 0], p[:, 2]); return mix(fill(p, hexc("1f6a28")), hexc("9fd13c"), r * 1.9 - 0.1), np.full(len(p), 1.0)
def d_palm(p):                                       # a jungle tree: trunk and great leaves
    bend = 0.25 * np.clip(p[:, 1] / 3, 0, 1) ** 2; q = p - np.stack([bend, 0 * bend, 0 * bend], 1); d = cone(q, 0.13, 0.075, 3.0) + 0.012 * np.cos(q[:, 1] * 52)
    b, k = around(q - V(0, 3.0, 0), 9, 0.2); s = 0.85 + 0.35 * hash3(np.stack([k, k * 0 + 2, k * 0], 1)); x = b[:, 0]; u = np.clip(x / (1.35 * s), 0, 1); y = 0.42 * np.sin(u * 2.9) - 0.30 * u * u
    w = 0.24 * np.sin(np.pi * (0.05 + 0.95 * u)) ** 0.7 * (0.68 + 0.32 * np.abs(np.sin(u * 18))); leaf = np.maximum(np.maximum(np.abs(b[:, 1] - y + 0.5 * np.abs(b[:, 2])) * 0.7 - 0.024, np.abs(b[:, 2]) - w), np.maximum(-x, x - 1.35 * s))
    return np.minimum(d, leaf) * 0.6
def c_palm(p, n):
    leaf = (p[:, 1] > 2.95) | (np.hypot(p[:, 0] - 0.25, p[:, 2]) > 0.35) & (p[:, 1] > 1.5); c = mix(fill(p, hexc("7a5230")), hexc("4a3018"), 0.5 + 0.5 * np.cos(p[:, 1] * 52)); m = np.full(len(p), 2.0)
    c[leaf] = mix(fill(p[leaf], hexc("2a7a2e")), hexc("a8d848"), np.hypot(p[leaf, 0], p[leaf, 2]) * 0.55); m[leaf] = 1; return c, m
def d_bush(p):
    d = np.full(len(p), 9.0)
    for a, b, c, r in ((0, .3, 0, .45), (.4, .22, .1, .34), (-.42, .2, .05, .36), (.1, .5, -.1, .3), (-.15, .2, .35, .3)): d = smin(d, ball(p - V(a, b, c), r), 0.08)
    return (d + 0.13 * noise(p * 7) + 0.05 * noise(p * 17) - 0.08) * 0.7
def c_bush(p, n): return mix(fill(p, hexc("1e5a28")), hexc("78b838"), p[:, 1] * 0.9 + 0.5 * noise(p * 6) - 0.2), np.full(len(p), 1.0)
def d_far(p):                                        # a whole long neck, far away
    d = egg(p - V(0, 1.05, 0), (0.42, 0.44, 0.80)); q = mirror(p)
    d = smin(d, rod(p, (0, 1.25, -0.6), (0, 2.1, -1.25), 0.20, 0.11), 0.25); d = smin(d, rod(p, (0, 2.1, -1.25), (0, 2.45, -1.45), 0.11, 0.09), 0.1); d = smin(d, egg(p - V(0, 2.48, -1.62), (0.11, 0.10, 0.20)), 0.06)
    d = smin(d, rod(p, (0, 1.1, 0.6), (0, 0.7, 1.4), 0.24, 0.10), 0.25); d = smin(d, rod(p, (0, 0.7, 1.4), (0, 0.75, 2.2), 0.10, 0.02), 0.1)
    for z in (-0.42, 0.42): d = smin(d, rod(q, (0.24, 0.9, z), (0.27, 0.0, z), 0.16, 0.13), 0.12)
    return d * 0.8
def m_sky(): P = np.array([(-.5, -.5, 0), (.5, -.5, 0), (.5, .5, 0), (-.5, -.5, 0), (.5, .5, 0), (-.5, .5, 0)], float); return pack(P, fill(P, (0, 0, 1)), fill(P, (1, 1, 1)), 0.0, np.ones(6))       # the page draws the sky on it
def c_far(p, n): return mix(fill(p, hexc("5a86a0")), hexc("e0d2a0"), -n[:, 1] * 0.7), np.full(len(p), 3.0)


# ---------------------------------------------------------------- the face page: a drawn person and three masks
# 0, 0, 0 is where a real face's own point is (behind the nose); +z looks out of the face
SKIN, HAIR, SHIRT = hexc("e0a070"), hexc("3a1c14"), hexc("2a8a90")
def skull(q):
    d = smin(egg(q - V(0, 0.030, -0.035), (0.082, 0.098, 0.092)), egg(q - V(0, -0.045, -0.004), (0.058, 0.055, 0.060)), 0.05); return smin(d, egg(q - V(0.036, -0.022, 0.030), (0.026, 0.022, 0.022)), 0.03)
def nose(p): return smin(egg(p - V(0, -0.008, 0.060), (0.013, 0.012, 0.014)), rod(p, (0, 0.030, 0.046), (0, -0.004, 0.056), 0.006, 0.009), 0.014)
def cap_(p): return egg(p - V(0, 0.045, -0.045), (0.099, 0.104, 0.106))
def hair(p):
    cap = cap_(p) + 0.006 * np.sin(np.arctan2(p[:, 0], p[:, 2] + 0.04) * 22 + 60 * p[:, 1]) * np.clip(p[:, 1] * 12, 0.3, 1)
    line = 0.066 + 0.030 * np.sin(np.clip(p[:, 0] / 0.07, -1.2, 1.2) * 1.3 + 0.5) - 1.25 * np.maximum(np.abs(p[:, 0]) - 0.055, 0); cap = smax(cap, np.minimum(p[:, 2] - 0.004, line - p[:, 1]), 0.010)
    t = np.full(len(p), 9.0)
    for a, b, r in (((-0.01, 0.118, 0.03), (0.055, 0.105, 0.072), 0.026), ((0.02, 0.120, 0.02), (0.085, 0.085, 0.045), 0.024), ((-0.03, 0.118, 0.02), (-0.058, 0.090, 0.062), 0.022), ((-0.02, 0.135, -0.02), (0.03, 0.160, 0.01), 0.022), ((-0.04, 0.130, -0.03), (-0.045, 0.158, 0.0), 0.018)):
        t = smin(t, rod(p, a, b, r, 0.004), 0.018)
    return smin(cap, t, 0.014)
def smile(p): return np.abs(p[:, 1] + 0.046 - 6.0 * p[:, 0] ** 2)
def d_person(p):
    q = mirror(p); d = smin(skull(q), nose(p), 0.012); ear = smax(egg(q - V(0.083, 0.008, -0.040), (0.012, 0.027, 0.018)), -egg(q - V(0.096, 0.008, -0.034), (0.008, 0.017, 0.010)), 0.004); d = smin(d, ear, 0.008)
    d = smax(d, -egg(q - V(0.033, 0.016, 0.066), (0.021, 0.018, 0.020)), 0.010)                            # where the eyes sit
    return d * 0.9
def c_person(p, n):
    c = fill(p, SKIN); q = mirror(p); rosy = hexc("d8604a"); c = mix(c, rosy, 0.55 * np.exp(-((length(q - V(0.047, -0.020, 0.045)) / 0.022) ** 2))); c = mix(c, rosy, 0.45 * np.exp(-((length(p - V(0, -0.008, 0.074)) / 0.012) ** 2)))
    return c, np.zeros(len(p))
# what has its own colour is a model of its own: its border is as sharp as its form
def one_colour(colour, matter): return lambda p, n: (fill(p, colour), np.full(len(p), float(matter)))
def d_mouth(p): return np.maximum(np.maximum(np.abs(smin(skull(mirror(p)), nose(p), 0.012)) - 0.0006, smile(p) - 0.0012 * np.clip(1.25 - np.abs(p[:, 0]) / 0.024, 0.2, 1)), np.maximum(np.abs(p[:, 0]) - 0.025, -p[:, 2])) * 0.5
def d_lip(p): return egg(p - V(0, -0.0535, 0.0535), (0.017, 0.0045, 0.0045))
def d_hair(p):
    q = mirror(p); brow = np.minimum(rod(q, (0.018, 0.045, 0.056), (0.036, 0.051, 0.051), 0.0040, 0.0044), rod(q, (0.036, 0.051, 0.051), (0.054, 0.043, 0.038), 0.0044, 0.002)); return np.minimum(hair(p), brow) * 0.8
def c_hair(p, n): return mix(fill(p, hexc("4a3426")), hexc("8a6444"), 0.30 + 0.25 * np.sin(np.arctan2(p[:, 0], p[:, 2] + 0.04) * 44 + 60 * p[:, 1])), np.zeros(len(p))
EYE = V(0.033, 0.014, 0.041); EYE_R = 0.0195
def d_eyes(p): return ball(mirror(p) - EYE, EYE_R)
def c_eyes(p, n):
    w = unit(mirror(p) - EYE); k = w[:, 2]; c = fill(p, (0.93, 0.93, 0.92)); c[k > 0.845] = hexc("1a4a30"); c[k > 0.865] = hexc("3f9a5a"); c[k > 0.945] = 0.01; c[(w * unit(V(0.16, 0.26, 0.95))).sum(1) > 0.988] = 1.0; return c, np.full(len(p), 7.0)
def d_lids(p): q = mirror(p) - EYE; return np.maximum(np.abs(length(q) - EYE_R - 0.0014) - 0.0010, np.maximum(-q[:, 1] - 0.001, -q[:, 2] - 0.004))       # the page turns them down over the eyes
def c_lids(p, n): q = mirror(p) - EYE; c = fill(p, SKIN * 0.93); c[q[:, 1] < 0.0022] = HAIR * 0.6; return c, np.zeros(len(p))
def neck_(p): return cone(p - V(0, -0.20, -0.050), 0.055, 0.042, 0.14)
def strings(q): return np.minimum(rod(q, (0.022, -0.185, 0.030), (0.026, -0.255, 0.048), 0.0035), ball(q - V(0.026, -0.262, 0.049), 0.006))
def d_bust(p):
    q = mirror(p); body = smin(egg(p - V(0, -0.33, -0.055), (0.175, 0.16, 0.10)), egg(q - V(0.150, -0.255, -0.055), (0.070, 0.060, 0.065)), 0.07)
    body = np.minimum(body, torus(turned(p - V(0, -0.165, -0.046), 0, 12), 0.062, 0.021)); body = smin(body, egg(p - V(0, -0.175, -0.125), (0.095, 0.055, 0.050)), 0.03); return np.minimum(body + 0.003 * noise(p * 40), strings(q)) * 0.85
def c_bust(p, n):
    q = mirror(p); c = fill(p, SHIRT); c[(np.abs(p[:, 1] + 0.345) < 0.022)] = hexc("f0c040"); c[strings(q) < 0.001] = hexc("f4f0e0"); return c, np.zeros(len(p))

def holes(q, rx=0.023, ry=0.0165, tilt=0.25): w = q - EYE; return np.hypot(w[:, 0] / rx, (w[:, 1] - tilt * w[:, 0]) / ry) * min(rx, ry) - min(rx, ry)
def face_shell(q, off, thick): return np.abs(np.minimum(skull(q), nose(q) + 0.002) - off) - thick
def fox_ear(q): return turned(q - V(0.066, 0.126, 0.060), 2, -18)
def d_fox(p):
    q = mirror(p); d = np.maximum(face_shell(q, 0.008, 0.0028), np.maximum(-(q[:, 1] + 0.028 - 0.30 * q[:, 0]), np.maximum(q[:, 1] - 0.078, -q[:, 2])))
    snout = smin(egg(p - V(0, -0.010, 0.078), (0.026, 0.020, 0.036)), egg(p - V(0, 0.012, 0.066), (0.022, 0.022, 0.018)), 0.02); d = smin(d, np.maximum(snout, -(q[:, 1] + 0.030)), 0.010); return np.maximum(d, -holes(q)) * 0.75
def c_fox(p, n):
    q = mirror(p); c = mix(fill(p, hexc("f0701c")), hexc("c03a10"), q[:, 1] * 9 - 0.2); c = mix(c, hexc("ffc860"), (1 - np.abs(q[:, 0]) / (0.009 * np.clip((0.078 - q[:, 1]) / 0.03, 0.01, 1))) * 4 * np.clip((q[:, 1] - 0.032) / 0.006, 0, 1))
    return mix(c, hexc("fff4e0"), (0.006 + 0.50 * (q[:, 0] - 0.030) - q[:, 1]) / 0.0035 * np.clip((q[:, 0] - 0.008) / 0.006 + np.clip((-0.004 - q[:, 1]) / 0.004, 0, 1), 0, 1)), np.full(len(p), 7.0)
def d_foxrim(p): q = mirror(p); return np.maximum(np.maximum(np.abs(holes(q) - 0.0018) - 0.0024, face_shell(q, 0.0085, 0.0042)), -q[:, 2]) * 0.75
def d_foxnose(p): return egg(p - V(0, 0.000, 0.112), (0.011, 0.009, 0.0085))
def whiskers(q): return np.minimum(np.minimum(rod(q, (0.020, -0.014, 0.088), (0.092, -0.030, 0.078), 0.0011, 0.0006), rod(q, (0.020, -0.012, 0.088), (0.096, -0.012, 0.078), 0.0011, 0.0006)), rod(q, (0.020, -0.010, 0.088), (0.090, 0.006, 0.078), 0.0011, 0.0006))
def d_foxhair(p): return whiskers(mirror(p))
def ear_(e, tri, grow): return smax(np.maximum(tri - 0.0245 - grow, -e[:, 1] - 0.046 - grow), np.abs(e[:, 2] + 2.5 * e[:, 0] ** 2) - 0.012 - grow, 0.006)
def ear_at(p): e = fox_ear(mirror(p)); return e, np.abs(e[:, 0]) * 0.86 + e[:, 1] * 0.50
def d_foxear(p): e, tri = ear_at(p); return smax(ear_(e, tri, 0), -np.maximum(np.maximum(tri - 0.0155, -e[:, 1] - 0.032), 0.004 - e[:, 2]), 0.004) * 0.75
def d_foxinner(p): e, tri = ear_at(p); return np.maximum(np.maximum(tri - 0.0165, -e[:, 1] - 0.033), np.abs(e[:, 2] + 2.5 * e[:, 0] ** 2) - 0.0062) * 0.75
def d_foxtip(p): e, tri = ear_at(p); return np.maximum(smax(ear_(e, tri, 0.0008), -np.maximum(tri - 0.0150, 0.0035 - e[:, 2]), 0.003), 0.018 - e[:, 1]) * 0.75
def royal_eye(q): return holes(q, 0.0235, 0.0155, 0.45)
def jewel(p): return egg(p - V(0, 0.046, 0.064), (0.0085, 0.0125, 0.006))
def d_royal(p):
    q = mirror(p); up = 0.050 + 0.030 * np.clip(q[:, 0] / 0.07, 0, 1.3) ** 1.5; lo = -0.018 - 0.018 * np.cos(np.clip(q[:, 0] / 0.033 - 1, -1, 1.6) * 2.0); d = np.maximum(face_shell(q, 0.008, 0.003), np.maximum(np.maximum(q[:, 1] - up, lo - q[:, 1]), 0.002 - q[:, 2])); return np.maximum(d, -royal_eye(q)) * 0.7
def d_royalgold(p):
    q = mirror(p); up = 0.050 + 0.030 * np.clip(q[:, 0] / 0.07, 0, 1.3) ** 1.5; lo = -0.018 - 0.018 * np.cos(np.clip(q[:, 0] / 0.033 - 1, -1, 1.6) * 2.0); edge = np.maximum(q[:, 1] - up, lo - q[:, 1])
    line = np.minimum(np.abs(royal_eye(q) - 0.0020) - 0.0022, np.abs(edge + 0.0005) * 0.7 - 0.0015)
    for x, y, t in ((0.018, 0.040, 0.3), (0.062, 0.050, 0.9), (0.050, -0.016, -0.5)): w = q - V(x, y, 0); line = np.minimum(line, np.maximum(np.abs(np.hypot(w[:, 0], w[:, 1]) - 0.0062) - 0.0009, 0.003 - np.hypot(w[:, 0] - 0.007 * np.cos(t), w[:, 1] - 0.007 * np.sin(t))))
    return np.maximum(np.maximum(line, face_shell(q, 0.0095, 0.0036)), -q[:, 2]) * 0.6
FEATHERS = ((72, .15), (56, .17), (41, .175), (26, .16), (12, .135))
def feather(q, k, a, l):
    w = q - V(0.030 + 0.010 * k, 0.060 - 0.004 * k, 0.040 - 0.006 * k); t = np.radians(a); u = w[:, 0] * np.cos(t) + w[:, 1] * np.sin(t); v = -w[:, 0] * np.sin(t) + w[:, 1] * np.cos(t) + 1.1 * u * u * (-1 if k < 2 else 1); x = np.clip(u / l, 0, 1); wid = 0.0165 * np.sin(np.pi * (0.10 + 0.88 * x)) ** 0.8
    return np.maximum(np.maximum(np.abs(v) - wid, np.abs(w[:, 2] + 1.3 * u * u - 3 * v * v) - 0.0024 - 0.0016 * (np.abs(v) < 0.0016)), np.maximum(-u, u - l)), u / l, v
def d_feathers(p): q = mirror(p); return np.minimum.reduce([feather(q, k, a, l)[0] for k, (a, l) in enumerate(FEATHERS)]) * 0.7
def c_feathers(p, n):
    q = mirror(p); all_ = [feather(q, k, a, l) for k, (a, l) in enumerate(FEATHERS)]; i = np.argmin([f[0] for f in all_], 0); x = np.choose(i, [f[1] for f in all_]); c = mix(mix(fill(p, hexc("1690c8")), hexc("7a22d0"), (x - 0.15) * 2.0), hexc("ff5aa0"), (x - 0.60) * 4); return mix(c, hexc("ffc840"), (x - 0.80) * 8), np.full(len(p), 6.0)
def visor(q, grow): return np.maximum(np.maximum(np.abs(q[:, 1] - 0.014) - 0.032 - grow + 0.10 * q[:, 0], q[:, 0] - 0.074 - grow), -q[:, 2])
def helm(q): return np.minimum(skull(q), cap_(q))
def d_hero(p):                                       # a helmet with a visor
    q = mirror(p); o = helm(q); d = np.maximum(np.abs(o - 0.016) - 0.005, -visor(q, 0)); return np.maximum(d, -(q[:, 1] + 0.038)) * 0.8
def d_herochin(p): q = mirror(p); o = helm(q); d = smax(np.abs(o - 0.0170) - 0.0070, np.maximum(q[:, 1] + 0.032, -(q[:, 1] + 0.088)), 0.005); d = np.maximum(d, -np.maximum(np.abs(q[:, 1] + 0.058) - 0.008, np.maximum(q[:, 0] - 0.020, -q[:, 2]))); return d * 0.8
def d_heroglass(p): q = mirror(p); return np.maximum(np.abs(helm(q) - 0.0165) - 0.002, visor(q, 0.002)) * 0.8
def c_heroglass(p, n): return mix(fill(p, hexc("0a3a78")), hexc("28b8ff"), (p[:, 1] - 0.014) / 0.050 + 0.45 + p[:, 0] * 2.0), np.full(len(p), 7.0)
def d_herorim(p): q = mirror(p); return np.maximum(np.maximum(np.abs(visor(q, 0.001)) - 0.0035, np.abs(helm(q) - 0.0175) - 0.0055), -q[:, 2]) * 0.8
def d_herored(p):
    q = mirror(p); o = helm(q); fin = np.maximum(np.maximum(np.abs(q[:, 0]) - 0.006, np.hypot(p[:, 1] - 0.03, p[:, 2] + 0.05) - 0.150), -(p[:, 1] - 0.095 - 0.20 * (p[:, 2] - 0.02)))
    return np.minimum(np.maximum(np.maximum(np.abs(o - 0.018) - 0.004, q[:, 0] - 0.022), 0.058 - q[:, 1]), fin) * 0.8
def d_herogold(p): q = mirror(p); e = q - V(0.112, 0.010, -0.045); return np.minimum(drum(np.stack([e[:, 1], e[:, 0], e[:, 2]], 1), 0.026, 0.011, 0.004), rod(q, (0.120, 0.010, -0.045), (0.126, 0.110, -0.075), 0.0035, 0.002)) * 0.8
def d_herotip(p): return ball(mirror(p) - V(0.126, 0.112, -0.076), 0.006)


# ---------------------------------------------------------------- toys to place
def d_robot(p):
    q = mirror(p); d = box(p - V(0, 0.082, 0), (0.036, 0.034, 0.026), 0.010); d = np.minimum(d, box(p - V(0, 0.150, 0), (0.042, 0.028, 0.030), 0.013)); d = np.minimum(d, drum(p - V(0, 0.119, 0), 0.012, 0.008, 0.002))
    d = np.minimum(d, rod(q, (0.018, 0.050, 0), (0.019, 0.016, 0), 0.0085)); d = np.minimum(d, box(q - V(0.020, 0.009, 0.006), (0.015, 0.009, 0.021), 0.007)); d = np.minimum(d, ball(q - V(0.039, 0.106, 0), 0.0115))
    d = np.minimum(d, ball(q - V(0.018, 0.153, 0.027), 0.0105)); d = np.minimum(d, rod(p, (0, 0.176, 0), (0, 0.196, 0), 0.0022)); d = np.minimum(d, ball(p - V(0, 0.200, 0), 0.0065)); e = q - V(0.044, 0.150, 0); d = np.minimum(d, drum(np.stack([e[:, 1], e[:, 0], e[:, 2]], 1), 0.011, 0.006, 0.002))
    d = np.maximum(d, -np.maximum(np.maximum(np.abs(p[:, 1] - 0.136) - 0.0022, np.abs(p[:, 0]) - 0.015), 0.022 - p[:, 2])); return np.minimum(d, box(p - V(0, 0.084, 0.026), (0.020, 0.017, 0.004), 0.003))
def c_robot(p, n):
    q = mirror(p); c = fill(p, hexc("f0a81e")); m = np.full(len(p), 7.0); c[((p[:, 1] < 0.050) & (p[:, 1] > 0.018)) | (np.abs(p[:, 1] - 0.119) < 0.008) | (ball(q - V(0.039, 0.106, 0), 0.0115) < 0.0006)] = hexc("3a4050"); c[p[:, 1] < 0.018] = hexc("d8452a"); c[q[:, 0] > 0.0435] = hexc("d8452a")
    e = ball(q - V(0.018, 0.153, 0.027), 0.0105) < 0.0006; c[e] = hexc("f4fbff"); k = unit(q - V(0.018, 0.153, 0.027))[:, 2]; c[e & (k > 0.80)] = hexc("101828"); c[p[:, 1] > 0.192] = hexc("ff4a30"); m[p[:, 1] > 0.192] = 5; pan = (p[:, 2] > 0.0285) & (np.abs(p[:, 0]) < 0.020) & (np.abs(p[:, 1] - 0.084) < 0.017); c[pan] = hexc("20304a")
    for i, h in enumerate(("40e070", "ffd040", "ff5040")): w = pan & (np.hypot(p[:, 0] - (i - 1) * 0.011, p[:, 1] - 0.090) < 0.0038); c[w] = hexc(h); m[w] = 5
    w = pan & (np.abs(p[:, 1] - 0.077) < 0.002) & (np.abs(p[:, 0]) < 0.014); c[w] = hexc("50d0ff"); m[w] = 5; return c, m
def d_arm(p): return np.minimum(np.minimum(rod(p, (0, 0, 0), (0.006, -0.040, 0), 0.0065), np.maximum(ball(p - V(0.007, -0.048, 0), 0.0125), -box(p - V(0.007, -0.060, 0), (0.0045, 0.014, 0.02)))), ball(p, 0.0085))
def c_arm(p, n): c = fill(p, hexc("3a4050")); c[p[:, 1] < -0.036] = hexc("d8452a"); return c, np.full(len(p), 7.0)
def balls(): return [(i, 0.055 + i * 0.0072, i * 2.4) for i in range(18)]
def ball_at(y, a): r = 0.072 * (1 - (y - 0.05) / 0.165) ** 0.8 + 0.001; return V(r * np.cos(a), y, r * np.sin(a))
def d_toytree(p):
    d = cone(p, 0.016, 0.010, 0.07, 0.003); star = 0.007 * np.cos(np.arctan2(p[:, 2], p[:, 0]) * 9)
    for y, r, h in ((0.040, 0.078, 0.085), (0.088, 0.062, 0.075), (0.132, 0.045, 0.072)): d = np.minimum(d, (cone(p - V(0, y, 0), r, 0.003, h, 0.004) + star * np.clip((y + h - p[:, 1]) / h, 0, 1)) * 0.8)
    for i, y, a in balls(): d = np.minimum(d, ball(p - ball_at(y, a), 0.0062))
    s = p - V(0, 0.212, 0); a = np.arctan2(s[:, 0], s[:, 1]); k = np.abs(((a / (2 * np.pi / 5)) + 0.5) % 1 - 0.5) * 2; r = np.hypot(s[:, 0], s[:, 1]); return np.minimum(d, np.maximum(r - 0.020 + 0.011 * k, np.abs(s[:, 2]) - 0.005 + 0.12 * r) * 0.8)
def c_toytree(p, n):
    c = mix(fill(p, hexc("1a6a3a")), hexc("56b040"), 0.55 * noise(p * 70) + np.hypot(p[:, 0], p[:, 2]) * 7 - 0.1); m = np.full(len(p), 7.0); c[(p[:, 1] < 0.0395)] = hexc("8a5028"); st = p[:, 1] > 0.196; c[st] = hexc("ffcf40"); m[st] = 5
    for i, y, a in balls(): w = ball(p - ball_at(y, a), 0.0062) < 0.0008; c[w] = hexc(("ff5a40", "ffd050", "50c8ff")[i % 3]); m[w] = 5
    return c, m
def d_cube(p): q = p - V(0, 0.05, 0); a = np.sort(np.abs(q), 1); return np.maximum(box(q, (0.05, 0.05, 0.05), 0.006), -np.maximum(a[:, 1] - 0.034, 0.0462 - a[:, 2]))
def c_cube(p, n):
    q = p - V(0, 0.05, 0); a = np.sort(np.abs(q), 1); inn = (a[:, 1] < 0.0345) & (a[:, 2] < 0.049); c = fill(p, hexc("f4f0e4")); c[inn] = np.array([hexc("e0483a"), hexc("2f9a5a"), hexc("2a70c8")])[np.abs(n).argmax(1)[inn]]; return c, np.full(len(p), 7.0)

def d_case(p): q = p - V(0, 0.028, 0); d = box(q, (0.030, 0.027, 0.017), 0.011); d = np.minimum(d, drum(np.stack([q[:, 0], q[:, 2], q[:, 1]], 1), 0.018, 0.0195, 0.003)); return np.minimum(d, box(q - V(-0.030, -0.020, 0), (0.006, 0.006, 0.0125), 0.002))      # a measuring tape's case; the tape comes out at -x
def c_case(p, n):
    q = p - V(0, 0.028, 0); c = fill(p, hexc("f6b41a")); r = np.hypot(q[:, 0], q[:, 1]); side = np.abs(q[:, 2]) > 0.0172; c[side & (r < 0.019)] = hexc("20242c"); c[side & (r < 0.012)] = hexc("e8ecf0"); c[(q[:, 1] > 0.020)] = hexc("20242c"); c[q[:, 0] < -0.0302] = hexc("20242c"); return c, np.full(len(p), 7.0)


# name: distance, colours, the box around it, step, triangles, how far its own shade reaches
SCENES = {
    "dragon": {
        "body": (d_dragon, c_dragon, (-0.10, -0.13, -0.005), (0.10, 0.13, 1.03), 0.0036, 26000, 0.10), "jaw": (d_jaw, c_jaw, (-0.04, -0.05, 0), (0.04, 0, 0.11), 0.0025, 1400, 0.05),
        "wing": (d_wing, c_wing, (-0.02, -0.03, -0.16), (0.68, 0.03, 0.30), 0.0036, 9000, 0.06)},
    "wall": {
        "sky": m_sky, "rim": (d_rim, c_rim, (-0.92, -0.92, -0.145), (0.92, 0.92, 0.014), 0.0085, 16000, 0.12), "brick": (d_brick, c_brick, (-0.12, -0.05, -0.08), (0.12, 0.05, 0.08), 0.006, 500, 0.1),
        "neck": (d_longneck, c_longneck, (-0.33, -0.33, -0.02), (0.33, 0.36, 2.2), 0.0060, 34000, 0.25), "jaw": (d_lnjaw, c_lnjaw, (-0.09, -0.09, 0), (0.09, 0, 0.27), 0.005, 1500, 0.1),
        "ground": (d_ground, c_ground, (-7, -1.6, -11), (7, 0.9, 0.2), 0.08, 6000, 1.0), "fern": (d_fern, c_fern, (-0.72, -0.05, -0.72), (0.72, 0.62, 0.72), 0.013, 5000, 0.25), "palm": (d_palm, c_palm, (-1.5, -0.05, -1.7), (1.9, 3.6, 1.7), 0.032, 9000, 0.8),
        "bush": (d_bush, c_bush, (-0.95, -0.2, -0.6), (0.95, 0.95, 0.8), 0.03, 4500, 0.5), "far": (d_far, c_far, (-0.6, -0.15, -1.95), (0.6, 2.7, 2.3), 0.035, 3500, 0.6)},
    "face": {
        "person": (d_person, c_person, (-0.11, -0.12, -0.15), (0.11, 0.14, 0.09), 0.0020, 18000, 0.05), "hair": (d_hair, c_hair, (-0.13, -0.10, -0.17), (0.13, 0.20, 0.10), 0.0026, 16000, 0.06), "eyes": (d_eyes, c_eyes, (-0.06, -0.01, 0.015), (0.06, 0.04, 0.066), 0.0007, 12000, 0.03),
        "mouth": (d_mouth, one_colour(hexc("6a201c"), 0), (-0.03, -0.055, 0.03), (0.03, -0.03, 0.08), 0.0005, 1500, 0.01), "lip": (d_lip, one_colour(hexc("cf7460"), 7), (-0.02, -0.062, 0.045), (0.02, -0.045, 0.062), 0.0008, 800, 0.01), "neck": (lambda p: neck_(p), one_colour(SKIN * 0.92, 0), (-0.07, -0.27, -0.12), (0.07, -0.02, 0.02), 0.004, 3000, 0.01),
        "lids": (d_lids, c_lids, (-0.06, -0.01, 0.015), (0.06, 0.04, 0.066), 0.0012, 4000, 0.03), "bust": (d_bust, c_bust, (-0.24, -0.40, -0.19), (0.24, -0.05, 0.08), 0.0034, 12000, 0.10),
        "fox": (d_fox, c_fox, (-0.115, -0.05, -0.01), (0.115, 0.10, 0.13), 0.0017, 14000, 0.05), "foxrim": (d_foxrim, one_colour(hexc("2a120c"), 7), (-0.07, -0.02, 0.0), (0.07, 0.05, 0.09), 0.0011, 5000, 0.02), "foxnose": (d_foxnose, one_colour(hexc("180a0a"), 7), (-0.02, -0.02, 0.09), (0.02, 0.02, 0.13), 0.002, 900, 0.02),
        "foxhair": (d_foxhair, one_colour(hexc("fff8f0"), 5), (-0.10, -0.035, 0.07), (0.10, 0.012, 0.095), 0.0007, 2500, 0.01), "foxear": (d_foxear, one_colour(hexc("f0701c"), 7), (-0.13, 0.05, 0.0), (0.13, 0.20, 0.08), 0.0016, 7000, 0.04), "foxinner": (d_foxinner, one_colour(hexc("ffc8a4"), 0), (-0.13, 0.05, 0.0), (0.13, 0.20, 0.08), 0.0016, 2500, 0.02), "foxtip": (d_foxtip, one_colour(hexc("2a120c"), 7), (-0.13, 0.05, 0.0), (0.13, 0.20, 0.08), 0.0014, 3000, 0.02),
        "royal": (d_royal, one_colour(hexc("5a1e96"), 7), (-0.12, -0.05, -0.01), (0.12, 0.11, 0.10), 0.0015, 12000, 0.03), "royalgold": (d_royalgold, one_colour(hexc("e8b040"), 4), (-0.12, -0.05, -0.01), (0.12, 0.11, 0.10), 0.0011, 12000, 0.02), "jewel": (jewel, one_colour(hexc("20e0e0"), 7), (-0.012, 0.03, 0.05), (0.012, 0.062, 0.075), 0.001, 900, 0.02), "feathers": (d_feathers, c_feathers, (-0.22, 0.03, -0.06), (0.22, 0.25, 0.06), 0.0017, 18000, 0.04),
        "hero": (d_hero, one_colour(hexc("e8ecf4"), 7), (-0.14, -0.10, -0.21), (0.14, 0.19, 0.10), 0.0024, 12000, 0.05), "herochin": (d_herochin, one_colour(hexc("3a4460"), 7), (-0.14, -0.10, -0.21), (0.14, 0.0, 0.10), 0.0022, 5000, 0.04), "heroglass": (d_heroglass, c_heroglass, (-0.10, -0.05, -0.01), (0.10, 0.07, 0.10), 0.0017, 5000, 0.02), "herorim": (d_herorim, one_colour(hexc("20283c"), 7), (-0.10, -0.05, -0.01), (0.10, 0.07, 0.10), 0.0013, 6000, 0.02),
        "herored": (d_herored, one_colour(hexc("e03030"), 7), (-0.04, 0.04, -0.21), (0.04, 0.19, 0.11), 0.0018, 5000, 0.03), "herogold": (d_herogold, one_colour(hexc("e8a828"), 4), (-0.14, -0.03, -0.09), (0.14, 0.12, -0.01), 0.0017, 4000, 0.03), "herotip": (d_herotip, one_colour(hexc("ff4030"), 5), (-0.14, 0.10, -0.09), (0.14, 0.125, -0.06), 0.0016, 1000, 0.02)},
    "toys": {
        "robot": (d_robot, c_robot, (-0.06, -0.003, -0.04), (0.06, 0.21, 0.045), 0.0016, 12000, 0.06), "arm": (d_arm, c_arm, (-0.02, -0.066, -0.016), (0.024, 0.012, 0.016), 0.0012, 1800, 0.03), "tree": (d_toytree, c_toytree, (-0.095, -0.003, -0.095), (0.095, 0.236, 0.095), 0.0024, 14000, 0.07),
        "case": (d_case, c_case, (-0.04, -0.003, -0.023), (0.034, 0.060, 0.023), 0.0016, 4000, 0.04), "cube": (d_cube, c_cube, (-0.055, -0.005, -0.055), (0.055, 0.105, 0.055), 0.0022, 3000, 0.06)},
}

def one(job):
    scene, name = job
    if callable(SCENES[scene][name]): return name, SCENES[scene][name]()
    d, c, lo, hi, step, tris, reach = SCENES[scene][name]
    if FAST: step *= 1.5; tris = int(tris * 0.6)
    v, f = mesh(d, lo, hi, step, tris, paint=c); return name, finish(d, v, f, c, reach, e=step * 0.25)

if __name__ == "__main__":
    want = [a for a in sys.argv[1:] if a in SCENES] or list(SCENES); os.makedirs(OUT, exist_ok=True)
    with mp.Pool(max(1, min(6, mp.cpu_count() - 2))) as pool:
        for s in want: save(os.path.join(OUT, s + ".bin"), dict(pool.map(one, [(s, k) for k in SCENES[s]], 1)))
    if "wall" in want: print("bricks that fall:", len(CELLS))
