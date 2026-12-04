"""Gameplay props for the first playable prototype ("The Oil Change").

Same SDF technique as props.py.  Multi-part props (lift, gate, drain caddy,
lift button) are saved as several nodes in one .glb so Godot can animate the
moving parts.  Every node's origin is given by its pivot; the floor is y=0.
"""
import math
import random
from sdfkit import *
from glb import GlbBuilder
from palette import M
from props import hazard, M as _PM  # noqa: F401  (props adds extra palette entries)

M.update({
    "screen": dict(color=(0.02, 0.16, 0.17), rough=0.15),
    "screen_line": dict(color=(0.25, 0.95, 0.85), rough=0.2),
    "screen_warn": dict(color=(1.0, 0.62, 0.1), rough=0.2),
    "button_red": dict(color=(0.85, 0.05, 0.04), rough=0.25),
    "button_green": dict(color=(0.1, 0.7, 0.2), rough=0.25),
    "grip": dict(color=(0.03, 0.03, 0.04), rough=0.7),
    "gate_red": dict(color=(0.85, 0.06, 0.06), rough=0.35),
    "gate_white": dict(color=(0.95, 0.93, 0.9), rough=0.35),
    "caddy_red": dict(color=(0.85, 0.12, 0.1), rough=0.35),
})


def save_nodes(path, items, decimate=0.6):
    """items: list of (node_name, model, bmin, bmax, h, pivot, parent)"""
    gb = GlbBuilder(M)
    for name, model, bmin, bmax, h, pivot, parent in items:
        md = mesh_model(model, bmin, bmax, h, decimate=decimate, name=name) if model else None
        gb.add_node(name, md, pivot=pivot, parent=parent,
                    parent_pivot=gb.pivot_of(parent) if parent else None)
    gb.save(path)


# ---------------------------------------------------------------- lift

POST_X = 1.72        # posts further apart than V001's lift: forgiving parking
ARM_Y = 0.14         # arm height when lowered (under the car's sills)


def lift_posts():
    Y = "lift_yellow"
    parts = []
    for sx in (-1, 1):
        x = sx * POST_X
        parts.append(rbox(0.34, 2.7, 0.4, 0.06, Y).at(x, 1.35, 0))
        parts.append(rbox(0.66, 0.06, 0.76, 0.025, "steel_dark").at(x, 0.03, 0))
        parts.append(cyl(0.07, 0.12, "steel_dark", rr=0.02).at(x, 2.76, 0))
        # hydraulic hose down the back of the post
        parts.append(capsule((x + sx * 0.05, 2.4, -0.23), (x + sx * 0.05, 0.1, -0.25), 0.02, "hose"))
    # floor cover plate joining the posts (drive over it)
    parts.append(rbox(POST_X * 2 - 0.3, 0.035, 0.5, 0.015, "steel_dark").at(0, 0.0175, 0))
    geom = U(*parts)
    stripes = Inter(hazard((1, 1, 0), 0.22), halfspace((0, 1, 0), 0.55, ""))
    top = Inter(hazard((1, -1, 0), 0.22), halfspace((0, -1, 0), -2.45, ""))
    plate = Inter(hazard((1, 0, 1), 0.25), halfspace((0, 1, 0), 0.04, ""))
    return Model(geom, [(stripes, "hazard_black", [Y]), (top, "hazard_black", [Y]),
                        (plate, "lift_yellow", ["steel_dark"])], ao=0.5, ao_dist=0.1)


def lift_carriage():
    """Both carriages + swing arms at their lowered height (moves in +Y)."""
    Y = "lift_yellow"
    parts = []
    for sx in (-1, 1):
        x = sx * POST_X
        parts.append(rbox(0.44, 0.36, 0.52, 0.06, Y).at(x - sx * 0.02, ARM_Y + 0.12, 0))
        for sz in (-1, 1):
            a = v3(x - sx * 0.14, ARM_Y, sz * 0.12)
            b = v3(sx * 0.55, ARM_Y, sz * 0.98)
            parts.append(capsule(a, b, 0.055, "steel_dark"))
            parts.append(cyl(0.1, 0.07, "pad_rubber", rr=0.02).at(b + v3(0, 0.05, 0)))
        parts.append(cyl(0.05, 0.5, "chrome", rr=0.01).at(x, ARM_Y + 0.42, -0.27))
    return Model(U(*parts), ao=0.5, ao_dist=0.06)


