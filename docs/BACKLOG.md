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
