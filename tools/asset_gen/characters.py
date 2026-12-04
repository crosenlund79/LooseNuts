"""Mechanic characters.  Each joint is its own node so Godot can pose/animate
it.  Character faces +Z, left = +X, feet on y=0."""
from sdfkit import *
from glb import GlbBuilder
from palette import M

# rest joint positions (world, rest pose)
J = {
    "hips": v3(0, 0.36, 0),
    "head": v3(0, 0.72, 0),
    "arm_upper_l": v3(0.205, 0.635, 0.0),
    "arm_lower_l": v3(0.262, 0.47, 0.02),
    "wrist_l": v3(0.285, 0.33, 0.045),
    "leg_l": v3(0.1, 0.31, 0.0),
    "foot_l": v3(0.105, 0.085, 0.0),
}
for k in list(J):
    if k.endswith("_l"):
        p = J[k].copy(); p[0] = -p[0]
        J[k[:-2] + "_r"] = p

PARENT = {
    "hips": None, "head": "hips", "cap": "head",
    "arm_upper_l": "hips", "arm_lower_l": "arm_upper_l",
    "arm_upper_r": "hips", "arm_lower_r": "arm_upper_r",
    "leg_l": "hips", "foot_l": "leg_l", "leg_r": "hips", "foot_r": "leg_r",
}


def patch(base, region, t, mat):
    """Thin layer of thickness t following base's surface inside region."""
    return Inter(Remat(Displace(base, lambda p: -t), mat), region)


def torso(v):
    ov, ovd = v["overall"], v["overall_dk"]
    b = v["belly"]
    belly = ellipsoid(0.25 * b, 0.245, 0.215 * b, ov).at(0, 0.47, 0.012 * b)
    chest = ellipsoid(0.215, 0.165, 0.175, ov).at(0, 0.615, -0.005)
    seat = ellipsoid(0.215, 0.13, 0.19, ov).at(0, 0.37, -0.01)
    body = U(belly, chest, seat, k=0.08)
    parts = [body]
    # bib pocket patch + name badge
    parts.append(patch(body, rbox(0.13, 0.085, 0.4, 0.02, ovd).at(0, 0.565, 0.2), 0.016, ovd))
    parts.append(patch(body, ellipsoid(0.045, 0.028, 0.3, "x").at(0.105, 0.645, 0.15), 0.008, "shirt_white"))
    # strap buttons
    for sx in (-1, 1):
        parts.append(sphere(0.022, "brass").at(sx * 0.085, 0.655, 0.168))
        parts.append(sphere(0.018, "brass").at(sx * 0.245 * b, 0.47, 0.03))
    # rag in back pocket
    if v.get("rag"):
        rag = U(ellipsoid(0.055, 0.075, 0.012, "rag_red").rot(0, 0, 18).at(-0.11, 0.38, -0.2),
                ellipsoid(0.04, 0.06, 0.012, "rag_red").rot(10, 0, -25).at(-0.075, 0.33, -0.215), k=0.02)
        parts.append(rag)
    geom = U(*parts, k=0.0)
    upper = halfspace((0, -1, 0), -0.598, "")
    bib = rbox(0.205, 0.2, 0.3, 0.05, "").at(0, 0.6, 0.16)
    strap = lambda s: U(capsule((s * 0.088, 0.66, 0.16), (s * 0.12, 0.775, 0.02), 0.03, ""),
                        capsule((s * 0.12, 0.775, 0.02), (s * 0.09, 0.6, -0.17), 0.03, ""))
    paints = [(upper, v["shirt"], [ov]), (bib, ov, [v["shirt"]]), (strap(1), ov, [v["shirt"]]), (strap(-1), ov, [v["shirt"]])]
    if v.get("stripes"):
        # striped shirt: horizontal bands on the shirt region only
        pass
    return Model(geom, paints, ao=0.7, ao_dist=0.06)


