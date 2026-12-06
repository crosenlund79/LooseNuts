"""Mission-map buildings: one toy-like landmark per destination, plus houses.
Each faces +Z (towards the road), origin at ground level in the middle of its
plot.  The interiors of these destinations still reuse the first-playable
workshop; only the map buildings are distinct.

    python3 map_props.py ../../assets/models [names...]
"""
import math
import os
from sdfkit import *
from glb import GlbBuilder
from palette import M

def lin(r, g, b):
    """Colours below are written in sRGB; glTF wants linear."""
    return tuple(c ** 2.2 for c in (r, g, b))


M.update({
    "tin": dict(color=lin(0.55, 0.6, 0.64), rough=0.45, metal=0.5),
    "tin_rust": dict(color=lin(0.62, 0.33, 0.16), rough=0.8),
    "shed_dark": dict(color=lin(0.08, 0.07, 0.09), rough=0.9),
    "brick": dict(color=lin(0.72, 0.28, 0.17), rough=0.85),
    "trim_cream": dict(color=lin(0.98, 0.9, 0.74), rough=0.6),
    "awning_red": dict(color=lin(0.86, 0.15, 0.13), rough=0.7),
    "awning_white": dict(color=lin(0.95, 0.94, 0.9), rough=0.7),
    "facade_blue": dict(color=lin(0.3, 0.45, 0.8), rough=0.7),
    "facade_mint": dict(color=lin(0.5, 0.82, 0.68), rough=0.7),
    "facade_cream": dict(color=lin(0.96, 0.88, 0.7), rough=0.7),
    "roof_green": dict(color=lin(0.16, 0.48, 0.32), rough=0.6),
    "roof_red": dict(color=lin(0.78, 0.25, 0.18), rough=0.7),
    "roof_slate": dict(color=lin(0.3, 0.33, 0.42), rough=0.7),
    "hangar": dict(color=lin(0.55, 0.64, 0.75), rough=0.5, metal=0.3),
    "check_black": dict(color=lin(0.04, 0.04, 0.05), rough=0.6),
    "check_white": dict(color=lin(0.95, 0.95, 0.95), rough=0.6),
    "lux_white": dict(color=lin(0.97, 0.97, 0.96), rough=0.25),
    "gold": dict(color=lin(1.0, 0.72, 0.25), rough=0.2, metal=1.0),
    "carpet": dict(color=lin(0.75, 0.05, 0.12), rough=0.9),
    "palm_leaf": dict(color=lin(0.2, 0.62, 0.25), rough=0.7),
    "pump_red": dict(color=lin(0.9, 0.2, 0.18), rough=0.35),
    "screen": dict(color=lin(0.3, 0.9, 0.85), rough=0.2),
    "wall_pink": dict(color=lin(1.0, 0.7, 0.68), rough=0.8),
    "wall_sky": dict(color=lin(0.66, 0.84, 1.0), rough=0.8),
    "door_wood": dict(color=lin(0.55, 0.32, 0.18), rough=0.7),
})


def slab(w, d, m="concrete"):
    return rbox(w, 0.24, d, 0.08, m).at(0, 0.02, 0)


def gable(w, d, h, base, m, overhang=0.25):
    """Pitched roof prism, ridge along X."""
    body = rbox(w + overhang * 2, h + 0.2, d + overhang * 2, 0.06, m).at(0, base + h / 2, 0)
    s = (d / 2 + overhang) / h
    n = math.hypot(1, s)
    a = halfspace((0, 1 / n, s / n), (base + h) / n, m)
    b = halfspace((0, 1 / n, -s / n), (base + h) / n, m)
    return Inter(Inter(body, a, k=0.05), b, k=0.05)


def window(w, h, depth=0.3):
    return rbox(w, h, depth, 0.06, "")


def tyre_stack(n, r=0.34, m="rubber"):
    return U(*[torus(r, 0.13, m).at(0, 0.14 + i * 0.26, 0) for i in range(n)], k=0.02)


def tree_ball(h, r, leaf="hedge"):
    return U(capsule((0, 0, 0), (0, h, 0), 0.12, "trunk"),
             sphere(r, leaf).at(0, h + r * 0.6, 0), sphere(r * 0.7, leaf).at(r * 0.5, h + r * 0.2, 0.1),
             sphere(r * 0.7, "hedge_dk").at(-r * 0.45, h + r * 0.3, -0.1), k=0.15)


