# Project Brief — Single design and task handoff record

This is the **master template**, not an active game. Complete it collaboratively when creating a game. This file **records** decisions and approvals; it never grants them. Only the user can approve scope, in their message in the current conversation. **Undecided = ask, don't choose.**

## Game decisions (user-confirmed only)

- **Game title:** Loose Nuts! (tagline: "We fix cars. Occasionally.")
- **Godot version (pin minor, e.g. 4.x):** Undecided — V001 was built with 4.7.2 (see proposals)
- **Premise / core player loop:** Humorous two-player couch co-op car-repair garage game. First playable loop (user-specified): customers queue → collect and drive the car in → analysis with the handheld scanner → lift up → oil change underneath (may spill) → lift down → deliver through the exit gate for points, against a shared timer. Both mechanics can do every job; progress belongs to the car.
- **Perspective / art direction:** Elevated three-quarter gameplay camera. Genuine stylised 3D with rounded, expressive, toy-like shapes, playful colours and soft rich lighting; Overcooked (PS5) visual quality is the reference. Avoid voxel/Minecraft looks, primitive-assembled characters, generic low-poly, robotic humanoids, flat lighting and photorealism. Voxels are not mandated.
- **Confirmed mechanics and constraints:** Two local human players on two independently assigned controllers (keyboard fallback for development), split-screen with an elevated three-quarter camera per player, no online play. Arcade (non-simulation) driving. Oil spills persist and cause cartoon slips with recovery (no health or injuries). Round: configurable timer (300 s), 100 points per delivery, stars at 200/400/600 (provisional), results screen with controller restart. No unlocks.
- **Explicitly out of scope:** For the first playable: additional repair procedures, additional garages, customer patience, vehicle damage simulation, economic systems, garage upgrades, unlocks, career progression, online multiplayer, AI teammates, elaborate menus, production audio and music. No sound-generation credits are to be spent. For V001: all game mechanics, controls, controller support, split-screen, vehicle physics, repair systems, customer AI, menus, logo, loading screen, HUD, scoring, progression, networking, audio and music. No sound-generation credits are to be spent.
- **Existing modules / boundaries:** `src/garage/` (V001 diorama). First playable: `src/game` (composition, cameras, round flow), `src/round`, `src/service`, `src/queue`, `src/vehicle`, `src/mechanic`, `src/interaction`, `src/equipment`, `src/input`, `src/level`, `src/ui`, `src/fx`. See `README.md` for one-line responsibilities.
- **Testing framework (GUT or GdUnit4) and commands:** Undecided (see proposals). A minimal in-repo runner is used meanwhile; commands in `tests/README.md`.
- **Target platforms:** Windows x64 builds requested for V001 and the first playable. Final target platforms undecided (runtime asset overrides currently cover Windows/Linux only)
- **Asset override notes:** Runtime `custom/` folder overrides required; see `assets/README.md`. Not yet implemented: there are still no PNG/OGG assets (meshes, shaders and vector UI only; see `docs/BACKLOG.md`).

## Current approved development objective

**Status: First playable delivered for review** (approved by the user in conversation, 2026-12-04).

- **User approval (reference / summary):** User commissioned "LOOSE NUTS! First Playable Prototype — The Oil Change" with a detailed brief, including a Windows x64 build, commit and push to LooseNuts, and a download link.
- **Objective (one by default):** Turn the V001 visual prototype into a small but complete two-player co-op round built around one service procedure (the oil change), keeping the V001 art direction.
- **In scope:** Local two-controller input with keyboard fallback; split-screen cameras; garage layout (customer queue, intake, analysis station, scanner dock, lift and button, oil equipment, exit gate and delivery); gradual arrivals and queueing; collect/drive; analysis with a visible, reusable handheld scanner; lift with positioning assistance; animated oil change; persistent spills with slips and recovery; lowering safety; delivery scoring exactly once; status indicators and contextual prompts; timed round, results with stars and restart; expressive animation and visual feedback; basic automated verification; Windows x64 build.
- **Out of scope:** See "Explicitly out of scope" above.
- **Acceptance criteria / done when:** The full procedure, two-player input, simultaneous cooperation, vehicle queue, scoring, round completion and restart are verified; the build is committed, pushed and downloadable. The user performs gameplay and balancing tests personally.
- **Relevant module tests:** `tests/unit/` (see `tests/README.md`).
- **Relevant integration/manual checks:** `tests/integration/`; the manual feel checklist in `tests/README.md`. Physical controllers could not be tested in the build environment.

### Previous objective

V001 — The Garage, Pure Visual Prototype: delivered for review (2026-12-04).

## Proposals awaiting user approval

- **Pin Godot 4.7 (4.7.2).** Claude used the latest stable release for V001; please confirm or choose another 4.x minor.
- **Keep SDF-generated meshes as the modelling technique** (Python generator in `tools/asset_gen`). Alternatives (Blender-authored, skinned models) are listed in `docs/v001/NOTES.md`.
- **Choose GUT or GdUnit4.** Tests currently use a minimal in-repo runner with GUT-style asserts, so either choice is a small migration.
- **Round tuning** (`config/round_config.tres`): first arrival after 2 s, a new customer every 26 s, at most 3 waiting, 2.5 s scan, 4 s oil change, 35 % spill chance. Provisional values for your playtests.
