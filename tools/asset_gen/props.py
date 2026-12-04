"""Garage props.  Each prop is saved as its own .glb with origin on the floor."""
import math
import random
from sdfkit import *
from glb import GlbBuilder
from palette import M

M.update({
    "cone_orange": dict(color=(1.0, 0.25, 0.03), rough=0.5),
    "steel_light": dict(color=(0.75, 0.77, 0.8), rough=0.35, metal=0.7),
    "mat_black": dict(color=(0.03, 0.03, 0.035), rough=0.8),
    "spark": dict(color=(1.0, 0.85, 0.3), rough=0.5),
})


def star5(r, rf, t, m):
    """5-point star in XY (IQ sdStar5), extruded thickness t along Z."""
    k1 = np.array([0.809016994375, -0.587785252292], np.float32)
    k2 = np.array([-k1[0], k1[1]], np.float32)
    k1z, k2z = 0.0, 0.0

    def f(p):
        x = np.abs(p[:, 0]); y = p[:, 1].copy()
        q = np.stack([x, y], 1)
        q = q - 2 * np.maximum(q @ k1, 0)[:, None] * k1
        q = q - 2 * np.maximum(q @ k2, 0)[:, None] * k2
        q[:, 0] = np.abs(q[:, 0])
        q[:, 1] -= r
        ba = np.array([-k1[1] * rf, k1[0] * rf - 1], np.float32)
        h = np.clip((q @ ba) / float(ba @ ba), 0, r)
        dd = q - ba * h[:, None]
        d2 = np.sqrt(np.sum(dd * dd, 1)) * np.sign(q[:, 1] * ba[0] - q[:, 0] * ba[1])
        dz = np.abs(p[:, 2]) - t / 2
        return np.minimum(np.maximum(d2, dz), 0) + np.sqrt(np.maximum(d2, 0) ** 2 + np.maximum(dz, 0) ** 2)
    return Leaf(f, m)


