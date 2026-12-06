extends GutTest
## Two players, two devices: simulated joypad and keyboard events reach only
## the player they belong to.  (No physical controllers are available here.)

var g: LooseNutsGame


func after_each() -> void:
	_release_all()
	GameFixture.free_game(g)


func _joy_axis(device: int, axis: JoyAxis, value: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = device
	e.axis = axis
	e.axis_value = value
	Input.parse_input_event(e)


func _joy_button(device: int, button: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = device
	e.button_index = button
	e.pressed = down
	Input.parse_input_event(e)


func _key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)


func _release_all() -> void:
	for d in 2:
		for ax in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_TRIGGER_RIGHT]:
			_joy_axis(d, ax, 0.0)
		_joy_button(d, JOY_BUTTON_A, false)
	for k in [KEY_A, KEY_DOWN, KEY_E]:
		_key(k, false)
	Input.flush_buffered_events()


func _move(frames: int) -> Array:
	var start := [g.mechanics[0].global_position, g.mechanics[1].global_position]
	Input.flush_buffered_events()
	for i in frames:
		await get_tree().physics_frame
	return [g.mechanics[0].global_position - start[0], g.mechanics[1].global_position - start[1]]


func test_each_controller_moves_its_own_mechanic() -> void:
	g = GameFixture.make(get_tree(), func(c: RoundConfig) -> void: c.first_arrival_delay = 999.0)
	await get_tree().physics_frame
	g.inputs[0].joy_device = 0
	g.inputs[1].joy_device = 1
	_joy_axis(0, JOY_AXIS_LEFT_X, 1.0)
	var d: Array = await _move(20)
	assert_gt(d[0].x, 0.8, "pad 1 stick moves P1 right")
	assert_almost_eq(d[1].length(), 0.0, 0.01, "P2 unaffected")
	_joy_axis(0, JOY_AXIS_LEFT_X, 0.0)
	_joy_axis(1, JOY_AXIS_LEFT_Y, -1.0)
	await _move(10)       # P1 decelerates
	d = await _move(20)
	assert_lt(d[1].z, -0.8, "pad 2 stick moves P2 up (away from camera)")
	assert_almost_eq(d[0].length(), 0.0, 0.01, "P1 unaffected")
	_joy_axis(1, JOY_AXIS_LEFT_Y, 0.0)
	_joy_button(1, JOY_BUTTON_A, true)
	await _move(2)
	assert_true(g.inputs[1].frame.interact, "pad 2 A = P2 interact")
	assert_false(g.inputs[0].frame.interact)
	_joy_button(1, JOY_BUTTON_A, false)
	_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _move(2)
	assert_eq(g.inputs[0].frame.throttle, 1.0, "RT on pad 1 = P1 gas")
	assert_eq(g.inputs[1].frame.throttle, 0.0)


func test_keyboard_fallback_for_both_players() -> void:
	g = GameFixture.make(get_tree(), func(c: RoundConfig) -> void: c.first_arrival_delay = 999.0)
	await get_tree().physics_frame
	g.inputs[0].joy_device = -1
	g.inputs[1].joy_device = -1
	_key(KEY_A, true)
	var d: Array = await _move(20)
	assert_lt(d[0].x, -0.8, "A moves P1 left")
	assert_almost_eq(d[1].length(), 0.0, 0.01)
	_key(KEY_A, false)
	_key(KEY_DOWN, true)
	await _move(10)
	d = await _move(20)
	assert_gt(d[1].z, 0.8, "Down arrow moves P2 towards the camera")
	assert_almost_eq(d[0].length(), 0.0, 0.01)
	_key(KEY_DOWN, false)
	_key(KEY_E, true)
	await _move(2)
	assert_true(g.inputs[0].frame.interact, "E = P1 interact")
	assert_false(g.inputs[1].frame.interact)
	assert_eq(g.inputs[0].glyph_style(), "keyboard")
