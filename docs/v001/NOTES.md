# V001 — The Garage: technique and honest assessment

![Overview](screenshots/overview_4k.png)

Close-ups: [mechanic A](screenshots/closeup_mechanic_a.png) ·
[mechanic B](screenshots/closeup_mechanic_b.png) ·
[arriving car](screenshots/closeup_car_arriving.png) ·
[car on lift](screenshots/closeup_car_on_lift.png)

All screenshots are real-time Godot 4.7.2 Forward+ renders, frozen at vignette time 4.0 s.
They were rendered on a software Vulkan driver, so a GPU should look the same.
The overview uses the exact gameplay camera. The close-ups only move that camera.

## Graphical construction techniques

**No voxels.** Voxels would fight the rounded, toy-like target. Everything is
original and generated procedurally. There are no hand-modelled, bought or texture-painted assets.

| Layer | Technique |
| --- | --- |
| Modelling | Signed-distance-field (SDF) sculpting in Python (`tools/asset_gen`). Ellipsoids, rounded boxes, tapered capsules and tori are joined with smooth-min blending, which gives organic, clay-like joins (pear-shaped bodies, bulging wheel arches, a bulbous nose). |
| Meshing | Marching cubes, run once per material region, so colour seams (bib vs. shirt, window vs. paint, racing stripes) follow clean curves. Normals come from the analytic field gradient, so shading is perfectly smooth. Quadric decimation then cuts the triangle count. |
| Detail | "Paint" region fields add windows, stripes, blush, freckles, hazard stripes and pegboard holes without extra geometry. Cut-away CSG makes the engine bay, grille mouth and open drawer. |
| Shading | Baked SDF ambient occlusion lives in vertex colours. Godot `StandardMaterial3D` adds rim light on cloth and skin, subsurface scattering on skin, clearcoat on car paint and tools, and emissive lamps. |
| Surfaces | Procedural shaders with no textures: concrete slabs with painted bay lines and a hazard threshold, two-tone subway-tile walls with a red trim, an exterior with grass, driveway and road, hazard-striped door jambs, and an iridescent, rippling oil puddle. |
| Lighting | Warm low sun with soft PCSS shadows, sky ambient, four warm interior fills, a cool bounce light, a box-projected reflection probe, SSAO, SSIL, AgX tonemapping, mild glow and a saturation/contrast grade. |
| Animation | Characters are split at the joints into rigid parts (glTF nodes at the joint pivots) and posed and animated from script. The vignette (`vignette.gd`) is a pure function of time. The car rolls in on springy, coughing suspension with steam puffs; mechanic A loops fetch, rummage and return-with-spanner; mechanic B twitches while stars orbit him; the spanner and cap hover; oil drips; a hubcap spins; foliage sways; the clock creeps. |

## Visual strengths

- **The story reads instantly.** The leaking car on the lift, the oil puddle with its skid
  streak, the mechanic flat on his back with X-eyes, stars and a flying cap and
  spanner, the knocked-over wet-floor sign, the "DAYS WITHOUT AN ACCIDENT: 0" board,
  and a colleague hurrying for tools while a sick customer car coughs in.
- **The arriving car has real personality.** Droopy headlight "eyes", a wonky grille
  grin, a suitcase on the roof and steam puffs make it cute and readable from the gameplay camera.
- **The coupe is plainly under repair.** Bonnet up, readable engine (valve covers,
  air filter, battery, radiator, hoses), front wheel off and leaning on the lift post.
- **The set is coherent and toy-like:** saturated but controlled palette, chunky
  rounded props, hazard-yellow accents, thick cut-away walls, and strong
  silhouettes from an elevated three-quarter view.
- **Soft, warm lighting** with long shadows from the cut-away walls gives depth without muddiness.
- **Fully reproducible:** every asset is regenerated from code, and every frame from a time value.

## Shortcomings (honest)

- **Characters are charming but not yet at Overcooked level.** Mechanic A's face is
  expressive head-on, but the head, nose and body still read as a few blended
  blobs, and the hair is crude. Faces have no eyelids, eyebrow shapes or mouth
  shapes beyond simple carved forms.
- **The fallen mechanic only works from the gameplay angle.** The comedy reads
  overall, but his stubby legs (cartoon-stretched for this pose) foreshorten
  towards the camera. A pose authored with a real rig would hit harder.
- **Rigid-part animation** (no skinning) gives a slightly puppet-like walk, and
  joint seams are visible up close. Gameplay-quality animation needs skinned characters.
- **Mesh artefacts in extreme close-up:** slight stair-stepping on some material
  seams, and occasional speckles on large white cloth areas.
- **The middle-left floor is empty** until the car has driven in, and the walls above the tile band are plain.
- **No custom font:** signs use Godot's emboldened fallback font.
- **Steam puffs** are simple opaque blobs. Smoke sprites or a stylised shader would look softer.
- **Performance is unmeasured on real hardware.** The scene has about 2M triangles plus SSAO, SSIL, 8K
  shadows and MSAA 4x. It ran at about 1 FPS on the CPU software renderer used here; a
  desktop GPU should be fine, but this was not verified.

Overall: this convincingly looks like a stylised 3D garage party game, and the
staging and comedy read clearly. It is not yet at the finish of a commercial title,
mainly in character sculpting and animation. The biggest next quality jump would come from
hand-authored or Blender-sculpted, skinned characters, keeping the SDF pipeline for props and vehicles.

## Verification performed

- Scene renders correctly in real time (Godot 4.7.2, Forward+, lavapipe Vulkan), with
  frames checked across the loop (t = 0.5, 4, 7, 10.5, 16 s).
- Windows x64 release export completes. The exported pack (same preset) loads and
  renders without errors under the official Godot 4.7.2 **Linux** release runtime.
- **Not verified:** launching `LooseNuts.exe` on Windows. No Windows machine was available,
  and Wine could not initialise in the build sandbox.
