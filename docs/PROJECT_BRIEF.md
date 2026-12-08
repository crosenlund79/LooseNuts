# Project Brief — Single design and task handoff record

This brief is now the active record for **Loose Nuts!** (it began as the starter pack's master template). It **records** decisions and approvals; it never grants them. Only the user can approve scope, in their message in the current conversation. **Undecided = ask, don't choose.**

## Game decisions (user-confirmed only)

- **Game title:** Loose Nuts! (tagline: "We fix cars. Occasionally.")
- **Godot version (pin minor, e.g. 4.x):** **Godot 4.7.2** (confirmed by the user 2026-12-06)
- **Premise / core player loop:** Humorous two-player couch co-op car-repair game about a **travelling garage team** who drive their little yellow company car to customers and workshops. Creative direction (company car, mission map, fictional manufacturers, vehicle tiers, retro-funk music, engine-audio method): [DIRECTION.md](DIRECTION.md). First playable loop (user-specified): customers queue → collect and drive the car in → analysis with the handheld scanner → lift up → oil change underneath (may spill) → lift down → deliver through the exit gate for points, against a shared timer. Both mechanics can do every job; progress belongs to the car.
- **Perspective / art direction:** Elevated three-quarter gameplay camera. Genuine stylised 3D with rounded, expressive, toy-like shapes, playful colours and soft rich lighting; Overcooked (PS5) visual quality is the reference. Avoid voxel/Minecraft looks, primitive-assembled characters, generic low-poly, robotic humanoids, flat lighting and photorealism. Voxels are not mandated.
- **Confirmed mechanics and constraints:** Direction confirmed 2026-12-05; Phase 1 approved 2026-12-06: a miniature 3D mission map where the company car drives between destinations; star-based progression (per garage × class best score and 0–3 stars, only improvements add stars; destination thresholds 0/2/5/8/11/14 and class thresholds 0/3/6/9/12/15, configurable, never blocking); independent garage and vehicle-class selection; six vehicle tiers (classes without cars stay unavailable); fictional manufacturers (provisional names); the company car is never replaced; destinations temporarily reuse the existing workshop interior, clearly labelled as placeholders; Turbo Tunes is the map music. Implemented: two local human players on two independently assigned controllers (keyboard fallback for development), split-screen with an elevated three-quarter camera per player, no online play. Arcade (non-simulation) driving. Oil spills persist and cause cartoon slips with recovery (no health or injuries). Round: configurable timer (300 s), 100 points per delivery, stars at 200/400/600 (provisional), results screen with controller restart. No unlocks.
- **Explicitly out of scope:** For the Little Yellow Car commission: expanding repair mechanics; a full vehicle catalogue and unique garage interiors (deferred, 2026-12-06). For the first playable: additional repair procedures, additional garages, customer patience, vehicle damage simulation, economic systems, garage upgrades, unlocks, career progression, online multiplayer, AI teammates, elaborate menus, production audio and music. No sound-generation credits are to be spent. For V001: all game mechanics, controls, controller support, split-screen, vehicle physics, repair systems, customer AI, menus, logo, loading screen, HUD, scoring, progression, networking, audio and music. No sound-generation credits are to be spent.
- **Existing modules / boundaries:** `src/garage/` (V001 diorama). Phase 1: `src/app` (map ↔ round flow, saving), `src/map` (mission map world, navigation, HUD), `src/progression` (config, progress, save store), `src/brands` (manufacturer catalogue), `src/assets` (`custom/` override resolver), `src/audio` (engine sound), `src/settings` (persistent settings: Keyboard-only Test Mode), plus `CompanyCar`, `RoundContext` and `SettingsMenu`. First playable: `src/game` (composition, cameras, round flow), `src/round`, `src/service`, `src/queue`, `src/vehicle`, `src/mechanic`, `src/interaction`, `src/equipment`, `src/input`, `src/level`, `src/ui`, `src/fx`. See `README.md` for one-line responsibilities.
- **Testing framework (GUT or GdUnit4) and commands:** **GUT 9.7.1** (chosen by the user 2026-12-06), vendored in `addons/gut`; commands in `tests/README.md`.
- **Target platforms:** Windows x64 builds requested for V001 and the first playable. Final target platforms undecided (runtime asset overrides currently cover Windows/Linux only)
- **Asset override notes:** Runtime `custom/` folder overrides implemented (2026-12-06) for PNG and OGG/WAV: door art, brand badges, map music and (when generated) engine clips; see `assets/README.md`. Meshes and shaders are not overridable.

## Implemented vs. direction (2026-12-06)

Playable work lives on branch `claude/festive-heisenberg-xvv45c`. `main` still holds the original starter template; merging needs the user's approval.

| Area | State |
| --- | --- |
| V001 garage diorama (`scenes/garage.tscn`) | Implemented |
| Oil-change round: queue, driving, scanner, lift, oil change, spills and slips, gate, scoring | Implemented; unchanged in Phase 1 apart from the job banner, branded customer cars and map-aware results |
| Round timer, points and **0–3 stars per round** (`RoundState`, `RoundConfig`) | Implemented; reused by progression |
| Split-screen, two-controller input, prompts, results screen and restart | Implemented |
| Company car (pastel-yellow model, door art, map driving animation, parked outside the workshop) | Implemented (Phase 1) |
| Company-car engine sound | Player implemented; **audio not generated** (ElevenLabs key quota) |
| Mission map: island world, road travel, six destinations, garage and class selection, map HUD | Implemented (Phase 1); **every destination reuses the first workshop (placeholder)** |
| Map music (Turbo Tunes) | Implemented |
| Persistent star progression (per job best score and stars, thresholds, unlocks, save file `user://progress.json`) | Implemented (Phase 1) |
| Fictional manufacturers: 12 brands as data, original badges, badges on customer cars | Implemented (Phase 1); names provisional |
| Vehicle classes 1 and 3 (Junkers, Muscle cars) | Playable with the two existing car models |
| Vehicle classes 2, 4, 5, 6 and a full per-brand vehicle catalogue | Direction only (classes show "No cars yet") |
| Unique interiors per destination | Direction only |
| `custom/` asset-override resolver | Implemented and tested; exported-build check in `docs/phase1/NOTES.md` |
| Keyboard-only Test Mode (dev/playtest utility) and Esc settings/pause menu | Implemented (2026-12-08); [KEYBOARD_TEST_MODE.md](KEYBOARD_TEST_MODE.md) |
| Automated tests (GUT, 110) | Implemented |

## Current approved development objective

**Keyboard-only Test Mode — delivered for review (2026-12-08).** User request (2026-12-08): a separate, persistent, selectable Keyboard-only Test Mode in the game settings, as an internal development/playtest utility for Shadow PC in a browser (mouse capture problems); keep all existing input profiles; arrows for look/aim where applicable with smooth movement and adjustable sensitivity; WASD unchanged; F/Q for primary/secondary actions; Tab/Shift+Tab/Enter/Esc for UI; no virtual cursor or mouse dependency; lightweight; document the layout and include it in the next playable build, without unrelated changes. Result and adaptations: [KEYBOARD_TEST_MODE.md](KEYBOARD_TEST_MODE.md).

**Phase 1 status: delivered for review (2026-12-06); engine audio still blocked.**

- **User approval (reference / summary):** On 2026-12-06 the user approved "your proposed three-objective first phase" of "LOOSE NUTS! — The Little Yellow Car", with the rules recorded above, Godot 4.7.2, GUT, the `custom/` override system, Turbo Tunes (one Suno download credit) and the engine pilot (max six generations, hard cap 1,500 credits; the user resolves the API key limit separately).
- **Objective:** (1) company car + engine sound; (2) mission map with stars from existing rounds, garage and vehicle-class selection, travel animation and map music, each destination launching the existing oil-change round; (3) brand universe as data and logos on customer cars.
- **In scope / out of scope:** Priorities: the company car, the map's visual charm and a functional progression foundation, preserving the existing garage gameplay. Out: expanding repair mechanics, a full vehicle catalogue, unique garage interiors.
- **Acceptance criteria:** Basic verification, commit and push, playable Windows build with a download link; the user does detailed playtesting.
- **Open dependency:** ElevenLabs API key quota (13 credits left on 2026-12-06; the first engine request needs 242). Pilot consumption so far: 0 of 6 generations, 0 of 1,500 credits.
- **Delivery notes:** [phase1/NOTES.md](phase1/NOTES.md).

### Previous objectives

- Reconcile docs and identify Little Yellow Car dependencies (2026-12-05): done.
- First Playable — The Oil Change: delivered for review (2026-12-04). Windows build delivered; physical controllers untested. Scope and verification: [playable/NOTES.md](playable/NOTES.md).
- V001 — The Garage, Pure Visual Prototype: delivered for review (2026-12-04).

## Proposals awaiting user approval

- **Keep SDF-generated meshes as the modelling technique** (Python generator in `tools/asset_gen`). Alternatives (Blender-authored, skinned models) are listed in `docs/v001/NOTES.md`.
- **Round tuning** (`config/round_config.tres`): first arrival after 2 s, a new customer every 26 s, at most 3 waiting, 2.5 s scan, 4 s oil change, 35 % spill chance. Provisional values for your playtests.
- **Manufacturer names and badges:** see the naming- and logo-risk notes in [DIRECTION.md](DIRECTION.md) (Chevroloco, Lamborweenie, Bayerbolt).
- **Next phase candidates (not approved):** engine audio once the key allows it; cars for Everyday, Classics, Sports and Hypercars; unique destination interiors; faster Suno tracks for rounds.
