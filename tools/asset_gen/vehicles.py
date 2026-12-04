"""Cartoon cars.  Car faces +Z, ground y=0, wheels are separate nodes."""
from sdfkit import *
from glb import GlbBuilder
from palette import M


def wheel(r, w, whitewall=False, hub="hubcap"):
    tire = cyl(r, w, "rubber", rr=w * 0.42, axis=0)
    # tread grooves
    tread = Sub(tire, U(*[torus(r - 0.005, 0.012, "rubber", axis=0).at(x, 0, 0) for x in (-w * 0.18, w * 0.18)]), k=0.006)
    cap_r = r * 0.55
    hubcap = ellipsoid(w * 0.2, cap_r, cap_r, hub).at(w * 0.42, 0, 0)
    hubcap2 = ellipsoid(w * 0.2, cap_r, cap_r, hub).at(-w * 0.42, 0, 0)
    nut = sphere(cap_r * 0.25, "chrome").at(w * 0.58, 0, 0)
    nut2 = sphere(cap_r * 0.25, "chrome").at(-w * 0.58, 0, 0)
    geom = U(tread, hubcap, hubcap2, nut, nut2, k=0.01)
    paints = []
    if whitewall:
        ring = tube(r * 0.83, r * 0.64, w * 2, "")
        paints.append((ring, "whitewall", ["rubber"]))
    return Model(geom, paints, ao=0.5, ao_dist=0.04)


def car_bubble():
    """The arriving customer: a round, slightly poorly little teal car."""
    P, P2 = "paint_teal", "paint_cream"
    wz = (0.84, -0.8)
    tub = rbox(1.52, 0.6, 2.52, 0.27, P).at(0, 0.64, 0)
    nose = ellipsoid(0.74, 0.34, 0.62, P).at(0, 0.74, 0.7)
    cabin = rbox(1.32, 0.66, 1.5, 0.32, P).at(0, 1.12, -0.24)
    dome = ellipsoid(0.64, 0.34, 0.78, P).at(0, 1.3, -0.24)
    fenders = [ellipsoid(0.27, 0.31, 0.47, P).at(sx * 0.66, 0.6, z) for sx in (-1, 1) for z in wz]
    body = U(tub, nose, cabin, dome, *fenders, k=0.17)
    wells = U(*[cyl(0.41, 0.6, "underbody", axis=0).at(sx * 0.78, 0.34, z) for sx in (-1, 1) for z in wz])
    body = Sub(body, wells, k=0.05, material="underbody")
    # grumpy-sick grille mouth (wobbly arc)
    mouth = Inter(torus(0.2, 0.05, "", axis=2).rot(0, 0, 7).at(0.02, 0.9, 1.3), halfspace((0, 1, 0), 0.76, ""))
    body = Sub(body, mouth, k=0.015, material="grille")
    parts = [body]
    # headlight eyes with chrome bezels
    for sx in (-1, 1):
        c = v3(sx * 0.43, 0.98, 1.12)
        parts.append(ellipsoid(0.165, 0.165, 0.13, "headlight").at(c + v3(0, 0, 0.03)))
        parts.append(torus(0.165, 0.03, "chrome", axis=2).rot(-12, sx * 14, 0).at(c + v3(0, 0, 0.06)))
        # side mirror
        parts.append(capsule((sx * 0.62, 1.0, 0.3), (sx * 0.76, 1.08, 0.28), 0.025, "chrome"))
        parts.append(ellipsoid(0.07, 0.06, 0.05, P).at(sx * 0.8, 1.1, 0.27))
        # door handle
        parts.append(capsule((sx * 0.76, 0.93, -0.02), (sx * 0.76, 0.93, -0.14), 0.02, "chrome"))
        # tail lights
        parts.append(ellipsoid(0.08, 0.11, 0.05, "taillight").at(sx * 0.55, 0.78, -1.26))
        # indicators
        parts.append(sphere(0.045, "indicator").at(sx * 0.66, 0.68, 1.12))
    # bumpers: chrome arcs
    fb = Inter(torus(1.62, 0.07, "chrome").at(0, 0.44, -0.36), halfspace((0, 0, -1), -1.05, ""))
    rb = Inter(torus(1.62, 0.07, "chrome").at(0, 0.44, 0.36), halfspace((0, 0, 1), -1.05, ""))
    parts += [fb, rb]
    # plates
    parts.append(rbox(0.36, 0.13, 0.03, 0.015, "plate").rot(0, 180, 0).at(0, 0.6, -1.3))
    # exhaust, antenna with bobble
    parts.append(cyl(0.045, 0.22, "chrome", rr=0.01, axis=2).at(-0.42, 0.33, -1.25))
    parts.append(capsule((0.6, 1.0, -1.0), (0.66, 1.75, -1.08), 0.008, "chrome"))
    parts.append(sphere(0.045, "indicator").at(0.66, 1.76, -1.08))
    # roof rack with a little suitcase
    for sx in (-1, 1):
        parts.append(capsule((sx * 0.42, 1.66, -0.7), (sx * 0.42, 1.66, 0.15), 0.022, "chrome"))
    parts.append(rbox(0.62, 0.22, 0.42, 0.05, "tool_red_dk").rot(0, 12, 0).at(0.02, 1.8, -0.3))
    parts.append(rbox(0.66, 0.04, 0.08, 0.02, "boot").rot(0, 12, 0).at(0.02, 1.8, -0.3))
    parts.append(capsule((-0.1, 1.94, -0.28), (0.14, 1.94, -0.33), 0.018, "boot"))
    geom = U(*parts)
    glass_r = U(
        rbox(1.08, 0.36, 0.7, 0.12, "").at(0, 1.2, 0.45),                     # windshield
        rbox(2.2, 0.34, 0.42, 0.1, "").at(0, 1.2, -0.02),                     # front side windows
        rbox(2.2, 0.32, 0.44, 0.1, "").at(0, 1.2, -0.56),                     # rear side windows
        rbox(1.0, 0.3, 0.5, 0.1, "").at(0, 1.22, -1.1))                      # rear window
    glass_r = Inter(glass_r, halfspace((0, -1, 0), -1.0, ""))
    roof = halfspace((0, -1, 0), -1.47, "")
    lids = U(*[Inter(sphere(0.22, "").at(sx * 0.43, 0.98, 1.15), halfspace((sx * -0.3, -1, 0), -0.05, "").at(sx * 0.43, 0.98, 1.15)) for sx in (-1, 1)])
    paints = [(glass_r, "glass", [P]), (roof, P2, [P]), (lids, P, ["headlight"])]
    return Model(geom, paints, ao=0.6, ao_dist=0.12)


