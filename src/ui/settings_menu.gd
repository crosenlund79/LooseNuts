class_name SettingsMenu
extends Control
## Pause / settings overlay of the full game (main scene), keyboard only:
## Esc (or P) opens and closes it, Tab / Shift+Tab (or Up / Down) move,
## Enter activates, Left / Right change a value. Drawn in the HUD's vector
## style; it never reads the mouse. While open the scene tree is paused by
## the app. When the Keyboard-only Test Mode is on, a small tag stays on
## screen so test sessions are easy to tell apart.

signal opened
signal closed
signal settings_changed
signal back_to_map_requested
signal quit_requested

var settings: GameSettings
var is_open := false
## Offer "Back to map" (only while a round from the map is running).
var can_leave_round := false
var focus := 0
var _t := 0.0


func setup(s: GameSettings) -> void:
	settings = s
	name = "SettingsMenu"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func items() -> Array[String]:
	var list: Array[String] = ["resume", "test_mode", "sensitivity"]
	if can_leave_round:
		list.append("back_to_map")
	list.append("quit")
	return list


func open() -> void:
	is_open = true
	focus = 0
	opened.emit()
	queue_redraw()


func close() -> void:
	if not is_open:
		return
	is_open = false
	queue_redraw()
	closed.emit()


func _process(dt: float) -> void:
	_t += dt
	if is_open or (settings and settings.keyboard_test_mode):
		queue_redraw()


func _input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or settings == null:
		return
	var code := k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
	if not is_open:
		if (code == KEY_ESCAPE or code == KEY_P) and not k.echo:
			open()
			get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	press(code, k.shift_pressed, k.echo)


## One key press while open (also the test entry point).
func press(code: Key, shift := false, echo := false) -> void:
	var list := items()
	match code:
		KEY_ESCAPE, KEY_P:
			if not echo:
				close()
		KEY_TAB:
			focus = posmod(focus + (-1 if shift else 1), list.size())
		KEY_UP, KEY_W:
			focus = posmod(focus - 1, list.size())
		KEY_DOWN, KEY_S:
			focus = posmod(focus + 1, list.size())
		KEY_LEFT, KEY_A:
			_change(list[focus], -1)
		KEY_RIGHT, KEY_D:
			_change(list[focus], 1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if not echo:
				_activate(list[focus])
	queue_redraw()


func _change(item: String, dir: int) -> void:
	match item:
		"test_mode":
			_set_test_mode(dir > 0)
		"sensitivity":
			settings.set_sensitivity(settings.keyboard_sensitivity + dir)
			settings_changed.emit()


func _activate(item: String) -> void:
	match item:
		"resume":
			close()
		"test_mode":
			_set_test_mode(not settings.keyboard_test_mode)
		"sensitivity":
			var s := settings.keyboard_sensitivity + 1
			settings.set_sensitivity(GameSettings.SENSITIVITY_MIN if s > GameSettings.SENSITIVITY_MAX else s)
			settings_changed.emit()
		"back_to_map":
			is_open = false
			back_to_map_requested.emit()
		"quit":
			quit_requested.emit()


func _set_test_mode(on: bool) -> void:
	if settings.keyboard_test_mode == on:
		return
	settings.keyboard_test_mode = on
	settings_changed.emit()


func _label(item: String) -> String:
	match item:
		"resume":
			return "Resume"
		"test_mode":
			return "Keyboard-only Test Mode:  %s" % ("ON" if settings.keyboard_test_mode else "OFF")
		"sensitivity":
			var s := settings.keyboard_sensitivity
			return "Keyboard steering sensitivity:  %d%s" % [s, "  (instant)" if s == GameSettings.SENSITIVITY_MAX else ""]
		"back_to_map":
			return "Back to map (this round is not scored)"
		"quit":
			return "Quit game"
	return item


func _draw() -> void:
	if settings == null or size.y < 50.0:
		return
	var k := size.y / 1080.0
	if not is_open:
		if settings.keyboard_test_mode:
			var tag := "KEYBOARD TEST MODE  (Esc: settings)"
			var tw := Icons.text_width(tag, int(18 * k)) + 28 * k
			var r := Rect2(Vector2(14 * k, size.y * 0.5 - 18 * k), Vector2(tw, 36 * k))
			_box(r, k, Color(0.55, 0.2, 0.75, 0.85), 0)
			Icons.text(self, tag, r.get_center(), int(18 * k), Color(1, 1, 1))
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.04, 0.08, 0.55))
	var list := items()
	var w := 900.0 * k
	var row := 70.0 * k
	var h := (190.0 + 30.0) * k + row * list.size()
	var rect := Rect2(Vector2(size.x * 0.5 - w * 0.5, size.y * 0.5 - h * 0.5), Vector2(w, h))
	_box(rect, k, Color(1, 0.98, 0.93, 0.98), 4)
	Icons.text(self, "PAUSED", Vector2(rect.get_center().x, rect.position.y + 56 * k), int(56 * k), Color(0.89, 0.27, 0.24), int(5 * k), Color(1, 1, 1))
	for i in list.size():
		var r := Rect2(Vector2(rect.position.x + 50 * k, rect.position.y + 110 * k + i * row), Vector2(w - 100 * k, row - 12 * k))
		var sel := i == focus
		if sel:
			_box(r, k, Color(1.0, 0.86, 0.35), 3)
		Icons.text(self, _label(list[i]), r.get_center(), int(30 * k), Icons.INK)
		if sel and (list[i] == "test_mode" or list[i] == "sensitivity"):
			Icons.text(self, "<", Vector2(r.position.x + 26 * k, r.get_center().y), int(30 * k), Icons.INK)
			Icons.text(self, ">", Vector2(r.end.x - 26 * k, r.get_center().y), int(30 * k), Icons.INK)
	var hint := "Tab / Shift+Tab: move     Enter: select     Left / Right: change     Esc: back"
	Icons.text(self, hint, Vector2(rect.get_center().x, rect.end.y - 40 * k), int(20 * k), Color(0.4, 0.38, 0.45))


func _box(r: Rect2, k: float, col: Color, border: int) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	if border > 0:
		sb.border_color = Icons.INK
		sb.set_border_width_all(int(maxf(2.0, border * k)))
	sb.set_corner_radius_all(int(16 * k))
	draw_style_box(sb, r)
