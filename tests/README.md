# Testing baseline (Godot 4)

Testing starts with the **first implemented module**, not with speculative starter-pack scaffolding.

- Pick **GUT or GdUnit4**, compatible with the pinned Godot 4.x minor version, once in `docs/PROJECT_BRIEF.md`.
- A **module** is an implemented component with one responsibility (usually `src/<module>/`). Give its essential logic headless automated tests where feasible.
- An **important interaction** is a contract between two or more modules that affects gameplay/state. Add automated integration tests for those contracts, updating them when either side changes.
- Visual, animation, audio and control **feel** also require a short, relevant **manual checklist**, since headless tests cannot establish quality of presentation.
- Document exact commands to run logic tests headlessly, and keep tests practical. Do not claim tests passed if Godot, the runner or dependencies are unavailable; state **not run and why**.
- Asset resolver tests must cover override precedence, missing/invalid fallback, supported formats and override-root selection, using an injected temporary folder (see `assets/README.md`). Exported-game verification follows guideline 4; if no export was approved, report it as pending.

## Loose Nuts: running the tests

Framework: **GUT 9.7.1** (MIT), vendored in `addons/gut/` and configured by `.gutconfig.json`
(dirs `res://tests/unit` and `res://tests/integration`, prefix `test_`). GUT and the tests
are excluded from exports.

After a fresh clone, import once so `class_name` scripts are registered:

```bash
godot --headless --path . --import
```

All tests (unit + integration), headless, about 10 seconds after import:

```bash
godot --headless --path . --fixed-fps 60 -s addons/gut/gut_cmdln.gd
```

One file (a name fragment of the script):

```bash
godot --headless --path . --fixed-fps 60 -s addons/gut/gut_cmdln.gd -gselect=test_progression
```

GUT exits with code 1 if any test fails. It also counts unexpected engine errors as failures;
tests that provoke errors on purpose mark them handled (`get_errors()`) and use
`assert_push_warning`.

- `tests/unit/`: pure logic: round timer/score/stars, service steps, customer queue,
  driving maths, slip rules, device assignment and input edges, lift alignment, the
  `custom/` asset resolver (precedence, invalid/missing fallback, PNG/OGG/WAV, root
  selection, with fixtures in `tests/fixtures/`), progression (thresholds, best-only
  stars, unlocks, never-blocking repair, save round-trip and corrupt saves), map
  navigation, the brand catalogue, the engine-sound mixer, and the Keyboard-only Test
  Mode (settings persistence, F alias, key smoothing, resync after the menu).
- `tests/integration/`: the real game scene without split-screen views. Scripted bots
  (`TestBot`) press buttons and move sticks through `PlayerInput.override`, the same
  path controller input takes. Covered: the full service procedure, two players working
  in parallel on shared car progress, the customer queue (no overlap, no deadlock),
  gate refusal of unfinished cars, scoring exactly once, round end, freeze and restart,
  simulated joypad/keyboard events routed to the right player, slipping and recovery,
  and lift safety. The app flow: map → job → round → results → map, with the result
  recorded and saved, and "Play again" staying in the same job; mission-map driving,
  locked destinations and start rules. The Keyboard-only Test Mode in the full app: Esc /
  Tab / Enter in the settings menu with pause, persistence across restarts, Tab on the map
  and results screens, and leaving a round from the menu unscored.

**Not covered by automation:** real physical controllers (headless Godot sees no
joypads; events are injected instead), frame rate on real GPUs, audio, and anything about feel.

## Manual checklist (feel and presentation)

Run with two real controllers plugged in before starting the game:

- [ ] Each controller moves only its own mechanic; unplug/replug returns the pad to the same player.
- [ ] Walking feels responsive: no slide on stop, quick turns, no stuck spots around props.
- [ ] Driving: forward, reverse and steering are easy at low speed; parking in the bay and on the lift needs no fiddling.
- [ ] Prompts show the right button art (Xbox / PlayStation / Nintendo / keyboard) and are readable in each half.
- [ ] Car status bubbles make the next step obvious without reading text.
- [ ] Scanner is clearly visible in hand; the oil change under the car is visible from the camera.
- [ ] Slipping looks funny, not punishing; you can't get trapped falling repeatedly.
- [ ] Delivery feels rewarding (confetti, +100, driver hops out and cheers).
- [ ] Results screen: stars animate; A / Start (either player) restarts cleanly.
- [ ] Frame rate stays smooth in split-screen on the target PC.

Mission map:

- [ ] The yellow company car reads as the team's car (doors, roof rack, worn charm) and its driving looks playful (bounce, wheels, lean).
- [ ] Left / Right drives to the next open garage; a locked one shows its star requirement; Up / Down changes the vehicle class.
- [ ] Locked and "No cars yet" classes are clear; the placeholder-workshop tag is visible on every destination.
- [ ] After a round, "Back to map" returns to the same garage, new stars are announced and newly opened places/classes are named.
- [ ] Progress survives quitting and restarting the game.
- [ ] Turbo Tunes plays on the map and loops without a click; the map frame rate is smooth on the target PC.

Keyboard-only Test Mode (on the streaming client it is meant for):

- [ ] Esc (or P) opens the menu; Tab / Shift+Tab / Enter / Left / Right work; nothing needs the mouse.
- [ ] The mode and sensitivity survive a restart; the purple tag shows while it is on.
- [ ] F works as Use for player 1; at sensitivity 10 driving feels as before, lower values steer more gently.
- [ ] Map Tab cycles classes; results Tab + Enter picks "Play again"; Esc in a round pauses the timer.