def car_coupe_body():
    """The patient on the lift: long red hot-rod coupe with an open bonnet."""
    P = "paint_red"
    wf, wr = 1.0, -1.05
    tub = rbox(1.56, 0.5, 3.2, 0.22, P).at(0, 0.62, 0)
    hood = rbox(1.36, 0.3, 1.5, 0.18, P).at(0, 0.82, 0.8)
    cabin = rbox(1.3, 0.56, 1.3, 0.3, P).at(0, 1.06, -0.5)
    roof = ellipsoid(0.6, 0.24, 0.62, P).at(0, 1.24, -0.55)
    rear_hips = [ellipsoid(0.3, 0.33, 0.6, P).at(sx * 0.66, 0.66, wr) for sx in (-1, 1)]
    front_f = [ellipsoid(0.26, 0.28, 0.5, P).at(sx * 0.66, 0.62, wf) for sx in (-1, 1)]
    body = U(tub, hood, cabin, roof, *rear_hips, *front_f, k=0.15)
    wells = U(*[cyl(r + 0.07, 0.6, "underbody", axis=0).at(sx * 0.8, r, z) for sx in (-1, 1) for z, r in ((wf, 0.33), (wr, 0.39))])
    body = Sub(body, wells, k=0.05, material="underbody")
    # engine bay cavity (bonnet removed => opening)
    bay = rbox(1.12, 0.6, 1.3, 0.1, "").at(0, 0.98, 0.82)
    body = Sub(body, bay, k=0.03, material="engine_bay")
    parts = [body]
    E = []
    # engine
    E.append(rbox(0.5, 0.3, 0.66, 0.06, "engine_block").at(0, 0.78, 0.82))
    for sx in (-1, 1):
        vc = rbox(0.16, 0.1, 0.6, 0.04, "engine_red").rot(0, 0, sx * -25).at(sx * 0.16, 0.95, 0.82)
        E.append(vc)
        for i in range(4):  # spark plug leads
            z = 0.62 + i * 0.13
            E.append(capsule((sx * 0.24, 0.95, z), (sx * 0.33, 0.88, z + 0.02), 0.012, "hose"))
        # chrome headers
        E.append(capsule((sx * 0.3, 0.8, 0.6), (sx * 0.42, 0.72, 0.95), 0.03, "chrome"))
    E.append(cyl(0.19, 0.07, "chrome", rr=0.02).at(0, 1.05, 0.8))
    E.append(ellipsoid(0.12, 0.05, 0.12, "chrome").at(0, 1.09, 0.8))
    E.append(cyl(0.2, 0.03, "engine_blue", rr=0.01).at(0, 1.02, 0.8))
    # radiator + fan
    E.append(rbox(0.9, 0.36, 0.08, 0.03, "steel_dark").at(0, 0.84, 1.36))
    E.append(cyl(0.15, 0.03, "hose", rr=0.01, axis=2).at(0, 0.84, 1.26))
    # battery
    E.append(rbox(0.22, 0.16, 0.16, 0.025, "battery").at(-0.42, 0.85, 0.48))
    E.append(cyl(0.025, 0.04, "engine_red").at(-0.36, 0.95, 0.46))
    E.append(cyl(0.025, 0.04, "engine_blue").at(-0.48, 0.95, 0.46))
    # hoses
    E.append(round_cone((0.0, 0.88, 1.28), (0.12, 0.93, 1.12), 0.04, 0.035, "hose"))
    E.append(round_cone((0.12, 0.93, 1.12), (0.18, 0.92, 1.02), 0.035, 0.035, "hose"))
    E.append(capsule((0.38, 0.86, 0.5), (0.44, 0.88, 1.2), 0.025, "hose"))
    # oil filler cap & reservoir
    E.append(cyl(0.035, 0.05, "lift_yellow", rr=0.01).at(0.18, 1.02, 1.08))
    E.append(rbox(0.14, 0.18, 0.12, 0.04, "label_white").at(0.42, 0.9, 1.15))
    parts += E
    for sx in (-1, 1):
        # round headlights with chrome rings
        c = v3(sx * 0.48, 0.78, 1.55)
        parts.append(ellipsoid(0.12, 0.12, 0.07, "headlight").at(c))
        parts.append(torus(0.12, 0.025, "chrome", axis=2).at(c + v3(0, 0, 0.02)))
        parts.append(ellipsoid(0.07, 0.1, 0.05, "taillight").at(sx * 0.6, 0.7, -1.6))
        # side pipes
        parts.append(cyl(0.05, 1.2, "chrome", rr=0.02, axis=2).at(sx * 0.82, 0.38, -0.1))
        # mirror
        parts.append(ellipsoid(0.06, 0.05, 0.045, "chrome").at(sx * 0.72, 1.0, 0.0))
        parts.append(capsule((sx * 0.62, 0.92, 0.02), (sx * 0.7, 0.98, 0.0), 0.02, "chrome"))
    # chrome bumpers + toothy grille
    parts.append(capsule((-0.7, 0.42, 1.62), (0.7, 0.42, 1.62), 0.07, "chrome"))
    parts.append(capsule((-0.7, 0.42, -1.62), (0.7, 0.42, -1.62), 0.07, "chrome"))
    parts.append(rbox(0.62, 0.22, 0.06, 0.05, "grille").at(0, 0.62, 1.6))
    for i in range(7):
        x = -0.24 + i * 0.08
        parts.append(capsule((x, 0.54, 1.635), (x, 0.7, 1.635), 0.014, "chrome"))
    parts.append(rbox(0.36, 0.13, 0.03, 0.015, "plate").rot(0, 180, 0).at(0, 0.6, -1.62))
    geom = U(*parts)
    glass_r = U(rbox(1.1, 0.36, 0.5, 0.1, "").at(0, 1.08, 0.0),
                rbox(2.2, 0.3, 0.9, 0.1, "").at(0, 1.08, -0.5),
                rbox(1.0, 0.28, 0.4, 0.1, "").at(0, 1.1, -1.15))
    glass_r = Inter(glass_r, halfspace((0, -1, 0), -0.92, ""))
    stripes = U(*[rbox(0.12, 3, 5, 0.01, "").at(sx * 0.12, 0, 0) for sx in (-1, 1)])
    paints = [(glass_r, "glass", [P]), (stripes, "paint_white", [P])]
    return Model(geom, paints, ao=0.6, ao_dist=0.1)