def head(v):
    sk, nose_m = v["skin"], v["nose"]
    skull = ellipsoid(0.2, 0.205, 0.185, sk).at(0, 0.965, 0)
    jaw = ellipsoid(0.19 * v["jaw"], 0.125, 0.17, sk).at(0, 0.86, 0.02)
    neck = capsule((0, 0.7, 0), (0, 0.85, -0.01), 0.075, sk)
    ears = [ellipsoid(0.035, 0.055, 0.03, sk).rot(0, s * 15, 0).at(s * 0.19, 0.935, -0.005) for s in (-1, 1)]
    head_main = U(skull, jaw, neck, *ears, k=0.06)
    nose = ellipsoid(0.058 * v["nose_s"], 0.05 * v["nose_s"], 0.055 * v["nose_s"], nose_m).at(0, 0.915, 0.205)
    parts = [U(head_main, nose, k=0.025)]
    paints = []
    hair = v["hair"]
    # eyes
    for s in (-1, 1):
        ex, ey, ez = s * 0.07, 0.99, 0.163
        if v["eyes"] == "x":
            for a in (40, -40):
                parts.append(capsule((-0.028, 0, 0), (0.028, 0, 0), 0.011, "eye").rot(0, 0, a).rot(0, s * 22, 0).at(ex, ey, ez + 0.013))
        else:
            parts.append(ellipsoid(0.026, 0.04, 0.02, "eye").rot(0, s * 22, 0).at(ex, ey, ez))
            parts.append(sphere(0.0095, "eye_glint").at(ex + 0.009, ey + 0.016, ez + 0.017))
        # brows
        bi, bo = v["brow_in"], v["brow_out"]
        parts.append(capsule((s * 0.035, 1.04 + bi, 0.174), (s * 0.108, 1.045 + bo, 0.15), 0.017, hair))
        # cheeks blush
        paints.append((ellipsoid(0.04, 0.025, 0.06, "").at(s * 0.12, 0.89, 0.14), v["blush"], [sk]))
    # freckles
    if v.get("freckles"):
        import random
        rnd = random.Random(3)
        for s in (-1, 1):
            for i in range(5):
                fx = s * (0.085 + rnd.uniform(-0.03, 0.03)); fy = 0.925 + rnd.uniform(-0.02, 0.015)
                paints.append((sphere(0.0065, "").at(fx, fy, 0.18), v["freckle"], [sk]))
    geom = U(*parts)
    # mouth
    if v["mouth"] == "grin":
        cav = ellipsoid(0.07, 0.034, 0.05, "").rot(0, 0, -8).at(0.01, 0.825, 0.19)
        geom = Sub(geom, cav, k=0.008, material="mouth")
        geom = U(geom, rbox(0.085, 0.022, 0.03, 0.008, "teeth").rot(0, 0, -8).at(0.012, 0.842, 0.172),
                 ellipsoid(0.03, 0.016, 0.04, "tongue").rot(0, 30, -20).at(0.062, 0.818, 0.19), k=0.0)
    elif v["mouth"] == "smile":
        cav = Inter(torus(0.06, 0.017, "", axis=2).at(0, 0.858, 0.195), halfspace((0, 1, 0), 0.842, ""))
        geom = Sub(geom, cav, k=0.006, material="mouth")
    elif v["mouth"] == "o":
        cav = ellipsoid(0.045, 0.05, 0.05, "").at(0, 0.81, 0.19)
        geom = Sub(geom, cav, k=0.01, material="mouth")
        geom = U(geom, ellipsoid(0.03, 0.018, 0.05, "tongue").rot(25, 0, 10).at(0.006, 0.778, 0.205))
    # hair
    hp = []
    for (x, y, z, rx, ry, rz, a) in v["hair_tufts"]:
        hp.append(ellipsoid(rx, ry, rz, hair).rot(0, 0, a).at(x, y, z))
    if v.get("mustache"):
        for s in (-1, 1):
            hp.append(round_cone((s * 0.01, 0.865, 0.218), (s * 0.085, 0.84, 0.19), 0.03, 0.016, hair))
            hp.append(round_cone((s * 0.085, 0.84, 0.19), (s * 0.12, 0.868, 0.17), 0.016, 0.01, hair))
    if hp:
        geom = U(geom, U(*hp, k=0.02))
    return Model(geom, paints, ao=0.6, ao_dist=0.05)


def cap(v):
    c = v["cap"]
    dome = Inter(ellipsoid(0.214, 0.21, 0.207, c).at(0, 0.975, -0.012), halfspace((0, -1, 0), -1.065, c), k=0.01)
    brim = ellipsoid(0.15, 0.017, 0.13, c).rot(-10 * v["cap_dir"], 0, 0).at(0, 1.075, -0.215 * v["cap_dir"])
    button = sphere(0.022, c).at(0, 1.18, -0.012)
    geom = U(dome, brim, button, k=0.015)
    # front panel = the side the brim points to
    panel = Inter(halfspace((0, 0, v["cap_dir"]), -0.06, ""), halfspace((0, -1, 0), -1.1, ""))
    return Model(geom, [(panel, v["cap2"], [c])], ao=0.4, ao_dist=0.04)


def arm_upper(v, s):
    sh, el = J["arm_upper_l"].copy(), J["arm_lower_l"].copy()
    sh[0] *= s; el[0] *= s
    arm = round_cone(sh, el, 0.068, 0.055, v["skin"])
    sleeve = round_cone(sh + v3(0, 0.01, 0), sh + (el - sh) * 0.5, 0.088, 0.078, v["shirt"])
    return Model(U(arm, sleeve, k=0.01), ao=0.5, ao_dist=0.04)


