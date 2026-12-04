# Deferred observations — not approved tasks

Record only observations found during approved work. An item here is **not** permission to implement or add to the current objective.

| Date | Observation | Context |
| --- | --- | --- |
| 2026-12-04 | Runtime asset-override resolver not implemented. V001 uses only generated `.glb` meshes and procedural shaders, and the override contract covers PNG/OGG only. Decide whether meshes should become user-overridable before adding real textures or audio. | V001 visual prototype |
| 2026-12-04 | Characters are rigid jointed parts (no skinned skeleton). Fine for staged poses, but expressive gameplay animation would want skinned rigs, and joint seams show in close-ups. | V001 visual prototype |
| 2026-12-04 | Scene is heavy (~2M triangles, SSAO + SSIL, 8K soft shadows, MSAA 4x). Only verified on a software renderer; frame rate on real Windows GPUs is unmeasured. A quality preset or LODs may be needed. | V001 visual prototype |
| 2026-12-04 | Signage uses Godot's built-in fallback font (emboldened). A bespoke chunky display font would improve the look, but a font file is an asset that falls under the override contract. | V001 visual prototype |
| 2026-12-04 | Marching-cubes material seams show slight stair-stepping and occasional pin-holes in extreme close-ups (e.g. shirt/overall edges). | V001 visual prototype |
| 2026-12-04 | Generated `.glb` models (~60 MB) are committed so the project opens without Python. Consider Git LFS or regenerating in CI if the asset count grows. | V001 visual prototype |
| 2026-12-04 | Physical controllers were not tested (no hardware in the build environment). Joypad input was verified only with injected events on devices 0/1. Glyph style detection relies on SDL device names. | First playable |
| 2026-12-04 | Split-screen performance is unmeasured on real GPUs. Two 3D views, cars of ~330k–500k source triangles (Godot auto-LODs), SSAO + SSIL and 8K shadows. A graphics-quality preset or lighter car meshes may be needed. | First playable |
| 2026-12-04 | No in-game way to quit (Alt+F4 / closing the window) and no pause. Out of scope (no menus) but worth a decision. | First playable |
| 2026-12-04 | The analysis bay sits on the straight line between intake and lift, so a car parked there forces the next car to drive round it, and parked cars cannot be pushed. That congestion may be fun or annoying; check it in playtests. | First playable |
| 2026-12-04 | `get_stack()` line numbers in test failures only work in debug runs (fine for the editor binary). | First playable tests |
| 2026-12-04 | Test framework still undecided (GUT vs GdUnit4); a minimal in-repo runner is used meanwhile. | First playable tests |
| 2026-12-04 | The V001 diorama's oil puddle (`prop_puddle.glb`) is missing most of its top surface (too thin for its marching-cubes grid), so it mostly shows as a dark outline. The gameplay spills were regenerated thicker and flattened in-game; the V001 prop was left untouched. | First playable |
