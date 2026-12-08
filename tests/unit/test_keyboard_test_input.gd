extends GutTest
## PlayerInput in the Keyboard-only Test Mode: F alias for player 1, smoothed
## direction keys, unchanged normal profile, resync after a menu.


func after_each() -> void:
	for k in [KEY_F, KEY_E, KEY_D, KEY_W, KEY_RIGHT, KEY_ENTER]:
		_key(k, false)
	Input.flush_buffered_events()


func _key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _settings(on: bool, sens := 10) -> GameSettings:
	var s := GameSettings.new()
	s.keyboard_test_mode = on
	s.set_sensitivity(sens)
	return s


func test_f_is_use_only_in_test_mode_and_only_for_wasd_player() -> void:
	var p1 := PlayerInput.new(0, PlayerInput.Keys.WASD)
	var p2 := PlayerInput.new(1, PlayerInput.Keys.ARROWS)
	_key(KEY_F, true)
	assert_false(p1.poll().interact, "normal profile unchanged")
	p1.apply_settings(_settings(true))
	p2.apply_settings(_settings(true))
	var f := p1.poll()
	assert_true(f.interact)
	assert_true(f.interact_pressed)
	assert_false(p2.poll().interact)


func test_existing_keys_still_work_in_test_mode() -> void:
	var p1 := PlayerInput.new(0, PlayerInput.Keys.WASD)
	p1.apply_settings(_settings(true))
	_key(KEY_E, true)
	_key(KEY_D, true)
	var f := p1.poll(0.016)
	assert_true(f.interact)
	assert_eq(f.move, Vector2(1, 0), "top sensitivity: instant, like normal")


func test_low_sensitivity_ramps_held_keys_smoothly() -> void:
	var p2 := PlayerInput.new(1, PlayerInput.Keys.ARROWS)
	p2.apply_settings(_settings(true, 1))   # 0.5 s to full
	_key(KEY_RIGHT, true)
	var xs: Array[float] = []
	for i in 8:
		xs.append(p2.poll(0.1).move.x)
	assert_lt(xs[1], 1.0, "not yet at full")
	for i in range(1, xs.size()):
		assert_true(xs[i] >= xs[i - 1], "keeps rising while held")
	assert_eq(xs[-1], 1.0, "reaches full deflection")
	_key(KEY_RIGHT, false)
	assert_lt(p2.poll(0.1).move.x, 1.0, "eases back out")


func test_throttle_follows_smoothed_up_key() -> void:
	var p1 := PlayerInput.new(0, PlayerInput.Keys.WASD)
	p1.apply_settings(_settings(true, 1))
	_key(KEY_W, true)
	var a := p1.poll(0.2).throttle
	var b := p1.poll(0.4).throttle
	assert_between(a, 0.01, 0.99)
	assert_eq(b, 1.0)


func test_resync_swallows_keys_held_from_a_menu() -> void:
	var p2 := PlayerInput.new(1, PlayerInput.Keys.ARROWS)
	p2.poll()
	_key(KEY_ENTER, true)
	p2.resync()
	assert_false(p2.frame.interact_pressed)
	assert_false(p2.poll().interact_pressed, "Enter that closed the menu is not a new press")