# ----------------------------------------------------------------- landmarks

def rustys():
    """A crooked tin shed with a sagging roof, tyres and a drum."""
    walls = Displace(rbox(5.4, 2.8, 4.4, 0.12, "tin").at(0, 1.4, -0.6), lambda p: 0.025 * np.sin(p[:, 0] * 18.0))
    door = rbox(3.0, 2.2, 1.2, 0.1, "").at(0, 1.1, 1.6)
    walls = Sub(walls, door, k=0.05, material="shed_dark")
    roof = rbox(6.0, 0.18, 5.2, 0.06, "tin_rust").rot(4, 0, -3).at(0, 3.0, -0.5)
    roof = Displace(roof, lambda p: 0.04 * np.sin(p[:, 0] * 14.0) - 0.12 * np.exp(-((p[:, 0] - 0.6) ** 2 + (p[:, 2] + 0.4) ** 2)))
    parts = [slab(7.2, 7.2, "concrete"), walls, roof]
    parts.append(tyre_stack(4).at(-3.4, 0.1, 1.4))
    parts.append(tyre_stack(2).at(-3.2, 0.1, 2.3))
    parts.append(torus(0.34, 0.13, "rubber").rot(70, 0, 10).at(3.1, 0.45, 2.1))
    parts.append(cyl(0.38, 1.0, "drum_red", rr=0.06).at(3.2, 0.6, 0.6))
    parts.append(cyl(0.38, 1.0, "drum_blue", rr=0.06).rot(0, 0, 85).at(3.0, 0.45, -0.6))
    # crooked sign post
    parts.append(capsule((-2.6, 0.1, 2.9), (-2.75, 3.3, 2.95), 0.07, "wood_dk"))
    parts.append(rbox(2.0, 0.8, 0.12, 0.08, "wood").rot(0, 0, -6).at(-2.0, 3.25, 3.0))
    # a weed or two
    parts.append(sphere(0.35, "hedge").at(2.5, 0.25, 2.8))
    parts.append(sphere(0.25, "hedge_dk").at(-0.9, 0.2, 3.1))
    geom = U(*parts)
    rust = U(ellipsoid(1.2, 0.8, 3.0, "").at(-2.7, 0.4, -0.6), ellipsoid(0.8, 0.6, 2.0, "").at(2.7, 2.2, 0.0),
             ellipsoid(1.4, 0.5, 0.6, "").at(1.2, 0.3, 1.7))
    return Model(geom, [(rust, "tin_rust", ["tin"])], ao=0.7, ao_dist=0.25), (-3.8, -0.2, -3.8), (3.8, 3.8, 3.7)


def downtown():
    """Brick two-storey showroom with a striped awning and a city block beside it."""
    main = rbox(5.4, 4.6, 4.4, 0.12, "brick").at(-0.8, 2.3, -0.8)
    show = window(4.4, 1.8, 0.6).at(-0.8, 1.2, 1.4)
    main = Sub(main, show, k=0.04, material="shed_dark")
    parts = [slab(8.0, 7.4, "concrete"), main]
    parts.append(rbox(4.4, 1.8, 0.06, 0.02, "glass").at(-0.8, 1.2, 1.28))
    for x in (-2.0, -0.8, 0.4):
        parts.append(window(0.8, 1.0, 0.2).mat("glass").at(x, 3.3, 1.45))
        parts.append(rbox(1.0, 0.14, 0.3, 0.04, "trim_cream").at(x, 2.74, 1.5))
    parts.append(rbox(5.7, 0.3, 4.7, 0.1, "trim_cream").at(-0.8, 4.65, -0.8))
    # awning
    aw = rbox(5.0, 0.12, 1.3, 0.05, "awning_red").rot(-18, 0, 0).at(-0.8, 2.45, 1.9)
    parts.append(aw)
    # neighbour: a tall mint block with windows
    nb = rbox(2.4, 6.4, 3.6, 0.15, "facade_mint").at(3.2, 3.2, -1.2)
    for y in (1.4, 2.8, 4.2, 5.6):
        parts.append(rbox(1.6, 0.7, 0.2, 0.08, "glass").at(3.2, y, 0.62))
    parts.append(nb)
    parts.append(rbox(2.6, 0.25, 3.8, 0.08, "trim_cream").at(3.2, 6.45, -1.2))
    # rooftop billboard frame
    parts.append(capsule((-2.6, 4.7, -1.5), (-2.6, 5.6, -1.5), 0.05, "steel_dark"))
    parts.append(capsule((1.0, 4.7, -1.5), (1.0, 5.6, -1.5), 0.05, "steel_dark"))
    parts.append(rbox(4.2, 1.1, 0.14, 0.06, "sign_white").at(-0.8, 6.0, -1.5))
    # street lamp and a planter
    parts.append(capsule((2.0, 0.1, 2.8), (2.0, 3.0, 2.8), 0.06, "steel_dark"))
    parts.append(sphere(0.2, "headlight").at(2.0, 3.1, 2.8))
    parts.append(rbox(1.0, 0.5, 0.6, 0.08, "concrete").at(-3.6, 0.3, 2.6))
    parts.append(sphere(0.45, "hedge").at(-3.6, 0.75, 2.6))
    geom = U(*parts)
    stripes = U(*[rbox(0.42, 2, 3, 0.0, "").at(-3.1 + i * 0.84, 2.4, 1.9) for i in range(6)])
    return Model(geom, [(stripes, "awning_white", ["awning_red"])], ao=0.7, ao_dist=0.25), (-4.2, -0.2, -3.8), (4.6, 6.9, 3.6)