def arm_lower(v, s):
    el, wr = J["arm_lower_l"].copy(), J["wrist_l"].copy()
    el[0] *= s; wr[0] *= s
    g = v["glove"]
    fore = round_cone(el, wr, 0.056, 0.05, v["skin"])
    d = (wr - el) / np.linalg.norm(wr - el)
    cuff = round_cone(wr - d * 0.01, wr + d * 0.035, 0.064, 0.07, g)
    palm_c = wr + d * 0.095
    palm = ellipsoid(0.045, 0.08, 0.068, g).at(palm_c)
    fingers = ellipsoid(0.042, 0.05, 0.062, g).at(palm_c + d * 0.04 + v3(-s * 0.006, 0, 0.004))
    thumb = round_cone(palm_c + v3(-s * 0.005, 0.02, 0.045), palm_c + v3(-s * 0.02, -0.02, 0.095), 0.027, 0.022, g)
    hand = U(palm, fingers, thumb, k=0.02)
    return Model(U(U(fore, cuff, k=0.015), hand, k=0.01), ao=0.5, ao_dist=0.04)


def leg(v, s):
    hp, an = J["leg_l"].copy(), J["foot_l"].copy()
    hp[0] *= s; an[0] *= s
    lg = round_cone(hp, an + v3(0, 0.02, 0), 0.09, 0.078, v["overall"])
    cuff = torus(0.072, 0.028, v["overall_dk"]).at(an + v3(0, 0.055, 0))
    return Model(U(lg, cuff, k=0.01), ao=0.5, ao_dist=0.04)


def foot(v, s):
    an = J["foot_l"].copy(); an[0] *= s
    b = "boot"
    shaft = round_cone(an + v3(0, 0.03, -0.01), an + v3(0, -0.005, 0.0), 0.07, 0.072, b)
    toe = ellipsoid(0.078, 0.052, 0.1, b).at(an + v3(0, -0.026, 0.07))
    body = U(shaft, toe, k=0.04)
    sole = rbox(0.156, 0.04, 0.25, 0.016, "boot_sole").at(an + v3(0, -0.066, 0.04))
    return Model(U(body, sole, k=0.02), ao=0.5, ao_dist=0.04)


VARIANTS = {
    "mechanic_a": dict(  # the one fetching a tool: lanky, ginger, determined
        skin="skin", nose="skin_nose", blush="skin_blush", jaw=0.95, nose_s=1.0,
        overall="overall_blue", overall_dk="overall_blue_dk", shirt="shirt_white",
        glove="glove_yellow", hair="hair_ginger", cap="cap_red", cap2="cap_white", cap_dir=1.0,
        eyes="dot", mouth="grin", brow_in=-0.012, brow_out=0.012, belly=0.92,
        freckles=True, freckle="hair_ginger", rag=True,
        hair_tufts=[(0.15, 1.05, -0.11, 0.03, 0.02, 0.05, -35), (-0.15, 1.05, -0.11, 0.03, 0.02, 0.05, 35),
                    
                    (0.0, 1.075, 0.17, 0.05, 0.028, 0.04, 0), (0.035, 1.07, 0.168, 0.03, 0.025, 0.03, -25),
                    (0.0, 0.97, -0.18, 0.08, 0.05, 0.03, 0)],
    ),
    "mechanic_b": dict(  # the one who slipped: stocky, mustache, bald-ish
        skin="skin_b", nose="skin_b_nose", blush="skin_b_nose", jaw=1.08, nose_s=1.25,
        overall="overall_orange", overall_dk="overall_orange_dk", shirt="shirt_white",
        glove="glove_grey", hair="hair_dark", cap="cap_green", cap2="cap_white", cap_dir=-1.0,
        eyes="x", mouth="o", brow_in=0.02, brow_out=0.0, belly=1.12, mustache=True, leg_extra=0.17,
        hair_tufts=[(0.175, 0.99, -0.04, 0.045, 0.05, 0.08, -15), (-0.175, 0.99, -0.04, 0.045, 0.05, 0.08, 15),
                    (0.0, 0.98, -0.17, 0.11, 0.06, 0.04, 0), (0.0, 1.15, 0.02, 0.025, 0.04, 0.025, 20)],
    ),
}


PLAYER_VARIANTS = {
    # gameplay mechanics: a normal face plus a knocked-out face (X eyes, "o" mouth)
    "player_a": dict(VARIANTS["mechanic_a"]),
    "player_b": dict(VARIANTS["mechanic_b"], eyes="dot", mouth="smile", leg_extra=0.0,
                     brow_in=-0.005, brow_out=0.01),
}


