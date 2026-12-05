# LOOSE NUTS!

*We fix cars. Occasionally.*

A humorous two-player couch co-op car-garage game.

## First playable — The Oil Change

Two mechanics, one garage, one shared timer. Customers queue outside and every car
needs the same service. Either mechanic can do any job, and work on a car carries
over whoever picks it up.

1. **Collect.** A customer car rolls halfway into the intake door and beeps. Get in and drive it.
2. **Analysis.** Park it in the blue **ANALYSIS** bay and get out. Grab the handheld
   scanner from its wall dock, scan the car (it needs an oil change) and put the
   scanner back, or just drop it somewhere.
3. **Lift.** Drive onto the yellow **LIFT** bay (it snaps into place when you get out)
   and press the big lift button.
4. **Oil change.** Walk under the raised car and change the oil. Sometimes it spills,
   and the puddle stays. Running through oil sends you flying. Walk slowly or go round it.
5. **Lower.** Press the button again (not while someone is underneath).
6. **Deliver.** Drive out through the **EXIT** gate: +100 points. Unfinished cars are
   stopped at the barrier, which shows what's missing.

A round lasts 5 minutes. Stars at 200 / 400 / 600 points (provisional; set in
`config/round_config.tres`). Restart from the results screen.

### Controls

| | Controller (one per player) | Player 1 keyboard | Player 2 keyboard |
| --- | --- | --- | --- |
| Move / steer | Left stick (or D-pad) | W A S D | Arrow keys |
| Use: drive, get out, scan, oil, lift button | **A** / Cross | E (or Space) | Enter |
| Grab / drop / return scanner | **X** / Square | Q | / (or numpad .) |
| Gas / brake-reverse (in a car) | RT / LT (or RB / LB, B brakes) | W / S | Up / Down |
| Play again (results screen) | A or Start | E | Enter |

Controllers are assigned in connection order: the first controller goes to player 1,
the second to player 2. A player without a controller uses their keyboard keys,
which also keep working alongside a controller. Unplugging and replugging gives the
pad back to the free player.

### Run it

- **Windows build:** unzip and run `LooseNuts.exe`. It opens straight into a round
  (maximised window). Alt+F4 quits.
- **Editor:** open the folder in **Godot 4.7.2** (Forward+), then press F5. The first
  open imports the generated models, which takes a minute.
- **Tests:** see [tests/README.md](tests/README.md).

### Code layout

| Path | What |
| --- | --- |
| `scenes/game.tscn` | Main scene (root node with `src/game/game.gd`) |
| `src/game/` | `LooseNutsGame`: builds the world, wires modules together, split-screen cameras, round flow |
| `src/round/` | `RoundConfig` (tunable resource) and `RoundState` (timer, score, stars) |
| `src/service/` | `ServiceJob`: one car's service progress (the car owns it, not a player) |
| `src/queue/` | `CustomerQueue`: arrivals, waiting line, intake admission |
| `src/vehicle/` | `Vehicle` (driving, autopilot, visuals) and `ArcadeDrive` (pure driving maths) |
| `src/mechanic/` | `Mechanic` (player character), `MechanicAnimator` (procedural poses), `SlipRules` |
| `src/interaction/` | `Interactions`: what each button does right now (also drives the prompts) |
| `src/equipment/` | `Lift`, `Scanner`, `OilSpills`, `ExitGate` |
| `src/input/` | `PlayerInput` (per-player controller/keyboard reading), `DeviceAssigner`, `InputFrame` |
| `src/level/` | `Layout` (all positions) and `GarageLevel` (builds the set) |
| `src/ui/` | `Hud` (shared), `WorldOverlay` (per view: car bubbles, prompts), `Icons` (vector glyphs) |
| `src/fx/` | Puffs, stars, confetti, splashes, pop-up text |
| `src/garage/` | V001 diorama scripts (`scenes/garage.tscn` still opens the V001 scene) |

## V001 — The Garage (pure visual prototype)

One real-time 3D diorama, seen from the eventual gameplay camera. It's an
artistic experiment, not a game: there are no controls, mechanics, UI or audio.

The scene tells one small story:

- A sickly little teal customer car rolls in through the open door, coughing steam.
- The red hot-rod coupe sits on the two-post lift with its bonnet open and its
  front wheel off. Its leaking engine has made an oil puddle.
- Mechanic **A** (blue overalls, backwards cap) hurries to the tool chest,
  rummages, and marches back holding a spanner aloft.
- Mechanic **B** (orange overalls, moustache) has slipped in the oil. He lies on
  his back with his legs in the air and X-eyes, while stars circle his head and his cap
  and spanner fly through the air.
- The wall sign says **DAYS WITHOUT AN ACCIDENT: 0**.

To see it, open `scenes/garage.tscn` in the editor and press F6.

### Project layout

| Path | What |
| --- | --- |
| `scenes/garage.tscn` | V001 scene (root node with `garage.gd`) |
| `src/garage/garage.gd` | Builds the set: shell, props, lighting, camera, signage |
| `src/garage/vignette.gd` | Staged looping animation; every frame is a pure function of time |
| `src/garage/materials.gd` | Upgrades imported materials by name (rim, clearcoat, emission, SSS) |
| `assets/models/*.glb` | Models generated by `tools/asset_gen` (committed so the project runs without Python) |
| `assets/shaders/` | Procedural floor, wall, ground, hazard-stripe and oil shaders (no textures) |
| `tools/asset_gen/` | Python SDF modelling scripts that regenerate every model ([README](tools/asset_gen/README.md)) |
| `tools/capture/` | Screenshot tools: `capture.gd` (V001) and `capture_game.gd` (staged gameplay moments); excluded from export |
| `tools/dev_preview/` | Single-model turntable preview (editor-only, excluded from export) |
| `docs/v001/` | Screenshots and the V001 notes on technique and an honest assessment |
| `docs/playable/` | Screenshots and notes for the first playable |

### Development rules

Read `CLAUDE.md`, `docs/GODOT_CLAUDE_GUIDELINES.md`, `docs/PROJECT_BRIEF.md` and
`docs/DESIGN_WORKFLOW.md` before changing anything. The creative direction (travelling team, yellow company car,
mission map, fictional manufacturers, retro-funk music, engine-audio method) is in
`docs/DIRECTION.md` and `docs/audio/ENGINE_AUDIO.md`. Only the user approves objectives.
