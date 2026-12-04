# First playable: The Oil Change (notes)

![Busy moment](screenshots/busy.png)

More: [slip and fall](screenshots/slip.png) · [delivery](screenshots/deliver.png) ·
[results screen](screenshots/end.png)

These are staged moments rendered by `tools/capture/capture_game.gd` on a software Vulkan
driver. On a GPU the image is the same, but the frame rate is unknown (see "Open risks").

## How it plays

The [README](../../README.md) lists the steps and controls. In short: collect, analyse
with the scanner, lift, change the oil, lower, deliver. Every step uses one contextual
**Use** button. A second **Grab** button handles the scanner. While driving, the
stick steers and the triggers are gas and brake/reverse.

## How it's built

| Area | Approach |
| --- | --- |
| Structure | `LooseNutsGame` composes small modules (see the README table). Rules live in plain classes with no scene dependency: `RoundState`, `ServiceJob`, `CustomerQueue`, `ArcadeDrive`, `SlipRules`, `DeviceAssigner`, `Interactions`, `Lift.alignment`. Nodes stay thin. No autoload singletons. |
| Progress ownership | Each car owns a `ServiceJob` (collected, scan progress, oil progress, delivered). Anyone can continue anyone's work, and delivery scoring is guarded so it happens once. |
| Input | `PlayerInput` reads one controller plus a keyboard layout per player and produces an `InputFrame` (held state and press edges). `DeviceAssigner` maps pads to players in connection order and handles hot-plugging. Tests and the capture tool drive the same `InputFrame`. |
| Interaction | `Interactions.resolve` decides, every frame, what each button would do and whether it's allowed. The same result drives the on-screen prompt pills, so a prompt never lies. Disabled actions show as greyed hints ("Scan first", "Clear below!", "Park in bay"). |
| Cars | Kinematic floating bodies with arcade handling: quick acceleration, strong brakes, reverse, and steering that fades in with speed plus a little at a crawl, so parking is easy. Springy body bounce, wheel spin and steer, exhaust puffs, and a cough for unserviced cars. When you get out on the lift, the car snaps square within ±32° and ~1.7 m. |
| Characters | V001 SDF character style, regenerated as two playable mechanics with an extra knocked-out face. A procedural pose blender animates rigid parts: idle, walk, carry, scan (device held up toward the car), oil change under the car, hop in and out, slide windmill, flat on the back with legs up, bouncy get-up, and a delivery cheer. |
| Slapstick | Running into a spill tips you into a slide, then a fall (X-eyes, cap pops, stars orbit), then a get-up. Any carried scanner flies off and lands. A short immunity after getting up prevents slip-locking. Walking slowly through oil is safe. "SECONDS WITHOUT AN ACCIDENT" resets to 0. |
| Readability | Above each car, a bubble shows the next step icon, three progress pips and a progress ring while work is underway. The gate refuses unfinished cars with a wobble and a red "missing" list. Each player's camera has its own prompts, a player marker, and a coloured silhouette when the mechanic is hidden behind a car. |
| Split-screen | Two `SubViewport`s render the same world from two smoothed, clamped cameras (elevated three-quarter view, look-ahead while driving). One shared HUD holds the timer, score and star progress. |
| Tuning | `config/round_config.tres` holds round length, points, star thresholds, arrival timing, task durations, lift speed, spill chance and maximum spills. |
| Assets | Still procedural only: generated `.glb` meshes, shaders and vector-drawn UI icons and button glyphs. There are no PNG/OGG files yet, so the `custom/` override resolver is still deferred (backlog). |

## Verification

- 42 automated tests, run headless in about 5 seconds (commands in `tests/README.md`).
  The integration tests play the real game scene through the input layer: the full
  procedure, two players in parallel with handed-over progress, the queue, the gate,
  scoring once, round end and restart, injected joypad and keyboard events per player,
  slipping, and lift safety.
- Bugs these tests caught and fixed: a car admitted from the queue could park
  outside the door (deadlocking the queue), and the scanner dock pickup range was
  narrower than its collider allowed.
- **Not tested: physical controllers.** The build machine has none. Joypad handling was
  verified only with injected `InputEventJoypadMotion` / `InputEventJoypadButton`
  events on devices 0 and 1. Button-art detection (Xbox / PlayStation / Nintendo) relies
  on the controller name the OS reports and is untested with real pads.

## Open risks

- **Performance** is unmeasured on real hardware. Two 3D views, car meshes of
  ~330k–500k source triangles (Godot generates LODs on import), SSAO, SSIL and 8K soft
  shadows. If it stutters, the first levers are shadow size, SSIL and lighter car meshes.
- **Feel** (walk speed, steering, parking forgiveness, slip threshold, task times) is
  first-pass and needs your playtest. The relevant constants are in `ArcadeDrive`,
  `Mechanic`, `SlipRules`, `Lift` and the round config.
- The Windows build was exported and its game data checked on the Linux runtime
  (headless). It was **not** launched on Windows.
