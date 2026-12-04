"""Tiny signed-distance-field modelling kit for Loose Nuts V001 visual prototype.

Models are described as trees of SDF primitives combined with smooth CSG.
Each leaf carries a material name.  A model is meshed per material with
marching cubes so material seams follow clean curves, normals come from the
analytic field gradient (perfectly smooth shading) and a cheap SDF ambient
occlusion term is baked into the vertex colours.

Only numpy / scikit-image / fast_simplification are required.
"""
from __future__ import annotations

import math
import numpy as np
from skimage.measure import marching_cubes

try:
    import fast_simplification
except Exception:  # pragma: no cover
    fast_simplification = None

BIG = 1e3

# ---------------------------------------------------------------- vector utils

def v3(x, y=None, z=None):
    if y is None:
        return np.asarray(x, dtype=np.float32)
    return np.array([x, y, z], dtype=np.float32)


def rot_x(deg):
    a = math.radians(deg); c, s = math.cos(a), math.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]], dtype=np.float32)


def rot_y(deg):
    a = math.radians(deg); c, s = math.cos(a), math.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]], dtype=np.float32)


def rot_z(deg):
    a = math.radians(deg); c, s = math.cos(a), math.sin(a)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]], dtype=np.float32)


def euler(x=0, y=0, z=0):
    """Rotation applied X, then Y, then Z (extrinsic)."""
    return rot_z(z) @ rot_y(y) @ rot_x(x)


def _len(p):
    return np.sqrt(np.sum(p * p, axis=-1))


def smin(a, b, k):
    if k <= 0:
        return np.minimum(a, b)
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return b * (1 - h) + a * h - k * h * (1 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)

# ---------------------------------------------------------------- node classes


class Node:
    """Base SDF node.  eval(p) -> (d, {material: score})  (score: lower wins)."""

    def eval(self, p):
        raise NotImplementedError

    def dist(self, p):
        return self.eval(p)[0]

    # convenience transforms ------------------------------------------------
    def at(self, x, y=0.0, z=0.0):
        return Xform(self, offset=v3(x, y, z) if np.isscalar(x) else v3(x))

    def rot(self, x=0, y=0, z=0):
        return Xform(self, rot=euler(x, y, z))

    def scale(self, s):
        return Xform(self, scale=s)

    def mat(self, name):
        return Remat(self, name)


class Leaf(Node):
    def __init__(self, fn, material):
        self.fn = fn
        self.material = material

    def eval(self, p):
        d = self.fn(p)
        return d, {self.material: d}


class Remat(Node):
    def __init__(self, child, material):
        self.child, self.material = child, material

    def eval(self, p):
        d, _ = self.child.eval(p)
        return d, {self.material: d}


class Xform(Node):
    """Place child: world = R @ (scale*local) + offset."""

    def __init__(self, child, offset=None, rot=None, scale=1.0):
        self.child = child
        self.offset = v3(0, 0, 0) if offset is None else offset
        self.R = np.eye(3, dtype=np.float32) if rot is None else rot
        self.s = scale

    def eval(self, p):
        q = (p - self.offset) @ self.R  # inverse rotation (R orthonormal)
        if np.isscalar(self.s):
            d, m = self.child.eval(q / self.s)
            return d * self.s, {k: v * self.s for k, v in m.items()}
        s = np.asarray(self.s, dtype=np.float32)
        d, m = self.child.eval(q / s)
        f = float(np.min(s))
        return d * f, {k: v * f for k, v in m.items()}

    def at(self, x, y=0.0, z=0.0):
        off = v3(x, y, z) if np.isscalar(x) else v3(x)
        return Xform(self.child, self.offset + off, self.R, self.s)

    def rot(self, x=0, y=0, z=0):
        R = euler(x, y, z)
        return Xform(self.child, R @ self.offset, R @ self.R, self.s)


def _merge_scores(a, b):
    out = dict(a)
    for k, v in b.items():
        out[k] = np.minimum(out[k], v) if k in out else v
    return out


