extends GutTest
## Full loop: mission map -> chosen job -> round -> result recorded and saved
## -> back to the map, and "play again" from the results screen.

var app: LooseNutsApp
var path: String


func before_each() -> void:
	path = OS.get_user_data_dir().path_join("test_app_progress_%d.json" % Time.get_ticks_usec())
	app = LooseNutsApp.new()
	app.save_path = path
	app.settings_path = path + ".cfg"
	app.build_views = false
	get_tree().root.add_child(app)


func after_each() -> void:
	if is_instance_valid(app):
		app.get_parent().remove_child(app)
		app.free()
	for p in [path, path + ".tmp", path + ".cfg"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _press(inp: PlayerInput, field: String) -> void:
	var f := InputFrame.new()
	inp.override = f
	f.set(field, true)
	await get_tree().physics_frame
	await get_tree().physics_frame
	f.set(field, false)
	await get_tree().physics_frame


func _finish_round(score: int) -> void:
	app.game.round.score = score
	app.game.round.time_left = 0.05
	for i in 30:
		await get_tree().physics_frame
		if app.game.phase == LooseNutsGame.Phase.ENDED:
			break


func test_starts_on_the_mission_map() -> void:
	assert_not_null(app.map)
	assert_null(app.game)
	assert_eq(app.map.nav.destination().id, "rustys")


func test_job_runs_the_round_with_that_vehicle_class() -> void:
	var cfg := app.config
	app.start_round(cfg.destination("rustys"), cfg.vehicle_class("junkers"))
	await get_tree().process_frame
	assert_null(app.map, "map left behind")
	assert_not_null(app.game)
	assert_eq(app.game.context.destination_id, "rustys")
	# customers of this class only, each from a fictional manufacturer that builds it
	var seen := 0
	for i in 400:
		await get_tree().physics_frame
		seen = app.game.cars.size()
		if seen >= 1:
			break
	assert_gt(seen, 0, "a customer arrived")
	for c in app.game.cars:
		assert_eq(c.kind, "bubble", "junkers are the bubble cars")
		assert_false(c.brand.is_empty())
		assert_true("junkers" in c.brand["classes"])
		assert_eq(c.find_children("DoorDecal*", "Decal", true, false).size(), 2, "badge on both doors")


func test_result_is_recorded_saved_and_map_returns() -> void:
	var cfg := app.config
	app.start_round(cfg.destination("rustys"), cfg.vehicle_class("junkers"))
	await get_tree().process_frame
	await _finish_round(420)
	assert_eq(app.game.phase, LooseNutsGame.Phase.ENDED)
	assert_eq(app.progress.best_stars("rustys", "junkers"), 2)
	assert_eq(app.game.context.result["stars_gained"], 2)
	assert_eq(app.game.context.result["unlocked"], ["d:downtown"])
	assert_true(FileAccess.file_exists(path), "saved straight away")
	# results screen: Use goes back to the map
	for i in 80:
		await get_tree().physics_frame
	await _press(app.game.inputs[1], "interact")
	for i in 5:
		await get_tree().process_frame
	assert_not_null(app.map, "back on the map")
	assert_eq(app.map.nav.destination().id, "rustys", "the car is where we worked")
	assert_eq(app.map.message_t > 0.0, true, "results announced on the map")
	assert_true(app.map.message.contains("Downtown Motors is open!"))
	# a fresh load sees the same progress
	var again := Progress.new(app.config)
	ProgressStore.new(path).load_into(again)
	assert_eq(again.total_stars(), 2)


func test_play_again_and_no_extra_stars_for_a_worse_round() -> void:
	var cfg := app.config
	app.start_round(cfg.destination("rustys"), cfg.vehicle_class("junkers"))
	await get_tree().process_frame
	await _finish_round(420)
	for i in 80:
		await get_tree().physics_frame
	await _press(app.game.inputs[0], "pickup")
	assert_eq(app.game.phase, LooseNutsGame.Phase.PLAYING, "play again")
	assert_eq(app.game.context.result, {}, "fresh result")
	await _finish_round(200)
	assert_false(app.game.context.result["new_best"])
	assert_eq(app.game.context.result["stars_gained"], 0)
	assert_eq(app.progress.total_stars(), 2)
	assert_eq(app.progress.best_score("rustys", "junkers"), 420)