def coupe_bonnet():
    """The bonnet panel, modelled closed in place (hinge at its rear edge)."""
    P = "paint_red"
    hood = rbox(1.2, 0.24, 1.36, 0.14, P).at(0, 0.88, 0.84)
    scoop = rbox(0.4, 0.14, 0.5, 0.06, P).at(0, 1.0, 0.82)
    scoop_hole = rbox(0.3, 0.08, 0.2, 0.03, "").at(0, 1.02, 1.07)
    geom = Sub(U(hood, scoop, k=0.06), scoop_hole, k=0.01, material="grille")
    # keep only a thin top shell
    geom = Inter(geom, halfspace((0, -1, 0), -0.94, ""), k=0.02)
    stripes = U(*[rbox(0.12, 3, 5, 0.01, "").at(sx * 0.12, 0, 0) for sx in (-1, 1)])
    under = halfspace((0, -1, 0), -0.952, "")
    return Model(geom, [(stripes, "paint_white", [P])], ao=0.4, ao_dist=0.05)


def brake_disc():
    disc = cyl(0.2, 0.035, "steel", rr=0.008, axis=0)
    hub = cyl(0.09, 0.1, "steel_dark", rr=0.02, axis=0).at(0.03, 0, 0)
    studs = U(*[cyl(0.012, 0.08, "chrome", axis=0).at(0.08, 0.055 * np.cos(a), 0.055 * np.sin(a)) for a in np.linspace(0, 2 * np.pi, 5, endpoint=False)])
    caliper = rbox(0.08, 0.12, 0.16, 0.035, "engine_red").at(0.0, 0.14, -0.06)
    return Model(U(disc, hub, studs, caliper), ao=0.5, ao_dist=0.04)