class Union(Node):
    def __init__(self, children, k=0.0):
        self.children = [c for c in children if c is not None]
        self.k = k

    def eval(self, p):
        d, m = self.children[0].eval(p)
        for c in self.children[1:]:
            d2, m2 = c.eval(p)
            d = smin(d, d2, self.k)
            m = _merge_scores(m, m2)
        return d, m


class Sub(Node):
    """a minus b.  If `material` is given the cut surface gets it."""

    def __init__(self, a, b, k=0.0, material=None):
        self.a, self.b, self.k, self.material = a, b, k, material

    def eval(self, p):
        da, ma = self.a.eval(p)
        db, mb = self.b.eval(p)
        d = smax(da, -db, self.k)
        if self.material:
            ma = {k: np.maximum(v, -db) for k, v in ma.items()}
            ma = _merge_scores(ma, {self.material: np.abs(db) + np.minimum(da, 0) - 1e-4})
        return d, ma


class Inter(Node):
    def __init__(self, a, b, k=0.0):
        self.a, self.b, self.k = a, b, k

    def eval(self, p):
        da, ma = self.a.eval(p)
        db, _ = self.b.eval(p)
        return smax(da, db, self.k), {k: np.maximum(v, db) for k, v in ma.items()}


class Shell(Node):
    def __init__(self, child, t):
        self.child, self.t = child, t

    def eval(self, p):
        d, m = self.child.eval(p)
        return np.abs(d) - self.t, m


class Displace(Node):
    """Add a procedural displacement fn(p)->delta (keep it small & smooth)."""

    def __init__(self, child, fn):
        self.child, self.fn = child, fn

    def eval(self, p):
        d, m = self.child.eval(p)
        return d + self.fn(p), m


class Bend(Node):
    """Bend around Z axis along X (domain warp, approximate)."""

    def __init__(self, child, k):
        self.child, self.k = child, k

    def eval(self, p):
        k = self.k
        c, s = np.cos(k * p[:, 0]), np.sin(k * p[:, 0])
        q = np.stack([c * p[:, 0] - s * p[:, 1], s * p[:, 0] + c * p[:, 1], p[:, 2]], axis=1)
        return self.child.eval(q)


class Mirror(Node):
    """Mirror across the YZ plane (x -> |x|)."""

    def __init__(self, child, axis=0):
        self.child, self.axis = child, axis

    def eval(self, p):
        q = p.copy()
        q[:, self.axis] = np.abs(q[:, self.axis])
        return self.child.eval(q)

# ---------------------------------------------------------------- primitives


def sphere(r, m):
    return Leaf(lambda p: _len(p) - r, m)


def ellipsoid(rx, ry, rz, m):
    r = v3(rx, ry, rz)

    def f(p):
        k0 = _len(p / r)
        k1 = _len(p / (r * r))
        return k0 * (k0 - 1.0) / np.maximum(k1, 1e-6)
    return Leaf(f, m)


def rbox(sx, sy, sz, r, m):
    """Rounded box, full sizes sx,sy,sz, corner radius r."""
    b = v3(sx / 2 - r, sy / 2 - r, sz / 2 - r)

    def f(p):
        q = np.abs(p) - b
        return _len(np.maximum(q, 0)) + np.minimum(np.max(q, axis=1), 0) - r
    return Leaf(f, m)


def capsule(a, b, r, m):
    a, b = v3(a), v3(b)
    ba = b - a
    bb = float(ba @ ba)

    def f(p):
        pa = p - a
        h = np.clip((pa @ ba) / bb, 0, 1)
        return _len(pa - h[:, None] * ba) - r
    return Leaf(f, m)