def lift_button_base():
    parts = [cyl(0.26, 0.08, "steel_dark", rr=0.03).at(0, 0.04, 0),
             rbox(0.2, 0.95, 0.2, 0.05, "lift_yellow").at(0, 0.5, 0),
             rbox(0.36, 0.26, 0.3, 0.06, "steel_light").at(0, 1.05, 0)]
    # little "up/down" arrow plates on the front
    parts.append(rbox(0.08, 0.05, 0.02, 0.01, "label_white").at(-0.1, 1.05, 0.155))
    parts.append(rbox(0.08, 0.05, 0.02, 0.01, "label_white").at(0.1, 1.05, 0.155))
    geom = U(*parts, k=0.02)
    stripes = Inter(hazard((1, 1, 0), 0.16), halfspace((0, 1, 0), 0.45, ""))
    return Model(geom, [(stripes, "hazard_black", ["lift_yellow"])], ao=0.5, ao_dist=0.05)


def lift_button_cap():
    collar = cyl(0.12, 0.05, "steel", rr=0.015).at(0, 0.025, 0)
    dome = Inter(ellipsoid(0.15, 0.1, 0.15, "button_red").at(0, 0.05, 0), halfspace((0, -1, 0), -0.05, ""), k=0.01)
    return Model(U(collar, dome, k=0.02), ao=0.3, ao_dist=0.03)


# ---------------------------------------------------------------- scanner

def scanner():
    """Handheld diagnostic scanner, screen facing +Y, held along X."""
    Y = "lift_yellow"
    body = rbox(0.46, 0.09, 0.3, 0.045, Y)
    bumper = U(*[sphere(0.06, "grip").at(sx * 0.21, 0, sz * 0.13) for sx in (-1, 1) for sz in (-1, 1)])
    grips = U(*[capsule((sx * 0.25, -0.01, -0.09), (sx * 0.25, -0.01, 0.09), 0.05, "grip") for sx in (-1, 1)])
    ant = capsule((0.14, 0.02, -0.15), (0.2, 0.05, -0.34), 0.016, "steel_dark")
    ball = sphere(0.035, "taillight").at(0.205, 0.055, -0.35)
    btns = U(*[sphere(0.022, c).at(0.16, 0.05, z) for c, z in (("button_red", 0.07), ("button_green", -0.01))])
    geom = U(U(body, bumper, grips, k=0.02), ant, ball, btns, k=0.01)
    screen = rbox(0.24, 0.2, 0.17, 0.02, "").at(-0.04, 0.05, 0.0)
    lines = U(*[rbox(0.16 - i * 0.03, 0.3, 0.012, 0.004, "").at(-0.06 - i * 0.015, 0.05, -0.05 + i * 0.035) for i in range(3)])
    warn = sphere(0.025, "").at(0.035, 0.05, 0.055)
    paints = [(screen, "screen", [Y]), (lines, "screen_line", ["screen"]), (warn, "screen_warn", ["screen"])]
    return Model(geom, paints, ao=0.45, ao_dist=0.03)


def scanner_dock():
    """Floor-standing charging stand; the scanner rests on the cradle at y~1.02."""
    parts = [cyl(0.3, 0.07, "steel_dark", rr=0.025).at(0, 0.035, 0),
             capsule((0, 0.05, -0.05), (0, 0.86, -0.08), 0.055, "steel"),
             rbox(0.6, 0.1, 0.42, 0.04, "tool_blue").rot(-25, 0, 0).at(0, 0.93, 0.0),
             rbox(0.6, 0.12, 0.05, 0.02, "tool_blue").rot(-25, 0, 0).at(0, 0.95, 0.21)]
    parts.append(sphere(0.04, "button_green").at(0.22, 0.9, 0.2))
    parts.append(capsule((0, 0.86, -0.08), (0.0, 0.12, -0.3), 0.018, "hose"))
    return Model(U(*parts, k=0.02), ao=0.5, ao_dist=0.05)