def build_bubble(path):
    gb = GlbBuilder(M)
    md = mesh_model(car_bubble(), (-0.95, 0.05, -1.45), (0.95, 2.05, 1.5), 0.012, decimate=0.5, name="bubble body")
    gb.add_node("body", md, pivot=(0, 0.34, 0))
    wm = wheel(0.34, 0.27, whitewall=True)
    for name, x, z in (("wheel_fl", 0.66, 0.84), ("wheel_fr", -0.66, 0.84), ("wheel_rl", 0.66, -0.8), ("wheel_rr", -0.66, -0.8)):
        wmd = mesh_model(wm, (-0.2, -0.4, -0.4), (0.2, 0.4, 0.4), 0.007, decimate=0.5, name=name)
        wmd = {k: (v + v3(x, 0.34, z), n, a, f) for k, (v, n, a, f) in wmd.items()}
        gb.add_node(name, wmd, pivot=(x, 0.34, z))
    gb.save(path)


def build_coupe(path):
    gb = GlbBuilder(M)
    md = mesh_model(car_coupe_body(), (-0.95, 0.08, -1.75), (0.95, 1.56, 1.75), 0.012, decimate=0.5, name="coupe body")
    gb.add_node("body", md, pivot=(0, 0.35, 0))
    bm = mesh_model(coupe_bonnet(), (-0.7, 0.85, 0.1), (0.7, 1.12, 1.6), 0.008, decimate=0.4, name="bonnet")
    gb.add_node("bonnet", bm, pivot=(0, 0.97, 0.17), parent="body", parent_pivot=gb.pivot_of("body"))
    for name, x, z, r, w in (("wheel_fl", 0.68, 1.0, 0.33, 0.26), ("wheel_fr", -0.68, 1.0, 0.33, 0.26),
                             ("wheel_rl", 0.66, -1.05, 0.39, 0.34), ("wheel_rr", -0.66, -1.05, 0.39, 0.34)):
        wmd = mesh_model(wheel(r, w, whitewall=True), (-0.25, -0.45, -0.45), (0.25, 0.45, 0.45), 0.007, decimate=0.5, name=name)
        wmd = {k: (v + v3(x, r, z), n, a, f) for k, (v, n, a, f) in wmd.items()}
        gb.add_node(name, wmd, pivot=(x, r, z), parent="body", parent_pivot=gb.pivot_of("body"))
    dm = mesh_model(brake_disc(), (-0.1, -0.25, -0.25), (0.15, 0.25, 0.25), 0.006, decimate=0.4, name="brake")
    dm = {k: (v + v3(0.6, 0.33, 1.0), n, a, f) for k, (v, n, a, f) in dm.items()}
    gb.add_node("brake_fl", dm, pivot=(0.6, 0.33, 1.0), parent="body", parent_pivot=gb.pivot_of("body"))
    gb.save(path)


if __name__ == "__main__":
    import sys, os
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    which = sys.argv[2:] or ["bubble", "coupe"]
    if "bubble" in which:
        build_bubble(os.path.join(out, "car_bubble.glb"))
    if "coupe" in which:
        build_coupe(os.path.join(out, "car_coupe.glb"))