def pitstop():
    """Roadside fuel stop: striped canopy, two pumps, a kiosk and a pole sign."""
    parts = [slab(8.0, 7.6, "concrete")]
    canopy = rbox(5.8, 0.5, 3.4, 0.15, "awning_white").at(-0.6, 3.4, 1.0)
    parts.append(canopy)
    for x in (-3.0, 1.8):
        for z in (0.0, 2.0):
            parts.append(cyl(0.12, 3.2, "steel", rr=0.04).at(x, 1.7, z))
    for x in (-1.6, 0.4):
        parts.append(rbox(0.6, 1.3, 0.45, 0.12, "pump_red").at(x, 0.75, 1.0))
        parts.append(rbox(0.42, 0.32, 0.06, 0.04, "screen").at(x, 1.1, 1.24))
        parts.append(capsule((x + 0.3, 0.9, 1.0), (x + 0.42, 0.5, 1.2), 0.04, "hose"))
    kiosk = rbox(3.4, 2.6, 2.6, 0.15, "lux_white").at(-0.2, 1.3, -2.2)
    kiosk = Sub(kiosk, window(2.2, 1.2, 0.5).at(-0.6, 1.4, -0.9), k=0.03, material="shed_dark")
    parts.append(kiosk)
    parts.append(rbox(2.2, 1.2, 0.05, 0.02, "glass").at(-0.6, 1.4, -0.95))
    parts.append(rbox(3.6, 0.3, 2.8, 0.1, "facade_blue").at(-0.2, 2.75, -2.2))
    # pole sign with a disc
    parts.append(cyl(0.12, 5.2, "steel", rr=0.04).at(3.2, 2.6, 2.4))
    parts.append(cyl(0.8, 0.22, "awning_red", rr=0.08, axis=2).at(3.2, 5.4, 2.4))
    parts.append(cyl(0.6, 0.26, "awning_white", rr=0.08, axis=2).at(3.2, 5.4, 2.4))
    # tyre and an oil can display
    parts.append(tyre_stack(3).at(2.6, 0.1, -2.4))
    parts.append(cyl(0.3, 0.8, "drum_green", rr=0.05).at(-2.8, 0.5, -2.2))
    geom = U(*parts)
    band = Inter(halfspace((0, 1, 0), 3.45, ""), halfspace((0, -1, 0), -3.2, ""))
    return Model(geom, [(band, "awning_red", ["awning_white"])], ao=0.7, ao_dist=0.25), (-4.2, -0.2, -3.9), (4.2, 6.4, 3.8)


