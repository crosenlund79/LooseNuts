"""The Loose Nuts! company car: a fictional, cartoon take on a vintage Italian
two-cylinder city car (inspired by the classic small Italian runabouts, not a copy
of any real design or badge).  Pastel yellow, cream roof, oversized headlights,
roof rack full of tools, slightly worn.  Faces +Z, ground y=0, wheels separate.

    python3 company_car.py ../../assets/models
"""
from sdfkit import *
from glb import GlbBuilder
from palette import M
from vehicles import wheel

P = "paint_yellow"
WR = 0.3                     # wheel radius
WX, WZF, WZR = 0.63, 0.86, -0.84


def hex_nut(r, t, m, hole):
    """A hexagon nut (the team's badge), axis along Z."""
    slabs = [rbox(r * 1.732, r * 4, t, 0.01, m).rot(0, 0, a) for a in (0, 60, 120)]
    nut = slabs[0]
    for s in slabs[1:]:
        nut = Inter(nut, s, k=0.01)
    return Sub(nut, cyl(r * 0.45, t * 3, "", axis=2), k=0.01, material=hole)


def body():
    tub = rbox(1.46, 0.6, 2.62, 0.29, P).at(0, 0.64, -0.02)
    nose = ellipsoid(0.7, 0.34, 0.64, P).at(0, 0.7, 0.72)
    tail = ellipsoid(0.7, 0.4, 0.6, P).at(0, 0.76, -0.78)
    cabin = rbox(1.3, 0.58, 1.36, 0.32, P).at(0, 1.1, -0.16)
    dome = ellipsoid(0.62, 0.3, 0.72, P).at(0, 1.29, -0.18)
    fenders = [ellipsoid(0.25, 0.3, 0.44, P).at(sx * 0.63, 0.58, z) for sx in (-1, 1) for z in (WZF, WZR)]
    shell = U(tub, nose, tail, cabin, dome, *fenders, k=0.17)
    wells = U(*[cyl(WR + 0.07, 0.6, "underbody", axis=0).at(sx * 0.76, WR, z) for sx in (-1, 1) for z in (WZF, WZR)])
    shell = Sub(shell, wells, k=0.05, material="underbody")
    return shell