def analysis_console():
    """Rolling diagnostic computer, faces +Z."""
    B = "tool_blue"
    parts = [rbox(0.8, 0.9, 0.5, 0.05, B).at(0, 0.6, 0),
             rbox(0.84, 0.05, 0.54, 0.02, "mat_black").at(0, 1.07, 0),
             rbox(0.62, 0.05, 0.24, 0.02, "steel_dark").rot(12, 0, 0).at(0, 1.12, 0.12),     # keyboard
             capsule((0, 1.1, -0.15), (0, 1.38, -0.17), 0.04, "steel_dark"),
             rbox(0.82, 0.56, 0.08, 0.05, "steel_light").rot(-8, 0, 0).at(0, 1.62, -0.1)]
    for sx in (-1, 1):
        for sz in (-1, 1):
            parts.append(sphere(0.055, "rubber").at(sx * 0.32, 0.06, sz * 0.18))
        parts.append(capsule((sx * 0.43, 0.95, -0.2), (sx * 0.43, 0.95, 0.2), 0.02, "chrome"))
    # coiled cable to the car
    parts.append(tube(0.12, 0.09, 0.04, "hose", axis=0).at(0.43, 0.6, 0.0))
    parts.append(sphere(0.035, "button_green").at(0.3, 0.98, 0.26))
    parts.append(sphere(0.035, "lift_yellow").at(0.2, 0.98, 0.26))
    geom = U(*parts)
    scr = rbox(0.72, 0.46, 0.4, 0.03, "").rot(-8, 0, 0).at(0, 1.62, -0.02)
    car = U(rbox(0.36, 0.08, 0.4, 0.03, "").rot(-8, 0, 0).at(-0.08, 1.56, 0.0),
            rbox(0.2, 0.08, 0.4, 0.03, "").rot(-8, 0, 0).at(-0.08, 1.63, 0.0))
    bars = U(*[rbox(0.035, 0.06 + 0.05 * i, 0.4, 0.008, "").rot(-8, 0, 0).at(0.18 + i * 0.05, 1.53 + 0.025 * i, 0.0) for i in range(3)])
    drop = sphere(0.04, "").at(0.25, 1.74, -0.02)
    drawers = U(*[rbox(0.7, 0.012, 2, 0.0, "").at(0, y, 0) for y in (0.45, 0.72)])
    paints = [(scr, "screen", ["steel_light"]), (car, "screen_line", ["screen"]),
              (bars, "screen_line", ["screen"]), (drop, "screen_warn", ["screen"]),
              (drawers, "tool_red_dk" if False else "steel_dark", [B])]
    return Model(geom, paints, ao=0.55, ao_dist=0.06)


# ---------------------------------------------------------------- oil change

def caddy_base():
    """Oil drain caddy: tank on castors with a telescopic tube (bowl is separate)."""
    R = "caddy_red"
    parts = [cyl(0.3, 0.42, R, rr=0.1).at(0, 0.38, 0),
             torus(0.3, 0.02, "steel").at(0, 0.38, 0),
             capsule((0, 0.55, 0), (0, 1.0, 0), 0.04, "steel"),
             capsule((0.2, 0.5, 0.0), (0.42, 1.05, 0.0), 0.022, "chrome")]  # push handle
    for i in range(4):
        a = i * math.pi / 2 + math.pi / 4
        p = (math.cos(a) * 0.3, 0.07, math.sin(a) * 0.3)
        parts.append(cyl(0.06, 0.045, "rubber", rr=0.015, axis=0).at(*p))
        parts.append(capsule((p[0] * 0.7, 0.18, p[2] * 0.7), (p[0], 0.1, p[2]), 0.022, "steel_dark"))
    parts.append(cyl(0.04, 0.05, "steel", rr=0.01).at(0.2, 0.62, 0.1))
    geom = U(*parts, k=0.02)
    label = Inter(halfspace((0, 0, -1), 0.0, ""), rbox(1, 0.12, 1, 0.03, "").at(0, 0.38, 0))
    return Model(geom, [(label, "label_yellow", [R])], ao=0.5, ao_dist=0.05)


def caddy_bowl():
    """Funnel bowl on the inner tube; pivot at its bottom (y=0)."""
    tube_ = capsule((0, 0.0, 0), (0, 0.55, 0), 0.03, "chrome")
    bowl = Sub(round_cone((0, 0.55, 0), (0, 0.72, 0), 0.08, 0.3, "lift_yellow"),
               round_cone((0, 0.62, 0), (0, 0.8, 0), 0.04, 0.27, ""), k=0.01, material="oil")
    rim = torus(0.29, 0.02, "lift_yellow").at(0, 0.72, 0)
    return Model(U(tube_, bowl, rim, k=0.02), ao=0.4, ao_dist=0.04)


def spill(seed):
    """Fresh oil spill, a flat irregular blob (no skid streak)."""
    rnd = random.Random(seed)
    # Modelled 3x thicker than it should look, so marching cubes keeps a clean
    # top surface; the game flattens it (OilSpills scales y by 1/3).
    blobs = [ellipsoid(0.62, 0.09, 0.5, "oil")]
    for i in range(8):
        a = rnd.uniform(0, 2 * math.pi); r = rnd.uniform(0.3, 0.62)
        blobs.append(ellipsoid(rnd.uniform(0.16, 0.3), 0.09, rnd.uniform(0.14, 0.26), "oil").at(math.cos(a) * r, 0, math.sin(a) * r * 0.8))
    for i in range(6):
        a = rnd.uniform(0, 2 * math.pi); r = rnd.uniform(0.85, 1.05)
        blobs.append(ellipsoid(0.055, 0.06, 0.045, "oil").at(math.cos(a) * r, 0, math.sin(a) * r * 0.8))
    geom = Inter(U(*blobs, k=0.12), halfspace((0, -1, 0), -0.001, ""))
    return Model(geom, ao=0.0)