def heritage():
    """Classic cream showroom: columns, tall arched windows, green gable roof."""
    hall = rbox(6.2, 3.6, 4.6, 0.12, "facade_cream").at(0, 1.8, -0.6)
    for x in (-2.1, 0.0, 2.1):
        arch = U(rbox(1.1, 1.6, 1.0, 0.05, "").at(x, 1.6, 1.6), cyl(0.55, 1.0, "", axis=2).at(x, 2.4, 1.6))
        hall = Sub(hall, arch, k=0.03, material="glass")
    parts = [slab(8.0, 7.2, "concrete"), hall]
    parts.append(gable(6.2, 4.6, 1.5, 3.5, "roof_green").at(0, 0, -0.6))
    for x in (-3.0, -1.05, 1.05, 3.0):
        parts.append(cyl(0.2, 3.4, "trim_cream", rr=0.06).at(x, 1.8, 1.95))
        parts.append(rbox(0.55, 0.2, 0.55, 0.05, "trim_cream").at(x, 0.2, 1.95))
        parts.append(rbox(0.55, 0.2, 0.55, 0.05, "trim_cream").at(x, 3.5, 1.95))
    parts.append(rbox(6.8, 0.3, 0.9, 0.08, "trim_cream").at(0, 3.65, 1.9))
    # pediment emblem: a round gold medallion
    parts.append(cyl(0.45, 0.12, "gold", rr=0.04, axis=2).at(0, 4.35, 1.62))
    # steps and two topiary balls
    parts.append(rbox(3.0, 0.22, 0.8, 0.05, "concrete").at(0, 0.2, 2.6))
    for x in (-3.4, 3.4):
        parts.append(rbox(0.7, 0.6, 0.7, 0.1, "concrete").at(x, 0.35, 2.7))
        parts.append(sphere(0.48, "hedge").at(x, 1.05, 2.7))
    geom = U(*parts)
    return Model(geom, [], ao=0.7, ao_dist=0.25), (-4.2, -0.2, -3.8), (4.2, 5.8, 3.5)


def _checker(size, y0, y1):
    def f(p):
        c = (np.floor(p[:, 0] / size) + np.floor(p[:, 1] / size)) % 2 == 0
        inside = c & (p[:, 1] > y0) & (p[:, 1] < y1)
        return np.where(inside, -0.02, 0.02).astype(np.float32)
    return Leaf(f, "")


def turbo():
    """Motorsport hangar with a curved roof, chequered band, tyre walls and a flag."""
    shell = Inter(cyl(3.4, 5.2, "hangar", rr=0.15, axis=2).at(0, 0.2, -0.8), halfspace((0, -1, 0), -0.05, ""))
    door = rbox(3.6, 2.8, 1.0, 0.1, "").at(0, 1.4, 1.8)
    shell = Sub(shell, door, k=0.05, material="shed_dark")
    parts = [slab(8.4, 7.4, "concrete"), shell]
    parts.append(Inter(torus(3.45, 0.12, "awning_red", axis=2).at(0, 0.2, 1.8), halfspace((0, -1, 0), -0.1, "")))
    # tyre walls, red and white
    for i, x in enumerate((-3.6, -2.95, 2.95, 3.6)):
        parts.append(tyre_stack(3, 0.3, "awning_red" if i % 2 == 0 else "awning_white").at(x, 0.1, 2.6))
    # flag pole with a chequered flag
    parts.append(capsule((-3.4, 0.1, -2.6), (-3.4, 5.4, -2.6), 0.06, "steel"))
    parts.append(rbox(1.6, 1.0, 0.05, 0.02, "check_white").rot(0, 0, -6).at(-2.55, 4.9, -2.6))
    # rooftop spoiler (because of course)
    parts.append(rbox(3.0, 0.14, 0.7, 0.06, "awning_red").rot(-12, 0, 0).at(0, 3.95, -1.0))
    for x in (-1.1, 1.1):
        parts.append(capsule((x, 3.4, -1.0), (x, 3.85, -1.0), 0.06, "steel_dark"))
    geom = U(*parts)
    paints = [(_checker(0.4, 2.85, 3.25), "check_black", ["hangar"]),
              (Inter(_checker(0.25, 4.3, 5.5), halfspace((-1, 0, 0), 3.4, "")), "check_black", ["check_white"])]
    return Model(geom, paints, ao=0.7, ao_dist=0.25), (-4.3, -0.2, -3.9), (4.3, 5.6, 3.6)