def round_cone(a, b, r1, r2, m):
    """Tapered capsule from a (radius r1) to b (radius r2)  (IQ)."""
    a, b = v3(a), v3(b)
    ba = b - a
    l2 = float(ba @ ba)
    rr = r1 - r2
    a2 = l2 - rr * rr
    il2 = 1.0 / l2

    def f(p):
        pa = p - a
        y = pa @ ba
        z = y - l2
        xv = pa * l2 - y[:, None] * ba
        x2 = np.sum(xv * xv, axis=1)
        y2 = y * y * l2
        z2 = z * z * l2
        k = np.sign(rr) * rr * rr * x2
        out = np.empty_like(y)
        c1 = np.sign(z) * a2 * z2 > k
        c2 = np.sign(y) * a2 * y2 < k
        out[c1] = np.sqrt(x2[c1] + z2[c1]) * il2 - r2
        c2b = c2 & ~c1
        out[c2b] = np.sqrt(x2[c2b] + y2[c2b]) * il2 - r1
        c3 = ~c1 & ~c2
        out[c3] = (np.sqrt(x2[c3] * a2 * il2) + y[c3] * rr) * il2 - r1
        return out
    return Leaf(f, m)


def cyl(r, h, m, rr=0.0, axis=1):
    """Capped cylinder along axis (0=x,1=y,2=z), full height h, edge round rr."""

    def f(p):
        ax = p[:, axis]
        rad = _len(np.delete(p, axis, axis=1))
        dx = rad - (r - rr)
        dy = np.abs(ax) - (h / 2 - rr)
        return np.minimum(np.maximum(dx, dy), 0) + _len(np.stack([np.maximum(dx, 0), np.maximum(dy, 0)], 1)) - rr
    return Leaf(f, m)


def torus(R, r, m, axis=1):
    def f(p):
        ax = p[:, axis]
        rad = _len(np.delete(p, axis, axis=1))
        return np.sqrt((rad - R) ** 2 + ax * ax) - r
    return Leaf(f, m)


def tube(R, r, h, m, rr=0.0, axis=1):
    """Hollow cylinder (ring) outer R inner r."""
    def f(p):
        ax = p[:, axis]
        rad = _len(np.delete(p, axis, axis=1))
        dr = np.abs(rad - (R + r) / 2) - ((R - r) / 2 - rr)
        dy = np.abs(ax) - (h / 2 - rr)
        return np.minimum(np.maximum(dr, dy), 0) + _len(np.stack([np.maximum(dr, 0), np.maximum(dy, 0)], 1)) - rr
    return Leaf(f, m)


def halfspace(normal, offset, m):
    n = v3(normal); n = n / np.linalg.norm(n)
    return Leaf(lambda p: p @ n - offset, m)


def U(*children, k=0.0):
    return Union(list(children), k)

# ---------------------------------------------------------------- meshing


class Model:
    """geometry Node + ordered paint overrides [(region Node, material)]."""

    def __init__(self, geom, paints=None, ao=0.6, ao_dist=0.05):
        self.geom = geom
        self.paints = paints or []
        self.ao = ao
        self.ao_dist = ao_dist


def _eval_chunked(node, pts, chunk=400_000):
    ds, ms = [], []
    for i in range(0, len(pts), chunk):
        d, m = node.eval(pts[i:i + chunk])
        ds.append(d); ms.append(m)
    d = np.concatenate(ds)
    keys = set().union(*[m.keys() for m in ms])
    out = {}
    for k in keys:
        parts = []
        for m, dd in zip(ms, ds):
            parts.append(m[k] if k in m else np.full_like(dd, BIG))
        out[k] = np.concatenate(parts)
    return d, out


def _dist_chunked(node, pts, chunk=400_000):
    return np.concatenate([node.eval(pts[i:i + chunk])[0] for i in range(0, len(pts), chunk)])


def _region_fields(model, pts, d, scores):
    mats = sorted(scores.keys())
    for paint in model.paints:
        pm = paint[1]
        if pm not in mats:
            mats.append(pm)
    r = {}
    for m in mats:
        s = scores.get(m, np.full_like(d, BIG))
        others = [scores[k] for k in scores if k != m]
        if others:
            r[m] = s - np.min(np.stack(others), axis=0)
        else:
            r[m] = np.full_like(d, -BIG)
    for paint in model.paints:
        region, pm = paint[0], paint[1]
        only = paint[2] if len(paint) > 2 else None
        R = _dist_chunked(region, pts)
        targets = [m for m in mats if m != pm and (only is None or m in only)]
        if not targets:
            continue
        if only is None:
            r[pm] = np.minimum(r[pm], R)
        else:
            src = np.min(np.stack([r[m] for m in targets]), axis=0)
            r[pm] = np.minimum(r[pm], np.maximum(R, src))
        for m in targets:
            r[m] = np.maximum(r[m], -R)
    return r


