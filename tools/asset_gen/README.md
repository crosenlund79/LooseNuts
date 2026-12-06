# Asset generator (Python, offline)

Every 3D model in `assets/models/` is produced by these scripts. No hand-modelled
or third-party assets are used.

## Technique

1. **SDF modelling** (`sdfkit.py`): shapes are signed-distance primitives (ellipsoids,
   rounded boxes, tapered capsules, tori, …) combined with *smooth* CSG
   (polynomial smooth-min/max). That blending gives organic, clay-like joins
   instead of visibly assembled primitives.
2. **Per-material meshing**: every leaf carries a material name. Each material
   region is meshed separately with marching cubes on `max(surface, region)`,
   so material seams follow clean curves. "Paint" layers (windows, stripes,
   overall bibs, blush, hazard stripes) are region fields that recolour the
   surface without changing its shape.
3. **Smooth normals** come from the analytic field gradient, not from the triangles.
4. **Baked ambient occlusion**: a short SDF occlusion march along the normal is
   stored in vertex colour (multiplied with the material colour in Godot).
5. **Decimation** with `fast_simplification` (quadric edge collapse) keeps
   triangle counts reasonable.
6. A minimal **glTF 2.0 writer** (`glb.py`) exports a node hierarchy. Characters
   are split at the joints (hips, head, cap, upper/lower arms, legs, feet), with node
   origins at the joint pivots, so Godot can pose and animate them as rigid parts.
   Cars split out body, wheels and bonnet in the same way.

## Regenerate

```bash
pip install numpy scikit-image fast-simplification
```

```bash
cd tools/asset_gen
```

```bash
python3 characters.py ../../assets/models
```

```bash
python3 vehicles.py ../../assets/models
```

```bash
python3 props.py ../../assets/models
```

First-playable gameplay props (lift with separate carriage, lift button, scanner and
dock, analysis console, drain caddy, oil spills, exit-gate boom) and the two playable
mechanics (`player_a`, `player_b`, with normal and knocked-out `face` / `face_ko` nodes):

```bash
python3 game_props.py ../../assets/models
```

```bash
python3 characters.py ../../assets/models player_a player_b
```

Little Yellow Car phase: the team's company car (`car_company.glb`: body, four wheels,
roof rack; the "LOOSE NUTS!" door art is a decal, not geometry) and the mission-map
props (six destination buildings, two house styles, a round tree):

```bash
python3 company_car.py ../../assets/models
```

```bash
python3 map_props.py ../../assets/models
```

2D graphics (PNG, `template_` fallbacks for the `custom/` override resolver): the door
art and the twelve fictional brand badges. Needs Pillow and the Inter Black font
(Debian/Ubuntu package `fonts-inter`; the path is set at the top of the script):

```bash
python3 graphics.py ../../assets/graphics
```

A single prop can be rebuilt by name, e.g. `python3 props.py ../../assets/models lift`.
Then open or re-import the project in Godot.

Material names come from `palette.py`. `src/garage/materials.gd` adds
shading features (rim light, clearcoat, subsurface, emission) by name prefix.
