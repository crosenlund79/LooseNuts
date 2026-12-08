# Keyboard-only Test Mode (development / playtest utility)

**What it is:** an internal option for testing through streaming clients (Shadow PC in a
browser) where mouse capture is unreliable. It is not a commercial control scheme or an
accessibility feature. Approved by the user on 2026-12-08.

**How to switch it on:** in the full game (`scenes/main.tscn`, the Windows build), press
**Esc** (or **P**, if the browser keeps Esc for itself) to open the pause / settings menu.
**Tab** to "Keyboard-only Test Mode", **Enter** (or Left / Right) to toggle it. The choice and the
sensitivity are saved to `user://settings.cfg` (Windows:
`%APPDATA%\Godot\app_userdata\Loose Nuts\settings.cfg`) and restored at the next start. While it
is on, a purple "KEYBOARD TEST MODE" tag stays on screen.

## How the requested principles map onto Loose Nuts

Loose Nuts never used the mouse: both players are on controllers or their own keyboard keys,
the cameras are fixed elevated three-quarter views, and nothing is aimed. So:

| Requested principle | In Loose Nuts |
| --- | --- |
| Arrow keys replace mouse look / aiming | **Not applicable**: there is no camera rotation or aiming. The arrow keys keep their existing job (player 2's movement and driving), so no binding is lost. |
| Smooth, continuous movement while holding arrows; adjustable sensitivity | **Keyboard steering sensitivity** (1–10). At 10, the default, held direction keys work exactly as before (instant). Lower values ramp held direction keys up and down (up to 0.5 s at 1), which gives keyboards analogue-like steering and throttle. Applies to both keyboard players while the mode is on. |
| WASD keeps normal movement | Unchanged (player 1). |
| F / Q replace primary / secondary mouse actions | **F** = Use (same as E) for player 1; **Q** = Grab / drop, as before. Player 2 keeps Enter / "/". |
| Tab / Shift+Tab navigate UI, Enter activates, Esc back / pause | Settings menu: all of them. Mission map: Tab / Shift+Tab cycle the vehicle class, Enter starts the job. Map results: Tab switches between "Back to map" and "Play again", Enter (or E, F, controller A) activates the highlighted one. Esc pauses anywhere in the main scene. |
| Gameplay, menus, equipment usable without mouse or controller | Already true (scanner, lift button, oil change, cars, gate: Use / Grab). |
| No virtual cursor; no mouse position, capture or clicks | None are used anywhere; the game never captures the mouse. |

## Keyboard layout with the mode on

| Action | Player 1 | Player 2 |
| --- | --- | --- |
| Walk / steer | W A S D | Arrow keys |
| Gas / brake-reverse (in a car) | W / S | Up / Down |
| Use (drive, get out, scan, oil, lift button) | E, **F** or Space | Enter (numpad Enter / 0) |
| Grab / drop / return scanner | Q | / (numpad .) |
| Pause / settings | **Esc** or **P** (either player) | |

| Screen | Keys |
| --- | --- |
| Mission map | Left / Right (A / D): drive to a garage. Up / Down (W / S) or **Tab / Shift+Tab**: vehicle class. E, F or Enter: start job |
| Round results (from the map) | **Tab**: switch focus. **Enter**, E or F: activate the focused choice (default: Back to map). Q or /: play again directly |
| Settings / pause menu | **Tab / Shift+Tab** (or Up / Down): move. **Enter**: select / toggle. Left / Right: change a value. **Esc** or P: close |

The settings menu itself (Esc, Tab, Enter) also works with the mode off, so the mode can be
switched on without a mouse. The menu offers: Resume, Keyboard-only Test Mode, Keyboard steering
sensitivity, Back to map (during a round from the map; that round is not scored) and Quit game.

## Not covered

- The menu is keyboard-only; a controller cannot open it (Start keeps its old job).
- `scenes/game.tscn` run on its own (editor only) has no settings menu.
- Browser clients may intercept some keys (Esc, Tab, F-keys) before the game sees them; P is
  the fallback for Esc. Not tested on Shadow PC (not available here).

Code: `src/settings/game_settings.gd` (persistent settings), `src/ui/settings_menu.gd`
(menu and tag), `PlayerInput.apply_settings()` (F alias, smoothing), `LooseNutsApp` (pause and
wiring), `MissionMap` / `LooseNutsGame` (Tab shortcuts). Tests:
`tests/unit/test_game_settings.gd`, `tests/unit/test_keyboard_test_input.gd`,
`tests/integration/test_keyboard_test_mode.gd`.

![Settings menu](phase1/screenshots/10_settings_menu.png)
![Map with the mode on](phase1/screenshots/11_keyboard_test_map.png)
![Results focus](phase1/screenshots/12_keyboard_test_results.png)