def company_car():
    parts = [body()]
    for sx in (-1, 1):
        # oversized headlight eyes with chrome bezels and a sleepy lid
        c = v3(sx * 0.45, 0.86, 1.12)
        parts.append(ellipsoid(0.215, 0.215, 0.15, "headlight").at(c + v3(0, 0, 0.04)))
        parts.append(torus(0.215, 0.035, "chrome", axis=2).rot(-10, sx * 12, 0).at(c + v3(0, 0, 0.08)))
        # little round indicators under the eyes
        parts.append(sphere(0.05, "indicator").at(sx * 0.5, 0.6, 1.24))
        # round tail lights
        parts.append(ellipsoid(0.085, 0.085, 0.05, "taillight").at(sx * 0.52, 0.8, -1.32))
        # mirror on a stalk
        parts.append(capsule((sx * 0.62, 0.98, 0.36), (sx * 0.78, 1.08, 0.34), 0.022, "chrome"))
        parts.append(ellipsoid(0.075, 0.065, 0.05, "chrome").at(sx * 0.82, 1.1, 0.33))
        # door handle
        parts.append(capsule((sx * 0.79, 0.9, -0.42), (sx * 0.79, 0.9, -0.52), 0.018, "chrome"))
    # chrome "smile" bumpers
    parts.append(Inter(torus(1.5, 0.055, "chrome").at(0, 0.42, -0.3), halfspace((0, 0, -1), -1.12, "")))
    parts.append(Inter(torus(1.5, 0.055, "chrome").at(0, 0.42, 0.3), halfspace((0, 0, 1), -1.12, "")))
    # engine-lid cooling grille on the tail (air-cooled!)
    parts.append(rbox(0.6, 0.26, 0.12, 0.05, "grille").at(0, 0.88, -1.33))
    for i in range(4):
        parts.append(capsule((-0.27, 0.79 + i * 0.06, -1.39), (0.27, 0.79 + i * 0.06, -1.39), 0.017, P))
    # duct tape holding the front bumper on (worn)
    parts.append(rbox(0.12, 0.13, 0.13, 0.03, "duct_tape").rot(0, 20, 0).at(0.52, 0.42, 1.2))
    # the hex-nut badge on the nose
    parts.append(hex_nut(0.1, 0.05, "brass", "grille").rot(-25, 0, 0).at(0, 0.84, 1.33))
    # rear plate and a sooty little exhaust
    parts.append(rbox(0.34, 0.12, 0.03, 0.015, "plate").rot(0, 180, 0).at(0, 0.5, -1.38))
    parts.append(cyl(0.04, 0.2, "chrome", rr=0.01, axis=2).at(0.36, 0.3, -1.3))
    # antenna with a bobble
    parts.append(capsule((-0.58, 1.0, -0.9), (-0.64, 1.85, -0.98), 0.008, "chrome"))
    parts.append(sphere(0.05, "tool_red").at(-0.64, 1.87, -0.98))
    # roof rack: rails, cross bars, feet
    for sx in (-1, 1):
        parts.append(capsule((sx * 0.46, 1.66, -0.78), (sx * 0.46, 1.66, 0.3), 0.024, "chrome"))
        for z in (-0.7, 0.22):
            parts.append(capsule((sx * 0.46, 1.66, z), (sx * 0.42, 1.52, z), 0.02, "chrome"))
    for z in (-0.6, -0.2, 0.15):
        parts.append(capsule((-0.46, 1.66, z), (0.46, 1.66, z), 0.018, "chrome"))
    # on the rack: red toolbox, spare tyre, the big spanner, a strap
    parts.append(rbox(0.5, 0.22, 0.3, 0.04, "tool_red").rot(0, 8, 0).at(-0.16, 1.8, -0.44))
    parts.append(rbox(0.52, 0.04, 0.07, 0.02, "tool_red_dk").rot(0, 8, 0).at(-0.16, 1.92, -0.44))
    parts.append(capsule((-0.28, 1.97, -0.42), (-0.04, 1.97, -0.46), 0.016, "steel_dark"))
    parts.append(torus(0.2, 0.075, "rubber").at(0.2, 1.76, 0.02))
    parts.append(cyl(0.12, 0.08, "paint_roof", rr=0.03).at(0.2, 1.77, 0.02))
    parts.append(capsule((-0.4, 1.74, 0.12), (0.12, 1.74, -0.24), 0.03, "steel"))
    parts.append(Sub(cyl(0.085, 0.05, "steel", rr=0.015).at(0.18, 1.74, -0.28), rbox(0.08, 0.2, 0.1, 0.01, "").at(0.24, 1.74, -0.32)))
    parts.append(torus(0.06, 0.022, "steel").at(-0.44, 1.74, 0.15))
    parts.append(capsule((-0.47, 1.7, -0.3), (0.47, 1.7, -0.3), 0.012, "strap"))
    parts.append(Inter(torus(0.14, 0.012, "strap", axis=0).at(0, 1.78, -0.3), halfspace((0, -1, 0), -1.68, "")))
    geom = U(*parts)
    # paint layers
    glass = U(
        rbox(1.08, 0.36, 0.62, 0.12, "").at(0, 1.18, 0.38),                   # windscreen
        rbox(2.2, 0.32, 0.46, 0.1, "").at(0, 1.18, -0.06),                    # door windows
        rbox(2.2, 0.28, 0.36, 0.1, "").at(0, 1.2, -0.58),                     # quarter lights
        rbox(0.96, 0.28, 0.5, 0.1, "").at(0, 1.2, -0.98))                     # rear window
    glass = Inter(glass, halfspace((0, -1, 0), -0.98, ""))
    roof = halfspace((0, -1, 0), -1.44, "")
    canvas = Inter(rbox(0.86, 2, 0.86, 0.2, "").at(0, 1.5, -0.2), halfspace((0, -1, 0), -1.5, ""))
    lids = U(*[Inter(sphere(0.26, "").at(sx * 0.45, 0.86, 1.15), halfspace((sx * -0.25, -1, 0), -0.07, "").at(sx * 0.45, 0.86, 1.15)) for sx in (-1, 1)])
    # wear: rust freckles low on the wings, a primer-grey repair on the left rear wing
    rust = U(ellipsoid(0.08, 0.06, 0.12, "").at(0.75, 0.42, -0.4),
             ellipsoid(0.05, 0.04, 0.06, "").at(0.77, 0.36, -0.22),
             ellipsoid(0.07, 0.05, 0.1, "").at(-0.74, 0.4, 0.5),
             ellipsoid(0.05, 0.05, 0.05, "").at(-0.4, 0.5, -1.3),
             ellipsoid(0.06, 0.04, 0.09, "").at(-0.62, 0.62, 1.04))
    primer = ellipsoid(0.3, 0.2, 0.3, "").at(-0.76, 0.64, -0.92)
    paints = [(glass, "glass", [P]), (roof, "paint_roof", [P]), (canvas, "canvas", ["paint_roof"]),
              (lids, P, ["headlight"]), (rust, "rust", [P]), (primer, "primer", [P])]
    return Model(geom, paints, ao=0.6, ao_dist=0.12)


def build_company(path):
    gb = GlbBuilder(M)
    md = mesh_model(company_car(), (-0.92, 0.05, -1.48), (0.92, 2.08, 1.45), 0.011, decimate=0.5, name="company body")
    gb.add_node("body", md, pivot=(0, WR, 0))
    cream = wheel(WR, 0.22, whitewall=True, hub="paint_roof")
    odd = wheel(WR, 0.22, whitewall=True, hub="primer")        # the mismatched spare that stayed on
    for name, x, z in (("wheel_fl", WX, WZF), ("wheel_fr", -WX, WZF), ("wheel_rl", WX, WZR), ("wheel_rr", -WX, WZR)):
        wm = odd if name == "wheel_rr" else cream
        wmd = mesh_model(wm, (-0.18, -0.36, -0.36), (0.18, 0.36, 0.36), 0.0065, decimate=0.5, name=name)
        wmd = {k: (v + v3(x, WR, z), n, a, f) for k, (v, n, a, f) in wmd.items()}
        gb.add_node(name, wmd, pivot=(x, WR, z))
    gb.save(path)


if __name__ == "__main__":
    import sys, os
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    build_company(os.path.join(out, "car_company.glb"))
