extends GutTest
## Keyboard-only Test Mode in the full game: the settings/pause menu (Esc,
## Tab, Enter), persistence, map and results shortcuts, leaving a round.

var app: LooseNutsApp
var path: String


func before_each() -> void:
	path = OS.get_user_data_dir().path_join("test_kbmode_%d" % Time.get_ticks_usec())
	app = _new_app()


func after_each() -> void:
	get_tree().paused = false
	if is_instance_valid(app):
		app.get_parent().remove_child(app)
		app.free()
	for p in [path + ".json", path + ".json.tmp", path + ".cfg"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _new_app() -> LooseNutsApp:
	var a := LooseNutsApp.new()
	a.save_path = path + ".json"
	a.settings_path = path + ".cfg"
	a.build_views = false
	get_tree().root.add_child(a)
	return a


func _key(k: Key, shift := false) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.shift_pressed = shift
		e.pressed = down
		Input.parse_input_event(e)
	Input.flush_buffered_events()
	await get_tree().process_frame


func _turn_test_mode_on() -> void:
	await _key(KEY_ESCAPE)
	await _key(KEY_TAB)          # Resume -> Keyboard-only Test Mode
	await _key(KEY_ENTER)
	await _key(KEY_ESCAPE)


func test_escape_opens_menu_and_pauses_then_closes() -> void:
	await _key(KEY_ESCAPE)
	assert_true(app.menu.is_open)
	assert_true(get_tree().paused)
	await _key(KEY_ESCAPE)
	assert_false(app.menu.is_open)
	assert_false(get_tree().paused)


func test_enter_on_resume_closes() -> void:
	await _key(KEY_ESCAPE)
	await _key(KEY_ENTER)
	assert_false(app.menu.is_open)
	assert_false(get_tree().paused)


func test_toggle_is_applied_and_persists() -> void:
	assert_false(app.settings.keyboard_test_mode)
	await _turn_test_mode_on()
	assert_true(app.settings.keyboard_test_mode)
	assert_true(app.map.keyboard_test)
	for inp in app.map.inputs:
		assert_true(inp.keyboard_test)
	app.get_parent().remove_child(app)
	app.free()
	app = _new_app()
	assert_true(app.settings.keyboard_test_mode, "loaded from the settings file")
	assert_true(app.map.keyboard_test)


func test_sensitivity_changes_with_left_right_and_shift_tab_wraps() -> void:
	await _key(KEY_ESCAPE)
	await _key(KEY_TAB)
	await _key(KEY_TAB)          # sensitivity
	await _key(KEY_LEFT)
	await _key(KEY_LEFT)
	assert_eq(app.settings.keyboard_sensitivity, 8)
	await _key(KEY_TAB, true)
	await _key(KEY_TAB, true)
	await _key(KEY_TAB, true)    # wraps to the last item (Quit, no round running)
	assert_eq(app.menu.items()[app.menu.focus], "quit")


func test_map_tab_cycles_vehicle_class_only_in_test_mode() -> void:
	var start: int = app.map.nav.class_index
	await _key(KEY_TAB)
	assert_eq(app.map.nav.class_index, start, "normal mode: Tab does nothing")
	await _turn_test_mode_on()
	await _key(KEY_TAB)
	assert_ne(app.map.nav.class_index, start)
	await _key(KEY_TAB, true)
	assert_eq(app.map.nav.class_index, start)


func test_results_focus_play_again_with_tab_and_use() -> void:
	await _turn_test_mode_on()
	var cfg := app.config
	app.start_round(cfg.destination("rustys"), cfg.vehicle_class("junkers"))
	await get_tree().process_frame
	assert_true(app.game.keyboard_test)
	app.game.round.time_left = 0.05
	for i in 100:
		await get_tree().physics_frame
	assert_eq(app.game.phase, LooseNutsGame.Phase.ENDED)
	await _key(KEY_TAB)
	assert_eq(app.game.result_focus, 1)
	var f := InputFrame.new()
	app.game.inputs[1].override = f
	f.interact = true                       # Enter (player 2's use) activates the focus
	await get_tree().physics_frame
	await get_tree().physics_frame
	f.interact = false
	await get_tree().physics_frame
	assert_eq(app.game.phase, LooseNutsGame.Phase.PLAYING, "played again")
	assert_not_null(app.game, "still in the round")
	assert_eq(app.game.result_focus, 0, "focus resets for the next results screen")


func test_menu_back_to_map_leaves_round_unscored() -> void:
	var cfg := app.config
	app.start_round(cfg.destination("rustys"), cfg.vehicle_class("junkers"))
	await get_tree().process_frame
	app.game.round.score = 600
	await _key(KEY_ESCAPE)
	assert_true(app.menu.can_leave_round)
	var list := app.menu.items()
	app.menu.focus = list.find("back_to_map")
	await _key(KEY_ENTER)
	assert_false(get_tree().paused)
	for i in 40:
		await get_tree().process_frame
		if app.map:
			break
	assert_not_null(app.map, "back on the map")
	assert_false(app.progress.has_played("rustys", "junkers"), "aborted round not recorded")
