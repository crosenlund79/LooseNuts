class_name GameSettings
extends RefCounted
## Player-facing settings that persist between runs (user://settings.cfg).
## Today only the Keyboard-only Test Mode, a development/playtest utility for
## streaming clients where mouse capture is unreliable (Loose Nuts needs no
## mouse at all; the mode adds keyboard aliases, smoothing and UI shortcuts).

const DEFAULT_PATH := "user://settings.cfg"
const SECTION := "keyboard_test"
const SENSITIVITY_MIN := 1
const SENSITIVITY_MAX := 10
## Time a held direction key takes to reach full deflection at the lowest
## sensitivity. The highest sensitivity is instant (normal keyboard feel).
const SLOWEST_RAMP := 0.5

var keyboard_test_mode := false
## Keyboard steering sensitivity, 1 (gentle) .. 10 (instant, the default).
var keyboard_sensitivity := SENSITIVITY_MAX


func set_sensitivity(v: int) -> void:
	keyboard_sensitivity = clampi(v, SENSITIVITY_MIN, SENSITIVITY_MAX)


## Seconds from released to full deflection for held direction keys.
func ramp_time() -> float:
	var t := float(SENSITIVITY_MAX - keyboard_sensitivity) / float(SENSITIVITY_MAX - SENSITIVITY_MIN)
	return t * SLOWEST_RAMP


## Missing or unreadable files leave the defaults in place.
func load_from(path := DEFAULT_PATH) -> void:
	if not FileAccess.file_exists(path):
		return
	var cf := ConfigFile.new()
	if cf.load(path) != OK:
		push_warning("GameSettings: could not read %s; using defaults." % path)
		return
	var on = cf.get_value(SECTION, "enabled", false)
	keyboard_test_mode = on if on is bool else false
	var s = cf.get_value(SECTION, "sensitivity", SENSITIVITY_MAX)
	set_sensitivity(int(s) if (s is int or s is float) else SENSITIVITY_MAX)


func save_to(path := DEFAULT_PATH) -> bool:
	var cf := ConfigFile.new()
	cf.set_value(SECTION, "enabled", keyboard_test_mode)
	cf.set_value(SECTION, "sensitivity", keyboard_sensitivity)
	var err := cf.save(path)
	if err != OK:
		push_warning("GameSettings: could not save %s (error %d)." % [path, err])
	return err == OK