def build_player(name, out_path, h=0.0058, decimate=0.6):
    """Like build(), but 'head' is an empty pivot with 'face' / 'face_ko' / 'cap'
    children so the game can swap expressions."""
    v = PLAYER_VARIANTS[name]
    for side, sx in (("l", 1), ("r", -1)):
        J["foot_" + side] = v3(sx * 0.105, 0.085, 0.0)
    ko = dict(v, eyes="x", mouth="o")
    gb = GlbBuilder(M)
    print("building", name)

    def add(node, model, bmin, bmax, hh, parent, pivot):
        md = mesh_model(model, bmin, bmax, hh, decimate=decimate, name=node) if model else None
        gb.add_node(node, md, pivot=pivot, parent=parent, parent_pivot=gb.pivot_of(parent) if parent else None)

    hb = ((-0.27, 0.66, -0.26), (0.27, 1.22, 0.3))
    add("hips", torso(v), (-0.36, 0.2, -0.32), (0.36, 0.82, 0.34), h * 1.2, None, J["hips"])
    add("head", None, None, None, h, "hips", J["head"])
    add("face", head(v), *hb, h, "head", J["head"])
    add("face_ko", head(ko), *hb, h, "head", J["head"])
    add("cap", cap(v), (-0.25, 0.95, -0.4), (0.25, 1.22, 0.4), h, "head", v3(0, 1.0, 0))
    for s, side in ((1, "l"), (-1, "r")):
        add(f"arm_upper_{side}", arm_upper(v, s), (s * 0.2 - 0.14, 0.4, -0.13), (s * 0.2 + 0.14, 0.75, 0.15), h * 0.8, "hips", J[f"arm_upper_{side}"])
        add(f"arm_lower_{side}", arm_lower(v, s), (s * 0.27 - 0.13, 0.1, -0.12), (s * 0.27 + 0.13, 0.56, 0.22), h * 0.8, f"arm_upper_{side}", J[f"arm_lower_{side}"])
        add(f"leg_{side}", leg(v, s), (s * 0.1 - 0.13, 0.03, -0.13), (s * 0.1 + 0.13, 0.43, 0.13), h, "hips", J[f"leg_{side}"])
        add(f"foot_{side}", foot(v, s), (s * 0.105 - 0.11, -0.01, -0.11), (s * 0.105 + 0.11, 0.16, 0.2), h * 0.8, f"leg_{side}", J[f"foot_{side}"])
    gb.save(out_path)


def build(name, out_path, h=0.0055):
    v = VARIANTS[name]
    # cartoon-stretched legs (only used lying down)
    ext = v.get("leg_extra", 0.0)
    for side, sx in (("l", 1), ("r", -1)):
        J["foot_" + side] = v3(sx * 0.105, 0.085 - ext, 0.0)
    gb = GlbBuilder(M)
    print("building", name)

    def add(node, model, bmin, bmax, hh=h, parent=None, pivot=None):
        md = mesh_model(model, bmin, bmax, hh, decimate=0.45, name=node)
        par = PARENT.get(node) if parent is None else parent
        gb.add_node(node, md, pivot=J[node] if pivot is None else pivot,
                    parent=par, parent_pivot=gb.pivot_of(par) if par else None)

    add("hips", torso(v), (-0.36, 0.2, -0.32), (0.36, 0.82, 0.34), h * 1.2)
    add("head", head(v), (-0.27, 0.66, -0.26), (0.27, 1.22, 0.3), h)
    add("cap", cap(v), (-0.25, 0.95, -0.4), (0.25, 1.22, 0.4), h, pivot=v3(0, 1.0, 0))
    for s, side in ((1, "l"), (-1, "r")):
        add(f"arm_upper_{side}", arm_upper(v, s), (s * 0.2 - 0.14, 0.4, -0.13), (s * 0.2 + 0.14, 0.75, 0.15), h * 0.8)
        add(f"arm_lower_{side}", arm_lower(v, s), (s * 0.27 - 0.13, 0.1, -0.12), (s * 0.27 + 0.13, 0.56, 0.22), h * 0.8)
        e = v.get("leg_extra", 0.0)
        add(f"leg_{side}", leg(v, s), (s * 0.1 - 0.13, 0.03 - e, -0.13), (s * 0.1 + 0.13, 0.43, 0.13), h)
        add(f"foot_{side}", foot(v, s), (s * 0.105 - 0.11, -0.01 - e, -0.11), (s * 0.105 + 0.11, 0.16 - e, 0.2), h * 0.8)
    gb.save(out_path)


if __name__ == "__main__":
    import sys, os
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    for n in (sys.argv[2:] or VARIANTS.keys()):
        if n in PLAYER_VARIANTS:
            build_player(n, os.path.join(out, n + ".glb"))
        else:
            build(n, os.path.join(out, n + ".glb"))
