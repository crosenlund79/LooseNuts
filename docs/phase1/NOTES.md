# Phase 1 — The Little Yellow Car: delivery notes (2026-12-06)

Approved by the user on 2026-12-06 as three objectives: (1) company car and engine sound,
(2) mission map with progression, (3) the fictional brand universe. Priorities: the company
car, the map's visual charm and a working progression foundation, without changing the garage
gameplay. Rules and thresholds: [DIRECTION.md](../DIRECTION.md); status: [PROJECT_BRIEF.md](../PROJECT_BRIEF.md).

## What is in the build

- **Mission map** (`scenes/main.tscn`, now the main scene). A miniature island with one
  winding road, six destination buildings, houses, trees, lamps, clouds and an animated sea.
  The yellow company car drives along the road between garages, with acceleration, braking,
  lean, suspension bounce, spinning and steering wheels. The camera follows it. Turbo Tunes
  plays and loops.
- **Selection:** Left / Right drives to the previous / next open garage (it drives past a
  locked one to the next open one, and says how many stars a locked one needs). Up / Down
  picks the vehicle class. Use starts the job once the car has stopped.
- **Progression:** each garage × class job keeps its best score and 0–3 stars. Only an
  improvement adds stars to the total. The total opens garages and classes at the
  user-specified thresholds (`config/progression.tres`). Impossible configurations are
  repaired at load (with a warning) so play can't get stuck. Saved to
  `user://progress.json` after every round; a corrupt save is set aside and the game starts
  fresh.
- **Vehicle classes:** Junkers (bubble car) and Muscle cars (hot-rod coupe) are playable. The
  other four show "No cars yet" and cannot be started, whatever the star total.
- **Destinations reuse the first-playable workshop.** The map panel shows an orange
  "PLACEHOLDER WORKSHOP" tag and "Interior reuses the first workshop for now"; the round
  shows "Garage - Class" with a "placeholder workshop" tag under the timer.
- **Round:** unchanged rules. Customer cars come from the chosen class and wear the door
  badge of a fitting brand. The company car is parked outside the workshop. Results show
  "New best! +N progression stars" (or why nothing was gained), then Use = back to the map,
  Grab = play the same job again. The map then announces new stars and anything newly opened.
- **Brands:** twelve provisional manufacturers as data, each with its own original badge;
  see the table in DIRECTION.md.
- **`custom/` overrides:** door art, the twelve badges, the map music and (later) the engine
  clips can be replaced by files in `custom/` next to the game, read at start-up.

## Not in the build

- **Engine sound:** not generated. The ElevenLabs API key had 13 credits left (242 needed).
  Two attempts were refused at no cost; 0 of 6 generations and 0 of 1,500 credits used. The
  player code is ready; the car is silent until the clips exist (log:
  [audio/ENGINE_AUDIO.md](../audio/ENGINE_AUDIO.md)).
- Cars for Everyday, Classics, Sports and Hypercars; unique destination interiors; a full
  vehicle catalogue (all deferred by the user).

## Verification

| Check | Result |
| --- | --- |
| GUT suite (`addons/gut/gut_cmdln.gd`, headless) | **92 / 92 passed** (unit + integration; previous gameplay tests unchanged and passing) |
| Map, round with job banner and badges, results prompts, company car | Rendered and inspected (software Vulkan, screenshots below) |
| Windows export (`--export-release "Windows Desktop"`) | Succeeded; `addons/gut` and `tests/` excluded, graphics and music included |
| Exported pack runs (Linux release template, headless, 240 frames) | No script errors; only the expected "no audio for engine/…" warnings |
| `custom/` overrides on the exported pack (Linux release template, `custom/` next to the binary) | A valid override replaced a missing clip; a corrupt one fell back with a warning, no crash |
| On real Windows, with real controllers and GPU | **Not run** (no Windows machine or controllers here) |
| Audio playback (music loop, mixing) | **Not run** (no audio device; checked only that files load) |
| The parked company car in the round | Not visually checked (outside the gameplay cameras' usual view) |

## Screenshots

| | |
| --- | --- |
| ![Map start](screenshots/01_map_start.png) | ![Map with progress](screenshots/02_map_progress.png) |
| Fresh save at Rusty's Garage | Some stars earned; Downtown Motors open |
| ![Driving](screenshots/03_map_travel.png) | ![Late game](screenshots/04_map_late.png) |
| Driving between garages | Most garages open; Muscle cars selected |
| ![Round](screenshots/05_round_job_banner.png) | ![Results](screenshots/06_results_from_map.png) |
| A round started from the map (job banner, branded cars) | Results with progression line and map choices |
| ![Company car](screenshots/07_company_car.png) | ![Company car rear](screenshots/08_company_car_rear.png) |
| The company car | Rear: engine-lid grille, primer patch, roof rack |

![Brand badges](screenshots/09_brand_badges.png)

Badges, left to right: Fiasco, Wobbelwerk, Renoodle, Bayerbolt, Baronstahl, Schnellwerk;
Furore, Lamborweenie, Bellavelo, Fumble, Chevroloco, Brikk.

## Playtest hints

- Start over: delete `progress.json` in `%APPDATA%\Godot\app_userdata\Loose Nuts`.
- Try a replacement: put a PNG at `custom/graphics/brands/logo_fiasco.png` or an OGG at
  `custom/audio/music_map.ogg` next to `LooseNuts.exe` and restart.
- `scenes/game.tscn` still runs a single round without the map (editor only).