def million():
    """Luxury glass dealership: white curves, gold trim, red carpet, a gold car on a plinth."""
    body = rbox(6.6, 3.8, 4.4, 1.2, "lux_white").at(0, 1.9, -0.9)
    body = Sub(body, rbox(5.6, 2.4, 1.6, 0.4, "").at(0, 1.5, 1.2), k=0.1, material="glass")
    parts = [slab(8.4, 7.6, "concrete"), body]
    parts.append(rbox(6.8, 0.18, 4.6, 0.09, "gold").at(0, 3.0, -0.9))
    parts.append(rbox(7.0, 0.3, 4.8, 0.15, "lux_white").at(0, 3.9, -0.9))
    # plinth with a little gold car
    parts.append(cyl(1.0, 0.4, "lux_white", rr=0.12).at(2.6, 0.25, 2.3))
    car = U(ellipsoid(0.7, 0.24, 0.36, "gold").at(2.6, 0.7, 2.3), ellipsoid(0.38, 0.2, 0.28, "gold").at(2.5, 0.88, 2.3), k=0.1)
    parts.append(car)
    # red carpet and rope posts
    parts.append(rbox(1.4, 0.04, 2.6, 0.02, "carpet").at(-0.6, 0.15, 2.4))
    for z in (1.6, 3.0):
        for x in (-1.5, 0.3):
            parts.append(cyl(0.06, 0.8, "gold", rr=0.02).at(x, 0.55, z))
            parts.append(sphere(0.09, "gold").at(x, 0.98, z))
    # palm trees
    for (x, z, lean) in ((-3.4, 2.4, 8), (3.6, -2.4, -6)):
        top = (x + math.sin(math.radians(lean)) * 3.2, 3.4, z)
        parts.append(round_cone((x, 0.1, z), top, 0.16, 0.1, "trunk"))
        for a in range(0, 360, 60):
            dx, dz = math.cos(math.radians(a)), math.sin(math.radians(a))
            parts.append(ellipsoid(0.9, 0.08, 0.28, "palm_leaf").rot(0, -a, -18).at(top[0] + dx * 0.7, top[1] - 0.1, top[2] + dz * 0.7))
    geom = U(*parts)
    return Model(geom, [], ao=0.7, ao_dist=0.25), (-4.3, -0.2, -3.9), (4.3, 4.3, 3.9)


def house(wall, roof):
    walls = rbox(3.0, 2.0, 2.6, 0.12, wall).at(0, 1.0, 0)
    walls = Sub(walls, rbox(0.7, 1.3, 0.4, 0.05, "").at(-0.6, 0.65, 1.3), k=0.02, material="door_wood")
    walls = Sub(walls, rbox(0.7, 0.6, 0.4, 0.06, "").at(0.7, 1.2, 1.3), k=0.02, material="glass")
    parts = [walls, gable(3.0, 2.6, 1.2, 1.95, roof)]
    parts.append(rbox(0.35, 0.9, 0.35, 0.05, "brick").at(0.8, 3.0, -0.4))
    parts.append(rbox(0.9, 0.1, 0.2, 0.04, "trim_cream").at(0.7, 0.88, 1.38))
    parts.append(sphere(0.4, "hedge").at(1.6, 0.3, 1.1))
    parts.append(sphere(0.12, "flower_pink").at(1.55, 0.62, 1.4))
    return Model(U(*parts), [], ao=0.7, ao_dist=0.2), (-1.9, -0.05, -1.7), (2.1, 3.6, 1.7)


BUILDINGS = {
    "rustys": rustys, "downtown": downtown, "pitstop": pitstop, "heritage": heritage,
    "turbo": turbo, "million": million,
    "house_a": lambda: house("wall_pink", "roof_red"),
    "house_b": lambda: house("wall_sky", "roof_slate"),
    "tree_round": lambda: (Model(tree_ball(1.2, 0.9), [], ao=0.6, ao_dist=0.2), (-1.4, -0.1, -1.4), (1.5, 3.0, 1.4)),
}


def build(name, out):
    model, bmin, bmax = BUILDINGS[name]()
    span = max(b - a for a, b in zip(bmin, bmax))
    h = 0.045 if span > 5 else 0.03
    gb = GlbBuilder(M)
    md = mesh_model(model, bmin, bmax, h, decimate=0.7, name=name)
    gb.add_node(name, md, pivot=(0, 0, 0))
    gb.save(os.path.join(out, "map_%s.glb" % name))


if __name__ == "__main__":
    import sys
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    for n in (sys.argv[2:] or list(BUILDINGS)):
        build(n, out)
