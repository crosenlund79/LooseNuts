# Deferred observations — not approved tasks

Record only observations found during approved work. An item here is **not** permission to implement or add to the current objective.

| Date | Observation | Context |
| --- | --- | --- |
| 2026-12-04 | ~~Runtime asset-override resolver not implemented.~~ Implemented 2026-12-06 for PNG and OGG/WAV. Still open: decide whether meshes (`.glb`) should become user-overridable. | V001 visual prototype |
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
| 2026-12-04 | ~~Test framework still undecided.~~ GUT 9.7.1 chosen and adopted 2026-12-06. | First playable tests |
| 2026-12-04 | The V001 diorama's oil puddle (`prop_puddle.glb`) is missing most of its top surface (too thin for its marching-cubes grid), so it mostly shows as a dark outline. The gameplay spills were regenerated thicker and flattened in-game; the V001 prop was left untouched. | First playable |
| 2026-12-05 | `main` still holds the starter template; all game work is on `claude/festive-heisenberg-xvv45c`. Merging (and a `backup-` tag first) needs the user's approval. | Reconciliation |
| 2026-12-05 | The connected ElevenLabs API key has a separate 20,000-credit key quota, which was almost used up (35 left) on 2026-12-05, although the account had ~98,000 credits. Check the key quota before planning any generation. | Little Yellow Car |
| 2026-12-05 | Suno downloads cost one download credit per song (14 left on 2026-12-05) and need the user's approval each time. Download each chosen track once and keep the converted OGG in the repo. | Little Yellow Car |
| 2026-12-05 | The asset-override contract only covers PNG and OGG. Music from Suno arrives as MP3/WAV, so convert it to OGG Vorbis before packaging. Decide whether long music tracks should be overridable like other audio. | Little Yellow Car |
| 2026-12-06 | Engine audio still blocked: the ElevenLabs key had 13 credits left (242 needed for the 22 s pilot). Two refused attempts cost nothing. The company car is silent until the clips exist. | Phase 1 |
| 2026-12-06 | Only two car models exist (bubble, coupe), so only Junkers and Muscle cars are playable; Everyday, Classics, Sports and Hypercars show "No cars yet". With the default thresholds the playable jobs can give 6 destinations × 2 classes × 3 = 36 stars, enough to open every destination. | Phase 1 |
| 2026-12-06 | Every destination reuses the first workshop interior (labelled "placeholder workshop"). Garage names also appear on the workshop's own signs ("LOOSE NUTS GARAGE"), which don't change per destination. | Phase 1 |
| 2026-12-06 | Map frame rate on real GPUs is unmeasured. The map has ~70 trees/bushes and 10 houses as separate SDF meshes, SSAO, glow and fog. Instancing (MultiMesh) or lighter tree meshes may be needed. | Phase 1 |
| 2026-12-06 | Map signs are Label3D drawn without depth test, so a sign can overlap its building from some angles while driving. Readable, but could be polished. | Phase 1 |
| 2026-12-06 | No way to reset progress in-game. Delete `progress.json` in the Godot user folder (Windows: `%APPDATA%\Godot\app_userdata\Loose Nuts`) to start over. A corrupt save is renamed `progress.json.bad` and the game starts fresh. | Phase 1 |
| 2026-12-06 | Brand badges are only shown on the cars' doors and in the map; the cars themselves are the same two models in every brand's colours. Distinct shapes per brand belong to the deferred vehicle catalogue. | Phase 1 |
| 2026-12-06 | Possible naming and logo conflicts (Chevroloco, Lamborweenie, Bayerbolt) are listed in DIRECTION.md for the user's decision before any commercial use. | Phase 1 |
| 2026-12-06 | The company car's pastel yellow (#ffeb7a) reads quite creamy/beige under the AGX tonemapper, especially small on the map. A slightly more saturated paint may read better; judge in playtests. | Phase 1 |
| 2026-12-08 | The Esc settings/pause menu exists only to host the Keyboard-only Test Mode. It is keyboard-only: controllers can't open it (Start already restarts on the results screen), and `scenes/game.tscn` on its own has none. A full pause menu for players would be a separate decision. | Keyboard test mode |
| 2026-12-08 | Browser streaming clients may grab Esc, Tab or F-keys before the game sees them. P is a fallback for Esc; Tab has no fallback (Up / Down work in the menu and on the map). Untested on Shadow PC. | Keyboard test mode |
| 2026-12-08 | Round prompts still show only E as player 1's Use key; F (test mode) is documented but not drawn. | Keyboard test mode |
