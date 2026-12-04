# Project Brief — Single design and task handoff record

This is the **master template**, not an active game. Complete it collaboratively when creating a game. This file **records** decisions and approvals; it never grants them. Only the user can approve scope, in their message in the current conversation. **Undecided = ask, don't choose.**

## Game decisions (user-confirmed only)

- **Game title:** Loose Nuts! (tagline: "We fix cars. Occasionally.")
- **Godot version (pin minor, e.g. 4.x):** Undecided — V001 was built with 4.7.2 (see proposals)
- **Premise / core player loop:** Humorous two-player couch co-op car-repair garage game. Core loop undecided.
- **Perspective / art direction:** Elevated three-quarter gameplay camera. Genuine stylised 3D with rounded, expressive, toy-like shapes, playful colours and soft rich lighting; Overcooked (PS5) visual quality is the reference. Avoid voxel/Minecraft looks, primitive-assembled characters, generic low-poly, robotic humanoids, flat lighting and photorealism. Voxels are not mandated.
- **Confirmed mechanics and constraints:** Future requirement (context only): two local human players, two physical controllers, split-screen co-op, no online multiplayer.
- **Explicitly out of scope:** For V001: all game mechanics, controls, controller support, split-screen, vehicle physics, repair systems, customer AI, menus, logo, loading screen, HUD, scoring, progression, networking, audio and music. No sound-generation credits are to be spent.
- **Existing modules / boundaries:** `src/garage/` — V001 staged diorama only (set builder, vignette animation, material dressing). No gameplay modules.
- **Testing framework (GUT or GdUnit4) and commands:** Undecided until first implemented logic module
- **Target platforms:** Windows x64 build requested for V001. Final target platforms undecided (runtime asset overrides currently cover Windows/Linux only)
- **Asset override notes:** Runtime `custom/` folder overrides required; see `assets/README.md`. Not yet implemented — V001 has no PNG/OGG assets (see `docs/BACKLOG.md`).

## Current approved development objective

**Status: V001 delivered for review** (approved by the user in conversation, 2026-12-04).

- **User approval (reference / summary):** User commissioned "V001 — The Garage, Pure Visual Prototype" with an explicit brief and deliverables, including a Windows x64 build.
- **Objective (one by default):** One exceptionally appealing real-time 3D garage scene in Godot, from the gameplay camera, to test whether the intended artistic quality is achievable.
- **In scope:** Two cars (one arriving, one on a hydraulic lift with its bonnet open), two mechanics (one fetching a tool, one slipped in an oil puddle), an art-directed garage with the listed props, a small exterior, one gameplay camera, subtle staged animation, a Windows x64 build, screenshots, a technique note and an honest assessment.
- **Out of scope:** See "Explicitly out of scope" above.
- **Acceptance criteria / done when:** The scene renders correctly in real time, the exported build launches into it, and the deliverables are provided. The user personally evaluates artistic direction.
- **Relevant module tests:** None (no logic modules; staged presentation only).
- **Relevant integration/manual checks:** Scene renders headlessly via `tools/capture` (software Vulkan); Windows export builds; launch check (see V001 notes).

## Proposals awaiting user approval

- **Pin Godot 4.7 (4.7.2).** Claude used the latest stable release for V001; please confirm or choose another 4.x minor.
- **Keep SDF-generated meshes as the modelling technique** (Python generator in `tools/asset_gen`). Alternatives (Blender-authored, skinned models) are listed in `docs/v001/NOTES.md`.