def mesh_model(model, bmin, bmax, h, decimate=0.0, verbose=True, name=""):
    """Return {material: (verts, normals, ao, faces)}."""
    bmin, bmax = v3(bmin), v3(bmax)
    n = np.ceil((bmax - bmin) / h).astype(int) + 1
    xs = [bmin[i] + np.arange(n[i], dtype=np.float32) * h for i in range(3)]
    X, Y, Z = np.meshgrid(*xs, indexing="ij")
    pts = np.stack([X.ravel(), Y.ravel(), Z.ravel()], 1).astype(np.float32)
    d, scores = _eval_chunked(model.geom, pts)
    regions = _region_fields(model, pts, d, scores)
    out = {}
    total = 0
    for m, r in regions.items():
        field = np.maximum(d, r).reshape(n)
        if field.min() >= 0 or field.max() <= 0:
            continue
        try:
            verts, faces, _, _ = marching_cubes(field, 0.0, spacing=(h, h, h), allow_degenerate=False)
        except (ValueError, RuntimeError):
            continue
        verts = verts.astype(np.float32) + bmin
        faces = faces.astype(np.int64)
        if decimate > 0 and fast_simplification is not None and len(faces) > 2000:
            verts, faces = fast_simplification.simplify(verts, faces.astype(np.int32), target_reduction=decimate)
            verts = verts.astype(np.float32); faces = faces.astype(np.int64)
        dv = _dist_chunked(model.geom, verts)
        # drop triangles buried well inside the solid (material region caps)
        keep = ~np.all(dv[faces] < -1.2 * h, axis=1)
        faces = faces[keep]
        if len(faces) == 0:
            continue
        used = np.unique(faces)
        remap = -np.ones(len(verts), dtype=np.int64); remap[used] = np.arange(len(used))
        verts = verts[used]; faces = remap[faces]
        nrm = gradient(model.geom, verts, h * 0.5)
        # orient faces to match the field gradient
        a, b, c = verts[faces[:, 0]], verts[faces[:, 1]], verts[faces[:, 2]]
        gn = np.cross(b - a, c - a)
        fn = nrm[faces].sum(1)
        flip = np.sum(gn * fn, 1) < 0
        faces[flip] = faces[flip][:, [0, 2, 1]]
        ao = bake_ao(model, verts, nrm)
        out[m] = (verts, nrm, ao, faces)
        total += len(faces)
    if verbose:
        print(f"  meshed {name or 'model'}: grid {tuple(n)}  tris {total}  mats {list(out.keys())}")
    return out


def gradient(node, p, e):
    ex = v3(e, 0, 0); ey = v3(0, e, 0); ez = v3(0, 0, e)
    g = np.stack([
        _dist_chunked(node, p + ex) - _dist_chunked(node, p - ex),
        _dist_chunked(node, p + ey) - _dist_chunked(node, p - ey),
        _dist_chunked(node, p + ez) - _dist_chunked(node, p - ez)], 1)
    ln = np.maximum(_len(g), 1e-9)[:, None]
    return (g / ln).astype(np.float32)


def bake_ao(model, p, n):
    if model.ao <= 0:
        return np.ones(len(p), dtype=np.float32)
    occ = np.zeros(len(p), dtype=np.float32)
    w = 1.0
    for i in range(1, 6):
        hh = model.ao_dist * i / 5.0
        dd = _dist_chunked(model.geom, p + n * hh)
        occ += w * np.maximum(hh - dd, 0) / model.ao_dist
        w *= 0.7
    return np.clip(1.0 - model.ao * occ * 2.2, 0.25, 1.0).astype(np.float32)