def rep_xy(node, cx, cy, nx, ny):
    """Limited repetition of node in the XY plane (centred grid)."""
    class Rep(Node):
        def eval(self, p):
            q = p.copy()
            ix = np.clip(np.round(q[:, 0] / cx), -(nx // 2), nx // 2)
            iy = np.clip(np.round(q[:, 1] / cy), -(ny // 2), ny // 2)
            q[:, 0] -= ix * cx; q[:, 1] -= iy * cy
            return node.eval(q)
    return Rep()


def hazard(axis_dir=(1, 1, 0), period=0.16):
    """Region with diagonal stripes (negative inside a stripe)."""
    n = np.array(axis_dir, np.float32); n /= np.linalg.norm(n)

    class Haz(Node):
        def eval(self, p):
            s = np.sin((p @ n) * (2 * math.pi / period))
            return s * period / (2 * math.pi), {}
    return Haz()


def save_single(path, name, model, bmin, bmax, h, decimate=0.68, pivot=(0, 0, 0)):
    gb = GlbBuilder(M)
    md = mesh_model(model, bmin, bmax, h, decimate=decimate, name=name)
    gb.add_node(name, md, pivot=pivot)
    gb.save(path)


def save_multi(path, items):
    """items: list of (node_name, model, bmin, bmax, h, pivot)"""
    gb = GlbBuilder(M)
    for name, model, bmin, bmax, h, pivot in items:
        md = mesh_model(model, bmin, bmax, h, decimate=0.5, name=name)
        gb.add_node(name, md, pivot=pivot)
    gb.save(path)

# ---------------------------------------------------------------- props


def lift():
    """Two-post lift, centred on x=0; posts at x=+-1.42.  Carriage height 0.78."""
    Y = "lift_yellow"
    parts = []
    for sx in (-1, 1):
        x = sx * 1.42
        parts.append(rbox(0.34, 2.9, 0.4, 0.06, Y).at(x, 1.45, 0))
        parts.append(rbox(0.6, 0.06, 0.7, 0.025, "steel_dark").at(x, 0.03, 0))
        # carriage block and two arms reaching under the car
        parts.append(rbox(0.42, 0.34, 0.5, 0.06, Y).at(x - sx * 0.02, 0.82, 0))
        for sz in (-1, 1):
            a = v3(x - sx * 0.12, 0.76, sz * 0.12)
            b = v3(sx * 0.5, 0.76, sz * 0.95)
            parts.append(capsule(a, b, 0.055, "steel_dark"))
            parts.append(cyl(0.09, 0.07, "pad_rubber", rr=0.02).at(b + v3(0, 0.05, 0)))
        # piston + hose
        parts.append(cyl(0.05, 1.2, "chrome", rr=0.01).at(x + sx * 0.0, 0.6, -0.26))
        parts.append(capsule((x, 2.2, -0.22), (x, 0.1, -0.24), 0.018, "hose"))
    # overhead beam
    parts.append(rbox(3.2, 0.24, 0.3, 0.07, Y).at(0, 2.95, 0))
    # control box on right post
    parts.append(rbox(0.22, 0.32, 0.16, 0.04, "steel_light").at(1.42 + 0.0, 1.35, 0.26))
    parts.append(sphere(0.035, "taillight").at(1.42, 1.42, 0.35))
    parts.append(sphere(0.035, "drum_green").at(1.42, 1.3, 0.35))
    geom = U(*parts)
    stripes_region = Inter(hazard((1, 1, 0), 0.22), halfspace((0, 1, 0), 0.55, ""))
    top_stripes = Inter(hazard((1, -1, 0), 0.22), halfspace((0, -1, 0), -2.83, ""))
    return Model(geom, [(stripes_region, "hazard_black", [Y]), (top_stripes, "hazard_black", [Y])], ao=0.5, ao_dist=0.1)


def tool_chest():
    R = "tool_red"
    parts = []
    body = rbox(1.0, 1.0, 0.56, 0.05, R).at(0, 0.62, 0)
    top = rbox(1.04, 0.06, 0.6, 0.03, "mat_black").at(0, 1.13, 0)
    parts += [body, top]
    # drawers (front face z=+0.28); top drawer pulled open
    ys = [1.0, 0.86, 0.72, 0.56, 0.36]
    hs = [0.11, 0.11, 0.11, 0.15, 0.2]
    for i, (y, hh) in enumerate(zip(ys, hs)):
        dz = 0.3 if i == 0 else 0.0
        parts.append(rbox(0.9, hh, 0.06, 0.02, "tool_red_dk").at(0, y, 0.27 + dz))
        parts.append(capsule((-0.3, y + hh * 0.2, 0.32 + dz), (0.3, y + hh * 0.2, 0.32 + dz), 0.016, "chrome"))
        if i == 0:
            # open drawer box with tools in it
            parts.append(Sub(rbox(0.86, 0.1, 0.5, 0.015, "tool_red_dk").at(0, y, 0.3),
                             rbox(0.8, 0.12, 0.44, 0.01, "").at(0, y + 0.03, 0.3), material="mat_black"))
            parts.append(capsule((-0.3, y + 0.01, 0.2), (0.0, y + 0.01, 0.32), 0.015, "chrome"))
            parts.append(capsule((0.05, y + 0.01, 0.15), (0.32, y + 0.01, 0.42), 0.014, "steel"))
            parts.append(ellipsoid(0.05, 0.025, 0.025, "tool_blue").at(0.18, y + 0.02, 0.22))
    for sx in (-1, 1):
        for sz in (-1, 1):
            parts.append(sphere(0.05, "rubber").at(sx * 0.42, 0.05, sz * 0.2))
            parts.append(rbox(0.06, 0.06, 0.06, 0.01, "steel_dark").at(sx * 0.42, 0.11, sz * 0.2))
        parts.append(capsule((sx * 0.52, 0.85, -0.15), (sx * 0.52, 0.85, 0.15), 0.02, "chrome"))
        parts.append(capsule((sx * 0.5, 0.85, -0.15), (sx * 0.52, 0.85, -0.15), 0.02, "chrome"))
    # top: coffee mug + rag
    parts.append(tube(0.05, 0.04, 0.11, "mug", rr=0.008).at(0.3, 1.21, -0.1))
    parts.append(cyl(0.042, 0.09, "boot", rr=0.0).at(0.3, 1.2, -0.1))
    parts.append(torus(0.03, 0.01, "mug", axis=2).at(0.36, 1.21, -0.1))
    parts.append(ellipsoid(0.16, 0.03, 0.1, "rag_red").rot(0, 25, 0).at(-0.25, 1.18, 0.0))
    return Model(U(*parts), ao=0.55, ao_dist=0.06)


def wrench(L, m="steel", grip=None):
    """Combination spanner along X, lying in XZ plane (thin in Y)."""
    t = L * 0.06
    handle = rbox(L * 0.72, t, L * 0.1, t * 0.45, m)
    ring = tube(L * 0.11, L * 0.06, t * 1.1, m, rr=t * 0.3).at(-L * 0.4, 0, 0)
    head = cyl(L * 0.13, t * 1.1, m, rr=t * 0.3).at(L * 0.42, 0, 0)
    slot = U(rbox(L * 0.2, t * 3, L * 0.11, 0.0, "").at(L * 0.55, 0, 0), cyl(L * 0.055, t * 3, "").at(L * 0.44, 0, 0))
    g = U(handle, ring, Sub(head, slot, k=t * 0.2), k=L * 0.03)
    if grip:
        g = U(g, rbox(L * 0.36, t * 1.8, L * 0.14, t * 0.8, grip).at(-L * 0.05, 0, 0), k=0.005)
    return g


def hammer():
    handle = round_cone((0, 0, 0), (0, 0.32, 0), 0.022, 0.017, "wood")
    head = rbox(0.17, 0.05, 0.05, 0.012, "steel_dark").at(0.02, 0.33, 0)
    claw = round_cone((-0.04, 0.33, 0), (-0.11, 0.3, 0), 0.02, 0.008, "steel_dark")
    return U(handle, head, claw, k=0.01)


def screwdriver(col):
    h = round_cone((0, 0, 0), (0, 0.11, 0), 0.024, 0.02, col)
    s = capsule((0, 0.1, 0), (0, 0.27, 0), 0.007, "steel")
    return U(h, s, k=0.005)


def pliers():
    a = round_cone((-0.03, 0, 0), (0.0, 0.16, 0), 0.016, 0.012, "tool_blue")
    b = round_cone((0.03, 0, 0), (0.0, 0.16, 0), 0.016, 0.012, "tool_blue")
    j = round_cone((0.0, 0.16, 0), (0.0, 0.24, 0), 0.016, 0.006, "steel_dark")
    return U(a, b, j, k=0.01)


def workbench():
    parts = []
    top = rbox(2.3, 0.09, 0.8, 0.025, "wood").at(0, 0.92, 0)
    parts.append(top)
    for sx in (-1, 1):
        for sz in (-1, 1):
            parts.append(rbox(0.07, 0.88, 0.07, 0.015, "tool_blue").at(sx * 1.05, 0.44, sz * 0.32))
        parts.append(rbox(0.07, 0.06, 0.7, 0.015, "tool_blue").at(sx * 1.05, 0.2, 0))
    parts.append(rbox(2.16, 0.04, 0.66, 0.01, "wood_dk").at(0, 0.24, 0))
    # vise
    vx = 0.75
    parts.append(rbox(0.16, 0.12, 0.22, 0.02, "tool_blue").at(vx, 1.02, 0.25))
    parts.append(rbox(0.2, 0.08, 0.06, 0.015, "steel_dark").at(vx, 1.1, 0.33))
    parts.append(capsule((vx, 1.02, 0.36), (vx, 1.02, 0.5), 0.015, "chrome"))
    parts.append(capsule((vx - 0.08, 1.02, 0.5), (vx + 0.08, 1.02, 0.5), 0.012, "chrome"))
    # things on the bench
    parts.append(wrench(0.3).rot(0, 30, 0).at(-0.3, 0.985, 0.15))
    parts.append(hammer().rot(90, 0, 70).at(0.15, 0.995, 0.0))
    parts.append(cyl(0.09, 0.22, "drum_green", rr=0.02).at(-0.8, 1.08, -0.15))
    parts.append(round_cone((-0.8, 1.19, -0.15), (-0.8, 1.32, -0.06), 0.03, 0.01, "steel"))
    parts.append(rbox(0.3, 0.12, 0.22, 0.03, "tool_red_dk").at(0.25, 1.03, -0.22))
    # radio
    parts.append(rbox(0.32, 0.18, 0.12, 0.04, "drum_blue").at(-0.25, 1.06, -0.25))
    parts.append(cyl(0.05, 0.02, "steel_dark", axis=2).at(-0.33, 1.06, -0.19))
    parts.append(capsule((-0.12, 1.15, -0.28), (0.02, 1.4, -0.3), 0.006, "chrome"))
    # boxes on the lower shelf
    parts.append(rbox(0.5, 0.3, 0.45, 0.02, "cardboard").rot(0, 8, 0).at(-0.6, 0.41, 0))
    parts.append(rbox(0.4, 0.26, 0.4, 0.02, "cardboard").rot(0, -12, 0).at(0.1, 0.39, 0.02))
    parts.append(cyl(0.12, 0.25, "drum_red", rr=0.02).at(0.65, 0.39, 0.05))
    planks = Inter(hazard((0, 0, 1), 0.2), Inter(halfspace((0, -1, 0), -0.9, ""), halfspace((0, 1, 0), 0.98, "")))
    return Model(U(*parts), [(planks, "wood_dk", ["wood"])], ao=0.55, ao_dist=0.06)


def pegboard():
    """Wall pegboard in XY plane (faces +Z), bottom at y=0."""
    board = rbox(2.2, 1.1, 0.04, 0.02, "pegboard").at(0, 0.55, 0)
    frame = Sub(rbox(2.3, 1.2, 0.06, 0.03, "wood_dk").at(0, 0.55, -0.005), rbox(2.18, 1.08, 0.2, 0.01, "").at(0, 0.55, 0))
    parts = [board, frame]
    T = []
    z = 0.035
    for i, L in enumerate([0.36, 0.3, 0.25, 0.2, 0.16]):
        T.append(wrench(L, "steel").rot(90, 0, 90).at(-0.85 + i * 0.1, 0.55, z))
    T.append(hammer().rot(0, 0, 0).at(-0.25, 0.35, z + 0.02))
    T.append(hammer().rot(0, 0, 0).scale(1.2).at(-0.05, 0.3, z + 0.02))
    for i, c in enumerate(["tool_red", "tool_blue", "drum_green", "lift_yellow"]):
        T.append(screwdriver(c).rot(0, 0, 180).at(0.2 + i * 0.09, 0.85, z + 0.02))
    T.append(pliers().rot(0, 0, 180).at(0.65, 0.85, z + 0.02))
    T.append(pliers().rot(0, 0, 180).at(0.8, 0.85, z + 0.02))
    T.append(tube(0.12, 0.09, 0.03, "hose", axis=2).at(0.6, 0.35, z + 0.01))  # coiled hose
    T.append(tube(0.09, 0.065, 0.03, "hose", axis=2).at(0.6, 0.35, z + 0.02))
    T.append(wrench(0.42, "steel", grip="tool_red").rot(90, 0, 90).at(0.92, 0.42, z + 0.02))
    for x in (-0.85, -0.75, -0.65, -0.55, -0.45, -0.25, 0.2, 0.29, 0.38, 0.47, 0.65, 0.8):
        T.append(capsule((x, 0.98, 0.01), (x, 0.98, 0.07), 0.008, "steel"))
    geom = U(U(*parts), U(*T))
    holes = Leaf(lambda p: 0, "")
    hole_grid = rep_xy(cyl(0.012, 0.2, "", axis=2), 0.07, 0.07, 31, 15)
    holes = Xform(hole_grid, offset=v3(0, 0.55, 0))
    return Model(geom, [(holes, "pegboard_hole", ["pegboard"])], ao=0.6, ao_dist=0.04)


def tire(r=0.34, w=0.26):
    t = cyl(r, w, "rubber", rr=w * 0.42, axis=0)
    hole = cyl(r * 0.55, w * 2, "", axis=0)
    t = Sub(t, hole, k=0.02, material="rubber_side")
    t = Sub(t, U(*[torus(r - 0.005, 0.012, "", axis=0).at(x, 0, 0) for x in (-w * 0.18, w * 0.18)]), k=0.006)
    return t


def tire_rack():
    parts = []
    for sz in (-1, 1):
        for sx in (-1, 1):
            parts.append(rbox(0.05, 1.7, 0.05, 0.012, "tool_blue").at(sx * 0.95, 0.85, sz * 0.22))
        for y in (0.35, 1.05):
            parts.append(capsule((-0.95, y, sz * 0.22), (0.95, y, sz * 0.22), 0.025, "tool_blue"))
    # tyres standing in two rows
    for row, y in ((0, 0.385 + 0.0), (1, 1.085)):
        for i in range(5):
            x = -0.72 + i * 0.36
            ang = (i * 7 % 5 - 2) * 3
            parts.append(tire(0.34, 0.25).rot(0, 0, 90 + ang).rot(0, 90, 0).rot(0, 0, 0).at(x, y + 0.0, 0) if False else
                         tire(0.33, 0.25).rot(0, 0, ang).at(x, y + 0.33, 0))
    return Model(U(*parts), ao=0.5, ao_dist=0.08)


def tire_stack(n=3):
    parts = [tire(0.33, 0.25).rot(0, 0, 90).rot(0, i * 25, 0).at(0.02 * (i % 2), 0.125 + i * 0.25, 0.015 * i) for i in range(n)]
    return Model(U(*parts), ao=0.5, ao_dist=0.06)


def loose_tire():
    return Model(tire(0.33, 0.25).at(0, 0.33, 0), ao=0.4, ao_dist=0.05)


def drum(col):
    body = cyl(0.3, 0.88, col, rr=0.04).at(0, 0.44, 0)
    ribs = U(*[torus(0.3, 0.018, col).at(0, y, 0) for y in (0.3, 0.58)])
    lid_rim = torus(0.285, 0.022, "steel").at(0, 0.875, 0)
    bung = cyl(0.04, 0.03, "steel", rr=0.008).at(0.15, 0.885, 0.05)
    geom = U(body, ribs, lid_rim, bung, k=0.01)
    label = Inter(halfspace((0, 0, -1), -0.0, ""), U(rbox(0.6, 0.18, 2, 0.04, "").at(0, 0.44, 0)))
    return Model(geom, [(label, "label_white", [col])], ao=0.5, ao_dist=0.05)


def oil_can():
    body = cyl(0.11, 0.26, "drum_red", rr=0.03).at(0, 0.13, 0)
    shoulder = round_cone((0, 0.25, 0), (0, 0.3, 0), 0.09, 0.04, "drum_red")
    spout = round_cone((0, 0.3, 0), (0.2, 0.42, 0), 0.02, 0.008, "brass")
    handle = Inter(torus(0.08, 0.015, "steel", axis=2).at(-0.1, 0.2, 0), halfspace((1, 0, 0), -0.1, ""))
    label = Inter(halfspace((0, 0, -1), 0.0, ""), rbox(0.5, 0.1, 1, 0.02, "").at(0, 0.13, 0))
    return Model(U(body, shoulder, spout, handle, k=0.012), [(label, "label_yellow", ["drum_red"])], ao=0.5, ao_dist=0.04)


def jerry_can(col):
    body = rbox(0.34, 0.46, 0.17, 0.05, col).at(0, 0.23, 0)
    handle = Sub(rbox(0.22, 0.1, 0.04, 0.02, col).at(-0.03, 0.5, 0), rbox(0.14, 0.05, 0.2, 0.02, "").at(-0.03, 0.5, 0))
    spout = cyl(0.03, 0.06, "steel", rr=0.01).at(0.12, 0.48, 0)
    ridge = U(*[Inter(Displace(rbox(0.34, 0.46, 0.17, 0.05, col).at(0, 0.23, 0), lambda p: -0.01),
                      rbox(0.04, 0.3, 0.4, 0.015, "").rot(0, 0, 45 * s).at(0, 0.22, 0)) for s in (-1, 1)])
    return Model(U(body, handle, spout, ridge, k=0.015), ao=0.5, ao_dist=0.04)


def compressor():
    parts = []
    parts.append(cyl(0.28, 1.0, "tool_red", rr=0.24, axis=0).at(0, 0.42, 0))
    parts.append(rbox(0.36, 0.22, 0.3, 0.05, "steel_dark").at(-0.2, 0.8, 0))
    parts.append(cyl(0.13, 0.14, "steel_light", rr=0.03, axis=2).at(-0.2, 0.82, 0.0))
    parts.append(cyl(0.11, 0.08, "steel", rr=0.02, axis=0).at(0.25, 0.8, 0))
    # pressure gauge
    parts.append(cyl(0.07, 0.04, "chrome", rr=0.012, axis=2).at(0.25, 0.8, 0.1))
    parts.append(cyl(0.058, 0.02, "gauge_face", axis=2).at(0.25, 0.8, 0.12))
    parts.append(capsule((0.25, 0.8, 0.13), (0.27, 0.84, 0.135), 0.006, "taillight"))
    parts.append(capsule((0.25, 0.62, 0.0), (0.25, 0.8, 0.0), 0.02, "steel"))
    # wheels + handle
    for sz in (-1, 1):
        parts.append(cyl(0.12, 0.06, "rubber", rr=0.025, axis=2).at(-0.42, 0.12, sz * 0.24))
        parts.append(cyl(0.05, 0.065, "steel", rr=0.01, axis=2).at(-0.42, 0.12, sz * 0.24))
        parts.append(rbox(0.05, 0.2, 0.05, 0.01, "steel_dark").at(0.4, 0.1, sz * 0.18))
    parts.append(capsule((0.55, 0.55, -0.2), (0.55, 0.55, 0.2), 0.022, "rubber"))
    parts.append(capsule((0.45, 0.42, -0.2), (0.55, 0.55, -0.2), 0.02, "steel"))
    parts.append(capsule((0.45, 0.42, 0.2), (0.55, 0.55, 0.2), 0.02, "steel"))
    # coiled air hose
    for i in range(4):
        parts.append(torus(0.17 - i * 0.005, 0.015, "lift_yellow", axis=1).at(0.1, 0.72 + i * 0.03, -0.08))
    return Model(U(*parts), ao=0.55, ao_dist=0.06)


def creeper():
    parts = [rbox(0.48, 0.06, 1.05, 0.03, "tool_blue").at(0, 0.12, 0),
             rbox(0.4, 0.06, 0.25, 0.03, "pad_rubber").at(0, 0.165, -0.38)]
    for sx in (-1, 1):
        for sz in (-0.42, 0.0, 0.42):
            parts.append(sphere(0.045, "rubber").at(sx * 0.18, 0.045, sz))
    return Model(U(*parts, k=0.01), ao=0.5, ao_dist=0.04)


def cone():
    c = round_cone((0, 0.05, 0), (0, 0.62, 0), 0.16, 0.035, "cone_orange")
    base = rbox(0.42, 0.05, 0.42, 0.02, "cone_orange").at(0, 0.025, 0)
    geom = U(c, base, k=0.03)
    band = Inter(halfspace((0, -1, 0), -0.3, ""), halfspace((0, 1, 0), 0.44, ""))
    return Model(geom, [(band, "label_white", ["cone_orange"])], ao=0.4, ao_dist=0.04)


def wet_floor_sign():
    """Yellow A-frame sign, modelled lying flat (knocked over) – faces +Y."""
    a = rbox(0.42, 0.03, 0.66, 0.02, "label_yellow").at(0, 0.03, 0)
    b = rbox(0.42, 0.03, 0.66, 0.02, "label_yellow").rot(25, 0, 0).at(0, 0.17, -0.03)
    # little slipping figure pictogram (paint)
    fig = U(sphere(0.035, "").at(0.05, 0.05, -0.12), capsule((0.02, 0.05, -0.08), (-0.04, 0.05, 0.05), 0.022, ""),
            capsule((-0.04, 0.05, 0.05), (0.06, 0.05, 0.14), 0.02, ""), capsule((-0.04, 0.05, 0.05), (-0.11, 0.05, 0.13), 0.02, ""))
    tri = Inter(rbox(0.36, 0.2, 0.5, 0.02, "").at(0, 0, 0.0), halfspace((0, -1, 0), -0.04, ""))
    return Model(U(a, b, k=0.0), [(fig, "hazard_black", ["label_yellow"])], ao=0.4, ao_dist=0.05)


def puddle():
    rnd = random.Random(11)
    blobs = [ellipsoid(0.75, 0.03, 0.55, "oil").at(0, 0, 0)]
    for i in range(9):
        a = rnd.uniform(0, 2 * math.pi); r = rnd.uniform(0.35, 0.75)
        blobs.append(ellipsoid(rnd.uniform(0.18, 0.35), 0.03, rnd.uniform(0.15, 0.3), "oil").at(math.cos(a) * r, 0, math.sin(a) * r * 0.75))
    # skid streak where the boot slid
    blobs.append(capsule((0.1, 0, 0.1), (-0.9, 0, 0.95), 0.12, "oil").scale((1, 0.25, 1)))
    # satellite drops
    for i in range(7):
        a = rnd.uniform(0, 2 * math.pi); r = rnd.uniform(1.0, 1.35)
        blobs.append(ellipsoid(0.06, 0.02, 0.05, "oil").at(math.cos(a) * r, 0, math.sin(a) * r * 0.8))
    geom = Inter(U(*blobs, k=0.12), halfspace((0, -1, 0), -0.001, ""))
    return Model(geom, ao=0.0)


def splash():
    """Frozen oil splash: round airborne drops + flat splats."""
    rnd = random.Random(5)
    parts = []
    for i in range(9):
        a = rnd.uniform(-1.2, 1.2); r = rnd.uniform(0.2, 0.55); y = rnd.uniform(0.12, 0.55)
        s = rnd.uniform(0.028, 0.05)
        parts.append(ellipsoid(s, s * 1.15, s, "oil").at(math.cos(a) * r, y, math.sin(a) * r))
    for i in range(6):
        a = rnd.uniform(0, 2 * math.pi); r = rnd.uniform(0.3, 0.7)
        parts.append(ellipsoid(rnd.uniform(0.04, 0.08), 0.012, rnd.uniform(0.03, 0.06), "oil").at(math.cos(a) * r, 0.0, math.sin(a) * r))
    return Model(U(*parts), ao=0.0)


def stars():
    """A single rounded star, faces +Z."""
    return Model(U(star5(0.1, 0.45, 0.03, "star"), k=0.0), ao=0.0)


def big_wrench():
    return Model(wrench(0.7, "chrome", grip="tool_red"), ao=0.3, ao_dist=0.03)


def puff():
    rnd = random.Random(2)
    blobs = [sphere(0.2, "smoke")]
    for i in range(6):
        a = rnd.uniform(0, 2 * math.pi)
        blobs.append(sphere(rnd.uniform(0.1, 0.15), "smoke").at(math.cos(a) * 0.16, rnd.uniform(-0.05, 0.08), math.sin(a) * 0.16))
    return Model(U(*blobs, k=0.06), ao=0.3, ao_dist=0.08)


def bush(seed=1, size=1.0):
    rnd = random.Random(seed)
    blobs = []
    for i in range(10):
        a = rnd.uniform(0, 2 * math.pi); r = rnd.uniform(0, 0.4) * size
        blobs.append(sphere(rnd.uniform(0.22, 0.34) * size, "hedge").at(math.cos(a) * r, (0.3 + rnd.uniform(0, 0.25)) * size, math.sin(a) * r))
    return Model(U(*blobs, k=0.12 * size), ao=0.8, ao_dist=0.2)


def tree():
    rnd = random.Random(4)
    trunk = round_cone((0, 0, 0), (0.05, 1.6, 0), 0.16, 0.1, "trunk")
    blobs = []
    for i in range(12):
        a = rnd.uniform(0, 2 * math.pi); r = rnd.uniform(0.2, 0.9)
        blobs.append(sphere(rnd.uniform(0.45, 0.7), "hedge").at(math.cos(a) * r, 2.2 + rnd.uniform(-0.3, 0.7), math.sin(a) * r))
    return Model(U(trunk, U(*blobs, k=0.3), k=0.1), ao=0.8, ao_dist=0.4)


def shelf():
    parts = []
    for sx in (-1, 1):
        for sz in (-1, 1):
            parts.append(rbox(0.05, 2.0, 0.05, 0.012, "steel_light").at(sx * 0.9, 1.0, sz * 0.22))
    for y in (0.15, 0.75, 1.35, 1.95):
        parts.append(rbox(1.86, 0.04, 0.5, 0.012, "steel_light").at(0, y, 0))
    rnd = random.Random(8)
    # boxes, cans, spare parts
    parts.append(rbox(0.5, 0.36, 0.4, 0.02, "cardboard").at(-0.55, 0.35, 0))
    parts.append(rbox(0.4, 0.28, 0.38, 0.02, "cardboard").rot(0, 10, 0).at(0.05, 0.31, 0.02))
    for i in range(4):
        parts.append(cyl(0.07, 0.2, ["drum_blue", "drum_red", "drum_green", "drum_blue"][i], rr=0.015).at(0.45 + i * 0.13, 0.27, 0.05))
    parts.append(tire(0.28, 0.2).rot(0, 0, 90).at(-0.45, 0.89, 0))
    parts.append(tire(0.28, 0.2).rot(0, 0, 90).at(-0.45, 1.09, 0))
    parts.append(ellipsoid(0.12, 0.12, 0.06, "headlight").at(0.15, 0.89, 0.05))
    parts.append(torus(0.12, 0.02, "chrome", axis=2).at(0.15, 0.89, 0.08))
    parts.append(capsule((0.35, 0.82, 0.0), (0.82, 0.86, 0.05), 0.05, "chrome"))  # exhaust
    parts.append(rbox(0.36, 0.22, 0.32, 0.02, "cardboard").rot(0, -8, 0).at(-0.6, 1.48, 0))
    parts.append(rbox(0.3, 0.18, 0.3, 0.02, "cardboard").at(-0.6, 1.68, 0.02))
    for i in range(5):
        parts.append(cyl(0.05, 0.14, "label_yellow" if i % 2 else "drum_red", rr=0.012).at(0.0 + i * 0.12, 1.44, 0.08))
    parts.append(cyl(0.12, 0.06, "hubcap", rr=0.02, axis=2).rot(-15, 0, 0).at(0.7, 1.5, 0.0))
    parts.append(cyl(0.12, 0.06, "hubcap", rr=0.02, axis=2).rot(-15, 0, 0).at(0.7, 1.62, -0.05))
    parts.append(rbox(0.5, 0.3, 0.4, 0.02, "cardboard").at(-0.4, 2.12, 0))
    parts.append(cyl(0.18, 0.24, "drum_blue", rr=0.03).at(0.45, 2.09, 0))
    return Model(U(*parts), [(Inter(halfspace((0, 0, -1), -0.0, ""), rbox(0.3, 0.07, 1, 0.01, "").at(-0.55, 0.38, 0)), "cardboard_tape", ["cardboard"])], ao=0.5, ao_dist=0.06)


def floor_jack():
    parts = [rbox(0.3, 0.12, 0.8, 0.03, "tool_red").at(0, 0.12, 0),
             capsule((0, 0.18, -0.35), (0, 0.9, -0.75), 0.025, "steel_dark"),
             capsule((-0.08, 0.9, -0.75), (0.08, 0.9, -0.75), 0.03, "rubber"),
             cyl(0.08, 0.04, "steel_dark", rr=0.01).rot(20, 0, 0).at(0, 0.24, 0.3),
             round_cone((0, 0.15, 0.0), (0, 0.22, 0.3), 0.06, 0.04, "tool_red_dk")]
    for sx in (-1, 1):
        for z in (-0.3, 0.32):
            parts.append(cyl(0.05, 0.04, "steel_dark", rr=0.01, axis=0).at(sx * 0.17, 0.05, z))
    return Model(U(*parts), ao=0.5, ao_dist=0.05)


def hubcap():
    return Model(U(ellipsoid(0.2, 0.05, 0.2, "hubcap"), sphere(0.04, "chrome").at(0, 0.04, 0), k=0.01), ao=0.3, ao_dist=0.03)


def sign_board(w, h, col, frame="wood_dk"):
    b = rbox(w, h, 0.06, 0.03, col).at(0, 0, 0)
    f = rbox(w + 0.12, h + 0.12, 0.05, 0.03, frame).at(0, 0, -0.03)
    return Model(U(b, f), ao=0.4, ao_dist=0.03)


def lamp():
    """Hanging fluorescent lamp: housing + glowing tube, hangs from y=0 down."""
    parts = [rbox(1.3, 0.08, 0.22, 0.03, "steel_light").at(0, -0.6, 0),
             capsule((-0.6, -0.66, 0), (0.6, -0.66, 0), 0.04, "headlight"),
             capsule((-0.5, -0.56, 0), (-0.5, 0, 0), 0.006, "steel_dark"),
             capsule((0.5, -0.56, 0), (0.5, 0, 0), 0.006, "steel_dark")]
    return Model(U(*parts), ao=0.3, ao_dist=0.03)


def street_lamp():
    parts = [cyl(0.1, 0.2, "steel_dark", rr=0.03).at(0, 0.1, 0), round_cone((0, 0, 0), (0, 3.2, 0), 0.07, 0.05, "steel_dark"),
             capsule((0, 3.2, 0), (0, 3.25, 0.4), 0.045, "steel_dark"), ellipsoid(0.2, 0.08, 0.2, "steel_dark").at(0, 3.25, 0.5),
             ellipsoid(0.15, 0.06, 0.15, "headlight").at(0, 3.2, 0.5)]
    return Model(U(*parts, k=0.04), ao=0.3, ao_dist=0.05)


def hydrant():
    parts = [cyl(0.12, 0.5, "drum_red", rr=0.03).at(0, 0.25, 0), ellipsoid(0.13, 0.1, 0.13, "drum_red").at(0, 0.5, 0),
             cyl(0.15, 0.05, "drum_red", rr=0.015).at(0, 0.05, 0), cyl(0.04, 0.3, "drum_red", rr=0.015, axis=0).at(0, 0.35, 0),
             sphere(0.03, "drum_red").at(0, 0.62, 0)]
    return Model(U(*parts, k=0.03), ao=0.5, ao_dist=0.05)


ALL = {
    "lift": (lift, (-1.8, -0.02, -0.5), (1.8, 3.1, 0.5), 0.012),
    "tool_chest": (tool_chest, (-0.62, -0.01, -0.36), (0.62, 1.36, 0.72), 0.008),
    "workbench": (workbench, (-1.22, -0.01, -0.45), (1.22, 1.45, 0.62), 0.009),
    "pegboard": (pegboard, (-1.2, -0.08, -0.06), (1.2, 1.2, 0.14), 0.006),
    "tire_rack": (tire_rack, (-1.05, -0.01, -0.33), (1.05, 1.81, 0.33), 0.01),
    "tire_stack": (lambda: tire_stack(3), (-0.4, -0.01, -0.4), (0.4, 0.8, 0.45), 0.008),
    "tire_loose": (loose_tire, (-0.2, -0.01, -0.4), (0.2, 0.7, 0.4), 0.008),
    "drum_blue": (lambda: drum("drum_blue"), (-0.36, -0.01, -0.36), (0.36, 0.95, 0.36), 0.009),
    "drum_red": (lambda: drum("drum_red"), (-0.36, -0.01, -0.36), (0.36, 0.95, 0.36), 0.009),
    "oil_can": (oil_can, (-0.15, -0.01, -0.15), (0.25, 0.46, 0.15), 0.005),
    "jerry_can": (lambda: jerry_can("drum_green"), (-0.22, -0.01, -0.13), (0.22, 0.6, 0.13), 0.006),
    "compressor": (compressor, (-0.62, -0.01, -0.36), (0.62, 1.0, 0.36), 0.008),
    "creeper": (creeper, (-0.3, -0.01, -0.58), (0.3, 0.24, 0.58), 0.007),
    "cone": (cone, (-0.25, -0.01, -0.25), (0.25, 0.7, 0.25), 0.007),
    "wet_floor_sign": (wet_floor_sign, (-0.26, -0.01, -0.4), (0.26, 0.35, 0.4), 0.006),
    "puddle": (puddle, (-1.6, -0.06, -1.3), (1.6, 0.06, 1.4), 0.012),
    "splash": (splash, (-0.7, -0.02, -0.7), (0.7, 0.6, 0.7), 0.006),
    "star": (stars, (-0.13, -0.13, -0.04), (0.13, 0.13, 0.04), 0.004),
    "big_wrench": (big_wrench, (-0.42, -0.06, -0.14), (0.45, 0.06, 0.14), 0.006),
    "puff": (puff, (-0.4, -0.3, -0.4), (0.4, 0.35, 0.4), 0.012),
    "bush": (lambda: bush(1, 1.0), (-0.9, -0.01, -0.9), (0.9, 1.0, 0.9), 0.02),
    "bush2": (lambda: bush(7, 1.3), (-1.2, -0.01, -1.2), (1.2, 1.3, 1.2), 0.025),
    "tree": (tree, (-1.8, -0.01, -1.8), (1.8, 3.8, 1.8), 0.03),
    "shelf": (shelf, (-1.0, -0.01, -0.3), (1.0, 2.3, 0.3), 0.009),
    "floor_jack": (floor_jack, (-0.25, -0.01, -0.85), (0.25, 1.0, 0.5), 0.008),
    "hubcap": (hubcap, (-0.23, -0.06, -0.23), (0.23, 0.1, 0.23), 0.005),
    "sign_green": (lambda: sign_board(1.9, 0.6, "sign_green"), (-1.05, -0.4, -0.08), (1.05, 0.4, 0.08), 0.008),
    "sign_white": (lambda: sign_board(1.2, 0.7, "sign_white", "tool_red"), (-0.7, -0.45, -0.08), (0.7, 0.45, 0.08), 0.008),
    "lamp": (lamp, (-0.75, -0.75, -0.15), (0.75, 0.05, 0.15), 0.008),
    "street_lamp": (street_lamp, (-0.3, -0.01, -0.3), (0.3, 3.4, 0.75), 0.012),
    "hydrant": (hydrant, (-0.22, -0.01, -0.22), (0.22, 0.68, 0.22), 0.006),
}

if __name__ == "__main__":
    import sys, os
    out = sys.argv[1]
    names = sys.argv[2:] or list(ALL)
    for n in names:
        fn, bmin, bmax, h = ALL[n]
        save_single(os.path.join(out, f"prop_{n}.glb"), n, fn(), bmin, bmax, h)
