"""Models out of formulas: a distance function becomes triangles with normals, colours and soft shade. Used by make_models.py.

Needs numpy and scikit-image. A model is a function d(p) -> distance in meters for an array of points (n, 3).
"""
import heapq
import numpy as np
from skimage.measure import marching_cubes


# ---------------------------------------------------------------- shapes
def length(v): return np.sqrt((v * v).sum(-1))
def unit(v): return v / np.maximum(length(v)[..., None], 1e-9)
def V(*a): return np.array(a, float)
def box(p, half, r=0.0):
    q = np.abs(p) - np.array(half) + r
    return length(np.maximum(q, 0)) + np.minimum(q.max(-1), 0) - r
def ball(p, r): return length(p) - r
def egg(p, r):
    r = np.array(r, float); k = length(p / r)
    return k * (k - 1) / np.maximum(length(p / (r * r)), 1e-6)
def rod(p, a, b, ra, rb=None):
    a, b = np.array(a, float), np.array(b, float)
    h = np.clip(((p - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
    return length(p - a - h[:, None] * (b - a)) - (ra if rb is None else ra + (rb - ra) * h)
def drum(p, r, h, e=0.0):           # a cylinder along y, h: half its height
    q = np.stack([np.hypot(p[:, 0], p[:, 2]) - r + e, np.abs(p[:, 1]) - h + e], 1)
    return length(np.maximum(q, 0)) + np.minimum(q.max(-1), 0) - e
def cone(p, r0, r1, h, e=0.0):      # along y from 0 (r0) to h (r1)
    q = np.hypot(p[:, 0], p[:, 2]); k = (r1 - r0) / h; c = 1 / np.sqrt(1 + k * k)
    side = (q - r0 - k * p[:, 1]) * c + e; cap = np.abs(p[:, 1] - h / 2) - h / 2 + e
    return length(np.maximum(np.stack([side, cap], 1), 0)) + np.minimum(np.maximum(side, cap), 0) - e
def torus(p, R, r):                 # lies flat
    return np.hypot(np.hypot(p[:, 0], p[:, 2]) - R, p[:, 1]) - r
def smin(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k / 4
def smax(a, b, k): return -smin(-a, -b, k)
def turned(p, axis, deg):           # the points as the turned thing sees them
    c, s = np.cos(np.radians(deg)), np.sin(np.radians(deg)); q = p.copy(); i, j = [(1, 2), (2, 0), (0, 1)][axis]
    q[:, i] = c * p[:, i] + s * p[:, j]; q[:, j] = -s * p[:, i] + c * p[:, j]
    return q
def around(p, n, off=0.0):          # n copies around y: the points in the copy's own frame (its middle at +x), and which copy
    a = np.arctan2(p[:, 2], p[:, 0]) - off; w = 2 * np.pi / n; k = np.round(a / w); b = a - k * w; r = np.hypot(p[:, 0], p[:, 2])
    return np.stack([r * np.cos(b), p[:, 1], r * np.sin(b)], 1), (k % n).astype(int)

def hash3(i): 
    i = np.asarray(i).astype(np.int64); h = (i[..., 0] * 374761393 + i[..., 1] * 668265263 + i[..., 2] * 2147483647) & 0xffffffff
    h = ((h ^ (h >> 13)) * 1274126177) & 0xffffffff
    return ((h ^ (h >> 16)) & 0xffffff) / float(0xffffff)
def noise(p):
    i = np.floor(p); f = p - i; f = f * f * (3 - 2 * f); r = 0
    for x in (0, 1):
        for y in (0, 1):
            for z in (0, 1):
                w = np.abs(1 - x - f[:, 0]) * np.abs(1 - y - f[:, 1]) * np.abs(1 - z - f[:, 2])
                r = r + w * hash3(i + [x, y, z])
    return r
def fbm(p, n=3):
    r, a = 0, 0.5
    for _ in range(n): r = r + a * noise(p); p = p * 2.03 + 11.3; a *= 0.5
    return r
def rocky(p, size=1.0, seed=0):     # flat faces like broken stone: 0 to about 1
    q = p / size + seed * 7.1; i = np.floor(q); best = np.full(len(p), 9.0); second = best.copy()
    for x in (-1, 0, 1):
        for y in (-1, 0, 1):
            for z in (-1, 0, 1):
                c = i + [x, y, z]
                o = c + np.stack([hash3(c), hash3(c + 31), hash3(c + 57)], 1); d = length(o - q)
                second = np.minimum(second, np.maximum(d, best)); best = np.minimum(best, d)
    return second - best


# ---------------------------------------------------------------- triangles
def mesh(d, lo, hi, step, tris=None, longest=None, paint=None):
    """The surface of d inside the box lo..hi, as points and triangles; with tris, made lighter until about so many are left"""
    lo, hi = np.array(lo, float), np.array(hi, float)
    n = np.maximum(np.ceil((hi - lo) / step).astype(int) + 1, 3)
    axes = [lo[i] + np.arange(n[i]) * step for i in range(3)]
    vol = np.empty(n, np.float32)
    yz = np.stack(np.meshgrid(axes[1], axes[2], indexing="ij"), -1).reshape(-1, 2)
    for s in range(0, n[0], 8):
        xs = axes[0][s:s + 8]
        p = np.concatenate([np.repeat(xs, len(yz))[:, None], np.tile(yz, (len(xs), 1))], 1)
        vol[s:s + 8] = d(p).reshape(len(xs), n[1], n[2])
    v, f, _, _ = marching_cubes(vol, 0.0, spacing=(step,) * 3)
    v = v + lo
    f = f[:, ::-1]                   # counterclockwise from outside
    for _ in range(2):
        g = slope(d, v, step * 0.4); v -= unit(g) * np.clip(d(v), -step, step)[:, None]
    a, b, c = v[f[:, 0]], v[f[:, 1]], v[f[:, 2]]
    if (np.einsum("ij,ij->i", np.cross(b - a, c - a), slope(d, (a + b + c) / 3, step * 0.5)) > 0).mean() < 0.5: f = f[:, ::-1]
    if tris and len(f) > tris:
        keep = None
        if paint:       # where two colours meet, the small triangles stay: the border stays sharp
            col, mat = paint(v, unit(slope(d, v, step * 0.25))); col = np.sqrt(np.clip(col, 0, 1)); mat = np.broadcast_to(mat, len(v)); keep = np.zeros(len(v), bool)
            for a, b in ((0, 1), (1, 2), (2, 0)):
                i, j = f[:, a], f[:, b]; w = (np.abs(col[i] - col[j]).max(1) > 0.13) | (mat[i] != mat[j]); keep[i[w]] = True; keep[j[w]] = True
        v, f = lighter(v, f, tris, longest or step * 14, keep)
    return v, f

def slope(d, p, e):
    n = len(p); q = np.concatenate([p + [e, 0, 0], p - [e, 0, 0], p + [0, e, 0], p - [0, e, 0], p + [0, 0, e], p - [0, 0, e]])
    r = d(q).reshape(6, n)
    return np.stack([r[0] - r[1], r[2] - r[3], r[4] - r[5]], 1) / (2 * e)

def lighter(v, f, want, longest, keep=None):
    """Garland and Heckbert's edge collapse, plain"""
    v = [tuple(x) for x in v]; n = len(v); P = np.array(v)
    a, b, c = P[f[:, 0]], P[f[:, 1]], P[f[:, 2]]; N = np.cross(b - a, c - a); area = length(N); N = unit(N)
    pl = np.concatenate([N, -(N * a).sum(1)[:, None]], 1); K = np.einsum("ij,ik->ijk", pl, pl) * area[:, None, None]
    Q = np.zeros((n, 4, 4))
    for k in range(3): np.add.at(Q, f[:, k], K)
    iu = np.triu_indices(4); Q = [tuple(q[iu]) for q in Q]       # 10 numbers each
    faces = [list(map(int, t)) for t in f]; of = [set() for _ in range(n)]
    for i, t in enumerate(faces):
        for k in t: of[k].add(i)
    stamp = [0] * n; alive = [True] * n; heap = []
    def cost(q, p):
        x, y, z = p
        return q[0]*x*x + 2*q[1]*x*y + 2*q[2]*x*z + 2*q[3]*x + q[4]*y*y + 2*q[5]*y*z + 2*q[6]*y + q[7]*z*z + 2*q[8]*z + q[9]
    L2 = longest * longest
    def push(i, j):
        if keep is not None and keep[i] and keep[j]: return
        p, r = v[i], v[j]; l = (p[0]-r[0])**2 + (p[1]-r[1])**2 + (p[2]-r[2])**2
        if l > L2: return
        q = tuple(x + y for x, y in zip(Q[i], Q[j])); m = ((p[0]+r[0])/2, (p[1]+r[1])/2, (p[2]+r[2])/2)
        if keep is not None and (keep[i] or keep[j]):
            w = p if keep[i] else r; heapq.heappush(heap, (max(cost(q, w), 0) + l * 1e-9, i, j, stamp[i], stamp[j], w)); return
        cs = [(cost(q, w), w) for w in (p, r, m)]
        a11, a12, a13, b1, a22, a23, b2, a33, b3, _ = q
        det = a11*(a22*a33-a23*a23) - a12*(a12*a33-a23*a13) + a13*(a12*a23-a22*a13)
        if abs(det) > 1e-14:
            x = -(b1*(a22*a33-a23*a23) - a12*(b2*a33-a23*b3) + a13*(b2*a23-a22*b3)) / det
            y = -(a11*(b2*a33-a23*b3) - b1*(a12*a33-a23*a13) + a13*(a12*b3-b2*a13)) / det
            z = -(a11*(a22*b3-b2*a23) - a12*(a12*b3-b2*a13) + b1*(a12*a23-a22*a13)) / det
            if (x-m[0])**2 + (y-m[1])**2 + (z-m[2])**2 < l: cs.append((cost(q, (x, y, z)), (x, y, z)))
        e, w = min(cs)
        heapq.heappush(heap, (max(e, 0) + l * 1e-9, i, j, stamp[i], stamp[j], w))
    seen = set()
    for t in faces:
        for k in range(3):
            i, j = t[k], t[(k+1) % 3]; e = (min(i, j), max(i, j))
            if e not in seen: seen.add(e); push(*e)
    left = len(faces)
    def nrm(p, q, r):
        ax, ay, az = q[0]-p[0], q[1]-p[1], q[2]-p[2]; bx, by, bz = r[0]-p[0], r[1]-p[1], r[2]-p[2]
        return ay*bz-az*by, az*bx-ax*bz, ax*by-ay*bx
    while left > want and heap:
        _, i, j, si, sj, w = heapq.heappop(heap)
        if not (alive[i] and alive[j]) or stamp[i] != si or stamp[j] != sj: continue
        both = of[i] & of[j]
        ni = {k for t in of[i] for k in faces[t]}; nj = {k for t in of[j] for k in faces[t]}
        if len(ni & nj) != len(both) + 2: continue
        bad = False
        for k, other in ((i, j), (j, i)):
            for t in of[k] - both:
                p = [v[x] for x in faces[t]]; q = [w if x == k else v[x] for x in faces[t]]; o, m = nrm(*p), nrm(*q)
                dot = o[0]*m[0]+o[1]*m[1]+o[2]*m[2]; lo = o[0]**2+o[1]**2+o[2]**2; lm = m[0]**2+m[1]**2+m[2]**2
                if dot <= 0 or dot * dot < 0.12 * lo * lm: bad = True; break
            if bad: break
        if bad: continue
        if keep is not None and keep[j]: keep[i] = True
        v[i] = w; Q[i] = tuple(x + y for x, y in zip(Q[i], Q[j])); alive[j] = False; stamp[i] += 1
        for t in both:
            for k in faces[t]: of[k].discard(t)
            faces[t] = None; left -= 1
        for t in of[j]:
            faces[t] = [i if x == j else x for x in faces[t]]; of[i].add(t)
        for k in {k for t in of[i] for k in faces[t]} - {i}: push(i, k)
    use = sorted({k for t in faces if t for k in t}); new = {k: m for m, k in enumerate(use)}
    return np.array([v[k] for k in use]), np.array([[new[k] for k in t] for t in faces if t])

_dirs = None
def shade(d, p, n, reach, rays=40):
    """How much of the sky a point sees past its own model: 0 to 1"""
    global _dirs
    if _dirs is None:
        k = np.arange(rays) + 0.5; z = 1 - 2 * k / rays; a = np.pi * (1 + 5 ** 0.5) * k; r = np.sqrt(1 - z * z); _dirs = np.stack([r * np.cos(a), z, r * np.sin(a)], 1)
    got = np.zeros(len(p)); all_ = np.zeros(len(p)); o = p + n * reach * 0.02
    for w in _dirs:
        c = n @ w; m = np.maximum(c, 0); t = np.full(len(p), reach * 0.03); open_ = np.ones(len(p))
        for _ in range(7):
            h = d(o + w * t[:, None]); open_ = np.minimum(open_, np.clip(h / (t * 0.35) + 0.15, 0, 1)); t = np.minimum(t + np.maximum(h, reach * 0.06), reach)
        got += open_ * m; all_ += m
    return got / np.maximum(all_, 1e-6)

def finish(d, v, f, paint, reach=0.5, e=0.004, flat=None, ao=True):
    """Corners ready for GameMaker: position, normal and matter, colour and shade. paint(p, n) -> (n, 3) colours, (n,) matter 0 to 7"""
    n = unit(slope(d, v, e))
    s = shade(d, v, n, reach) if ao else np.ones(len(v))
    p = v[f].reshape(-1, 3); nn = n[f].reshape(-1, 3); ss = s[f].reshape(-1)
    fn = np.repeat(unit(np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])), 3, 0)
    sharp = (nn * fn).sum(1) < (0.72 if flat is None else flat); nn[sharp] = fn[sharp]
    col, mat = paint(p, nn)
    return pack(p, nn, col, mat, ss)

def pack(p, n, col, mat, s):
    mat = np.repeat(np.median(np.broadcast_to(mat, len(p)).reshape(-1, 3), axis=1), 3)      # one matter for the whole triangle
    out = np.zeros(len(p), dtype=[("p", "<f4", 3), ("n", "u1", 4), ("c", "u1", 4)])
    out["p"] = p; out["n"][:, :3] = np.clip((n * 0.5 + 0.5) * 255 + 0.5, 0, 255); out["n"][:, 3] = np.clip(np.broadcast_to(mat, len(p)) * 32 + 16, 0, 255)
    out["c"][:, :3] = np.clip(np.sqrt(np.clip(col, 0, 1)) * 255 + 0.5, 0, 255); out["c"][:, 3] = np.clip(s * 255, 0, 255)
    return out

def save(path, models):
    """models: {name: corners}. File: u32 how many; for each a name of 16 bytes, u32 first byte, u32 corners; then the corners, 20 bytes each"""
    head = 4 + 24 * len(models); at = head; h = np.uint32(len(models)).tobytes(); body = b""
    for k, c in models.items():
        h += k.encode().ljust(16, b"\0") + np.uint32(at).tobytes() + np.uint32(len(c)).tobytes(); body += c.tobytes(); at += c.nbytes
    open(path, "wb").write(h + body)
    print(path.replace("\\", "/").split("/")[-1], round(at / 1e6, 2), "MB", {k: len(c) // 3 for k, c in models.items()})