# ---------------------------------------------------------------- exit gate

def gate_post():
    parts = [rbox(0.5, 0.1, 0.5, 0.03, "steel_dark").at(0, 0.05, 0),
             rbox(0.34, 1.0, 0.34, 0.06, "lift_yellow").at(0, 0.55, 0),
             cyl(0.16, 0.2, "steel", rr=0.03, axis=0).at(0, 1.0, 0),
             sphere(0.07, "taillight").at(0, 1.13, 0.0)]
    geom = U(*parts, k=0.02)
    stripes = Inter(hazard((1, 1, 0), 0.2), halfspace((0, 1, 0), 0.92, ""))
    return Model(geom, [(stripes, "hazard_black", ["lift_yellow"])], ao=0.5, ao_dist=0.05)


def gate_arm(length=4.1):
    """Boom arm along +X from its pivot (y=0)."""
    arm = capsule((0.0, 0, 0), (length, 0, 0), 0.07, "gate_white")
    cw = rbox(0.4, 0.2, 0.18, 0.06, "steel_dark").at(-0.28, 0, 0)       # counterweight
    tip = sphere(0.09, "taillight").at(length, 0, 0)
    geom = U(arm, cw, tip, k=0.01)
    stripes = Inter(hazard((1, 0, 0), 0.6), halfspace((-1, 0, 0), 0.15, ""))
    return Model(geom, [(stripes, "gate_red", ["gate_white"])], ao=0.4, ao_dist=0.04)


def build_all(out, names=None):
    import os
    jobs = {
        "lift_game": lambda p: save_nodes(p, [
            ("posts", lift_posts(), (-POST_X - 0.4, -0.02, -0.45), (POST_X + 0.4, 2.85, 0.45), 0.012, (0, 0, 0), None),
            ("carriage", lift_carriage(), (-POST_X - 0.3, -0.02, -1.15), (POST_X + 0.3, 0.6, 1.15), 0.01, (0, 0, 0), None)]),
        "lift_button": lambda p: save_nodes(p, [
            ("base", lift_button_base(), (-0.3, -0.01, -0.3), (0.3, 1.22, 0.3), 0.007, (0, 0, 0), None),
            ("cap", Model(lift_button_cap().geom.at(0, 1.18, 0), ao=0.3, ao_dist=0.03), (-0.17, 1.17, -0.17), (0.17, 1.35, 0.17), 0.005, (0, 1.18, 0), "base")]),
        "scanner": lambda p: save_nodes(p, [
            ("scanner", scanner(), (-0.34, -0.1, -0.42), (0.34, 0.12, 0.22), 0.0045, (0, 0, 0), None)]),
        "scanner_dock": lambda p: save_nodes(p, [
            ("dock", scanner_dock(), (-0.36, -0.01, -0.36), (0.36, 1.08, 0.34), 0.007, (0, 0, 0), None)]),
        "analysis_console": lambda p: save_nodes(p, [
            ("console", analysis_console(), (-0.5, -0.01, -0.32), (0.6, 1.95, 0.4), 0.008, (0, 0, 0), None)]),
        "drain_caddy": lambda p: save_nodes(p, [
            ("base", caddy_base(), (-0.42, -0.01, -0.42), (0.5, 1.12, 0.42), 0.007, (0, 0, 0), None),
            ("bowl", Model(caddy_bowl().geom.at(0, 0.95, 0), ao=0.4, ao_dist=0.04), (-0.34, 0.92, -0.34), (0.34, 1.73, 0.34), 0.006, (0, 0.95, 0), "base")]),
        "spill_a": lambda p: save_nodes(p, [("spill", spill(21), (-1.2, -0.05, -1.0), (1.2, 0.22, 1.0), 0.01, (0, 0, 0), None)]),
        "spill_b": lambda p: save_nodes(p, [("spill", spill(34), (-1.2, -0.05, -1.0), (1.2, 0.22, 1.0), 0.01, (0, 0, 0), None)]),
        "gate": lambda p: save_nodes(p, [
            ("post", gate_post(), (-0.3, -0.01, -0.3), (0.3, 1.25, 0.3), 0.008, (0, 0, 0), None),
            ("arm", Model(gate_arm().geom.at(0, 1.0, 0), gate_arm().paints, ao=0.4, ao_dist=0.04), (-0.52, 0.87, -0.13), (4.22, 1.13, 0.13), 0.008, (0, 1.0, 0), "post")]),
    }
    for n in (names or jobs):
        print("==", n)
        jobs[n](os.path.join(out, f"prop_{n}.glb"))


if __name__ == "__main__":
    import sys
    build_all(sys.argv[1], sys.argv[2:] or None)
