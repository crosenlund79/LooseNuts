# Testing baseline (Godot 4)

Testing starts with the **first implemented module**, not with speculative starter-pack scaffolding.

- Pick **GUT or GdUnit4**, compatible with the pinned Godot 4.x minor version, once in `docs/PROJECT_BRIEF.md`.
- A **module** is an implemented component with one responsibility (usually `src/<module>/`). Give its essential logic headless automated tests where feasible.
- An **important interaction** is a contract between two or more modules that affects gameplay/state. Add automated integration tests for those contracts, updating them when either side changes.
- Visual, animation, audio and control **feel** also require a short, relevant **manual checklist**, since headless tests cannot establish quality of presentation.
- Document exact commands to run logic tests headlessly, and keep tests practical. Do not claim tests passed if Godot, the runner or dependencies are unavailable; state **not run and why**.
- Asset resolver tests must cover override precedence, missing/invalid fallback, supported formats and override-root selection, using an injected temporary folder (see `assets/README.md`). Exported-game verification follows guideline 4; if no export was approved, report it as pending.

## Loose Nuts: running the tests

Framework: the project currently uses a **minimal built-in runner** (`tests/framework/test_case.gd`,
`tests/run_tests.gd`, GUT-style `assert_*` names) because the GUT vs GdUnit4 choice is
still open in `docs/PROJECT_BRIEF.md`. Switching later means only renaming the base class
and asserts.

All tests (unit + integration), headless, about 5 seconds:

```bash
godot --headless --path . --import
```

```bash
godot --headless --path . --fixed-fps 60 -s res://tests/run_tests.gd
```

Only some files:

```bash
godot --headless --path . --fixed-fps 60 -s res://tests/run_tests.gd -- res://tests/integration/test_service_flow.gd
```

The import step is needed once after a fresh clone, so that `class_name` scripts are
registered. The runner exits with code 1 if any test fails.

- `tests/unit/`: pure logic (round timer/score/stars, service steps, customer queue,
  driving maths, slip rules, device assignment and input edges, lift alignment).
- `tests/integration/`: the real game scene without split-screen views. Scripted bots
  (`TestBot`) press buttons and move sticks through `PlayerInput.override`, the same
  path controller input takes. Covered: the full service procedure, two players working
  in parallel on shared car progress, the customer queue (no overlap, no deadlock),
  gate refusal of unfinished cars, scoring exactly once, round end, freeze and restart,
  simulated joypad/keyboard events routed to the right player, slipping and recovery,
  and lift safety.

**Not covered by automation:** real physical controllers (headless Godot sees no
joypads; events are injected instead), frame rate on real GPUs, and anything about feel.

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
