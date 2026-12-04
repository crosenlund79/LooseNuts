class_name PlayerInput
extends RefCounted
## Reads one player's controller (by device id) plus that player's keyboard
## fallback keys, and derives button edges.  Devices are read directly, so two
## identical controllers never control the same mechanic.

enum Keys { WASD, ARROWS }

const DEADZONE := 0.2

var player := 0
var joy_device := -1            # -1 = no controller assigned
var keys := Keys.WASD
## When set, used instead of the devices (tests and bots).
var override: InputFrame = null

var frame := InputFrame.new()
var _prev := InputFrame.new()


func _init(player_index := 0, key_scheme := Keys.WASD) -> void:
	player = player_index
	keys = key_scheme


func poll() -> InputFrame:
	_prev.copy_held_from(frame)
	var f := InputFrame.new()
	if override:
		f.copy_held_from(override)
	else:
		_read_keyboard(f)
		if joy_device >= 0:
			_read_joypad(f)
	f.move = _deadzone(f.move)
	f.interact_pressed = f.interact and not _prev.interact
	f.pickup_pressed = f.pickup and not _prev.pickup
	f.confirm_pressed = f.confirm and not _prev.confirm
	frame = f
	return f


static func _deadzone(v: Vector2) -> Vector2:
	var l := v.length()
	if l < DEADZONE:
		return Vector2.ZERO
	return v / l * minf(1.0, (l - DEADZONE) / (1.0 - DEADZONE))


func _key(k: Key) -> bool:
	return Input.is_physical_key_pressed(k)


func _read_keyboard(f: InputFrame) -> void:
	var up: bool
	var down: bool
	var left: bool
	var right: bool
	if keys == Keys.WASD:
		up = _key(KEY_W)
		down = _key(KEY_S)
		left = _key(KEY_A)
		right = _key(KEY_D)
		f.interact = _key(KEY_E) or _key(KEY_SPACE)
		f.pickup = _key(KEY_Q)
		f.confirm = f.interact
	else:
		up = _key(KEY_UP)
		down = _key(KEY_DOWN)
		left = _key(KEY_LEFT)
		right = _key(KEY_RIGHT)
		f.interact = _key(KEY_ENTER) or _key(KEY_KP_ENTER) or _key(KEY_KP_0)
		f.pickup = _key(KEY_SLASH) or _key(KEY_KP_PERIOD)
		f.confirm = f.interact
	f.move = Vector2(float(right) - float(left), float(down) - float(up))
	f.throttle = 1.0 if up else 0.0
	f.brake = 1.0 if down else 0.0


func _read_joypad(f: InputFrame) -> void:
	var d := joy_device
	var stick := Vector2(Input.get_joy_axis(d, JOY_AXIS_LEFT_X), Input.get_joy_axis(d, JOY_AXIS_LEFT_Y))
	if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_LEFT):
		stick.x = -1.0
	if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_RIGHT):
		stick.x = 1.0
	if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_UP):
		stick.y = -1.0
	if Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_DOWN):
		stick.y = 1.0
	if stick.length() > f.move.length():
		f.move = stick
	var rt := Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT)
	var lt := Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT)
	if Input.is_joy_button_pressed(d, JOY_BUTTON_RIGHT_SHOULDER):
		rt = 1.0
	if Input.is_joy_button_pressed(d, JOY_BUTTON_LEFT_SHOULDER) or Input.is_joy_button_pressed(d, JOY_BUTTON_B):
		lt = 1.0
	f.throttle = maxf(f.throttle, rt)
	f.brake = maxf(f.brake, lt)
	f.interact = f.interact or Input.is_joy_button_pressed(d, JOY_BUTTON_A)
	f.pickup = f.pickup or Input.is_joy_button_pressed(d, JOY_BUTTON_X)
	f.confirm = f.confirm or Input.is_joy_button_pressed(d, JOY_BUTTON_A) or Input.is_joy_button_pressed(d, JOY_BUTTON_START)


## Which button art to show: "xbox", "ps", "nintendo" or "keyboard".
func glyph_style() -> String:
	if joy_device < 0 or override != null:
		return "keyboard"
	return style_for_name(Input.get_joy_name(joy_device))


static func style_for_name(joy_name: String) -> String:
	var n := joy_name.to_lower()
	for k in ["playstation", "dualsense", "dualshock", "ps3", "ps4", "ps5", "sony"]:
		if n.contains(k):
			return "ps"
	for k in ["nintendo", "switch", "joy-con", "pro controller"]:
		if n.contains(k):
			return "nintendo"
	return "xbox"


## Label of a keyboard key as printed on this keyboard layout.
static var _labels := {}


static func key_label(k: Key) -> String:
	if _labels.has(k):
		return _labels[k]
	var shown := k
	if DisplayServer.get_name() != "headless":
		var mapped := DisplayServer.keyboard_get_keycode_from_physical(k)
		if mapped != KEY_NONE:
			shown = mapped
	var s := _pretty(OS.get_keycode_string(shown))
	_labels[k] = s
	return s


static func _pretty(s: String) -> String:
	match s:
		"Enter", "Kp Enter":
			return "ENTER"
		"Space":
			return "SPACE"
		"Slash":
			return "/"
		"Period", "Kp Period":
			return "."
		"Comma":
			return ","
		"Minus":
			return "-"
		"Equal":
			return "="
		"Semicolon":
			return ";"
		"Apostrophe":
			return "'"
		"Bracketleft":
			return "["
		"Bracketright":
			return "]"
		"Backslash":
			return "\\"
		"Quoteleft":
			return "`"
	return s.to_upper()


func interact_key_label() -> String:
	return key_label(KEY_E) if keys == Keys.WASD else "ENTER"


func pickup_key_label() -> String:
	return key_label(KEY_Q) if keys == Keys.WASD else key_label(KEY_SLASH)
