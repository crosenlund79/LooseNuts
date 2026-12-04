extends TestCase


func _players() -> Array[PlayerInput]:
	return [PlayerInput.new(0, PlayerInput.Keys.WASD), PlayerInput.new(1, PlayerInput.Keys.ARROWS)]


func test_each_player_gets_own_controller() -> void:
	var p := _players()
	var a := DeviceAssigner.new(p)
	a.assign_all([3, 5])
	assert_eq(p[0].joy_device, 3)
	assert_eq(p[1].joy_device, 5)


func test_single_controller_leaves_keyboard_for_player_two() -> void:
	var p := _players()
	DeviceAssigner.new(p).assign_all([0])
	assert_eq(p[0].joy_device, 0)
	assert_eq(p[1].joy_device, -1)
	assert_eq(p[1].glyph_style(), "keyboard")


func test_reconnect_returns_to_free_player() -> void:
	var p := _players()
	var a := DeviceAssigner.new(p)
	a.assign_all([0, 1])
	a.disconnect_device(0)
	assert_eq(p[0].joy_device, -1)
	assert_eq(p[1].joy_device, 1, "the other player keeps their pad")
	assert_eq(a.connect_device(7), 0)
	assert_eq(p[0].joy_device, 7)
	assert_eq(a.connect_device(9), -1, "third pad ignored")


func test_glyph_style_names() -> void:
	assert_eq(PlayerInput.style_for_name("PS5 Controller"), "ps")
	assert_eq(PlayerInput.style_for_name("Sony DualShock 4"), "ps")
	assert_eq(PlayerInput.style_for_name("Nintendo Switch Pro Controller"), "nintendo")
	assert_eq(PlayerInput.style_for_name("Xbox Series Controller"), "xbox")
	assert_eq(PlayerInput.style_for_name("Generic USB Gamepad"), "xbox")


func test_edges_and_deadzone() -> void:
	var p := PlayerInput.new(0)
	p.override = InputFrame.new()
	p.override.interact = true
	p.override.move = Vector2(0.1, 0.0)
	var f := p.poll()
	assert_true(f.interact_pressed)
	assert_eq(f.move, Vector2.ZERO, "inside the dead zone")
	f = p.poll()
	assert_false(f.interact_pressed, "held, not a new press")
	p.override.interact = false
	p.poll()
	p.override.interact = true
	assert_true(p.poll().interact_pressed)
