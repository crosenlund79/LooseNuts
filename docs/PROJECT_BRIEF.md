# Project Brief — Single design and task handoff record

This brief is now the active record for **Loose Nuts!** (it began as the starter pack's master template). It **records** decisions and approvals; it never grants them. Only the user can approve scope, in their message in the current conversation. **Undecided = ask, don't choose.**

## Game decisions (user-confirmed only)

- **Game title:** Loose Nuts! (tagline: "We fix cars. Occasionally.")
- **Godot version (pin minor, e.g. 4.x):** Undecided — V001 was built with 4.7.2 (see proposals)
- **Premise / core player loop:** Humorous two-player couch co-op car-repair game about a **travelling garage team** who drive their little yellow company car to customers and workshops. Creative direction (company car, mission map, fictional manufacturers, vehicle tiers, retro-funk music, engine-audio method): [DIRECTION.md](DIRECTION.md). First playable loop (user-specified): customers queue → collect and drive the car in → analysis with the handheld scanner → lift up → oil change underneath (may spill) → lift down → deliver through the exit gate for points, against a shared timer. Both mechanics can do every job; progress belongs to the car.
- **Perspective / art direction:** Elevated three-quarter gameplay camera. Genuine stylised 3D with rounded, expressive, toy-like shapes, playful colours and soft rich lighting; Overcooked (PS5) visual quality is the reference. Avoid voxel/Minecraft looks, primitive-assembled characters, generic low-poly, robotic humanoids, flat lighting and photorealism. Voxels are not mandated.
- **Confirmed mechanics and constraints:** Direction confirmed 2026-12-05 (not yet built): a miniature 3D mission map where the company car drives between destinations; star-based progression; independent garage and vehicle-class selection; six vehicle tiers; fictional manufacturers; the company car is never replaced. Implemented: two local human players on two independently assigned controllers (keyboard fallback for development), split-screen with an elevated three-quarter camera per player, no online play. Arcade (non-simulation) driving. Oil spills persist and cause cartoon slips with recovery (no health or injuries). Round: configurable timer (300 s), 100 points per delivery, stars at 200/400/600 (provisional), results screen with controller restart. No unlocks.
- **Explicitly out of scope:** For the Little Yellow Car commission: expanding repair mechanics. For the first playable: additional repair procedures, additional garages, customer patience, vehicle damage simulation, economic systems, garage upgrades, unlocks, career progression, online multiplayer, AI teammates, elaborate menus, production audio and music. No sound-generation credits are to be spent. For V001: all game mechanics, controls, controller support, split-screen, vehicle physics, repair systems, customer AI, menus, logo, loading screen, HUD, scoring, progression, networking, audio and music. No sound-generation credits are to be spent.
- **Existing modules / boundaries:** `src/garage/` (V001 diorama). First playable: `src/game` (composition, cameras, round flow), `src/round`, `src/service`, `src/queue`, `src/vehicle`, `src/mechanic`, `src/interaction`, `src/equipment`, `src/input`, `src/level`, `src/ui`, `src/fx`. See `README.md` for one-line responsibilities.
- **Testing framework (GUT or GdUnit4) and commands:** Undecided (see proposals). A minimal in-repo runner is used meanwhile; commands in `tests/README.md`.
- **Target platforms:** Windows x64 builds requested for V001 and the first playable. Final target platforms undecided (runtime asset overrides currently cover Windows/Linux only)
- **Asset override notes:** Runtime `custom/` folder overrides required; see `assets/README.md`. Not yet implemented: there are still no PNG/OGG assets (meshes, shaders and vector UI only; see `docs/BACKLOG.md`).

## Implemented vs. direction (2026-12-05)

Playable work lives on branch `claude/festive-heisenberg-xvv45c`. `main` still holds the original starter template; merging needs the user's approval.

| Area | State |
| --- | --- |
| V001 garage diorama (`scenes/garage.tscn`) | Implemented |
| Oil-change round: queue, driving, scanner, lift, oil change, spills and slips, gate, scoring | Implemented |
| Round timer, points and **0–3 stars per round** (`RoundState`, `RoundConfig`) | Implemented; reuse it, don't reimplement |
| Split-screen, two-controller input, prompts, results screen and restart | Implemented |
| Automated tests (42, minimal in-repo runner) | Implemented |
| Mission map, travel animation, garage selection, vehicle-class selection | Direction only |
| Persistent star progression across missions (save data) | Direction only |
| Company car (pastel-yellow), fictional manufacturers, vehicle tiers 1–6 | Direction only |
| Engine audio, soundtrack, any OGG/PNG asset | Direction only. The method is agreed ([audio/ENGINE_AUDIO.md](audio/ENGINE_AUDIO.md)); nothing generated yet |
| `custom/` asset-override resolver | Not built; required with the first OGG/PNG asset |

## Current approved development objective

**Status: ON HOLD. Dependencies need answers before implementation** (commissioned by the user in conversation, 2026-12-05).

- **User approval (reference / summary):** "LOOSE NUTS! — The Little Yellow Car": company car, mission map, fictional automotive universe, vehicle progression, engine audio (method specified by the user, max 6 generations / 1,500 credits), retro-funk map music, Windows build and download link. On 2026-12-05 the user asked to reconcile the docs and identify the remaining dependencies before proceeding.
- **Objective:** Undecided. The commission bundles about five objectives, and the guidelines allow at most three per task. **(proposal) Phase 1:** (1) company car + engine sound; (2) mission map built from scratch, with stars from existing rounds, garage and vehicle-class selection, travel animation and map music, each destination launching the existing oil-change round; (3) brand universe as data and logos on customer cars. A full per-brand car roster would come later.
- **In scope / out of scope:** Pending the phase decision. Repair mechanics are not to be expanded.
- **Acceptance criteria:** Basic verification, commit and push, playable Windows build with a download link; the user does detailed playtesting.
- **Dependencies (open):**
  1. ElevenLabs API key quota: 35 credits left on the connected key; the engine recording needs ~242. The user must raise the key's limit.
  2. Map music: which retro-funk track is "selected" (proposal: Turbo Tunes), and approval to spend one Suno download credit (14 left).
  3. Scope: approve the Phase 1 split (or an explicit exception to the three-objective rule).
  4. Progression rules: how stars unlock destinations and vehicle classes (thresholds), and whether each destination reuses the current garage interior for now.
  5. Manufacturer names: confirm or replace the candidates (see the naming-risk note in DIRECTION.md).
  6. Not blocking, but recommended first: pin Godot 4.7.2 and choose GUT or GdUnit4.
- **Necessary subtask (rule-driven):** the `custom/` override resolver and its tests, because this objective introduces the first OGG assets.

### Previous objectives

- First Playable — The Oil Change: delivered for review (2026-12-04). Windows build delivered; physical controllers untested. Scope and verification: [playable/NOTES.md](playable/NOTES.md).
- V001 — The Garage, Pure Visual Prototype: delivered for review (2026-12-04).

## Proposals awaiting user approval

- **Pin Godot 4.7 (4.7.2).** Claude used the latest stable release for V001; please confirm or choose another 4.x minor.
- **Keep SDF-generated meshes as the modelling technique** (Python generator in `tools/asset_gen`). Alternatives (Blender-authored, skinned models) are listed in `docs/v001/NOTES.md`.
- **Choose GUT or GdUnit4.** Tests currently use a minimal in-repo runner with GUT-style asserts, so either choice is a small migration.
- **Round tuning** (`config/round_config.tres`): first arrival after 2 s, a new customer every 26 s, at most 3 waiting, 2.5 s scan, 4 s oil change, 35 % spill chance. Provisional values for your playtests.
- **Map music: Turbo Tunes** (120 BPM) as the "selected" mission-map and travel track; see the music table in [DIRECTION.md](DIRECTION.md).
- **Manufacturer names:** keep Fiasco, Renoodle and Lamborweenie; rework names that sit very close to real trademarks (BM Double-U, Porsh, Mercedes-Bends, Voltswagen, and possibly Ferrargh! and Bug Naughty) before any commercial use.
- **Phase 1 split of the Little Yellow Car commission** (see "Current approved development objective").
