extends GutTest
## Engine sound mixing (idle <-> drive crossfade, modest pitch) and resolver use.


func test_mix_is_equal_power_crossfade() -> void:
	var idle := EngineSound.mix(0.0)
	assert_almost_eq(idle.x, 1.0, 0.001)
	assert_almost_eq(idle.y, 0.0, 0.001)
	var cruise := EngineSound.mix(1.0)
	assert_almost_eq(cruise.x, 0.0, 0.001)
	assert_almost_eq(cruise.y, 1.0, 0.001)
	for t in [0.25, 0.5, 0.75]:
		var m := EngineSound.mix(t)
		assert_almost_eq(m.x * m.x + m.y * m.y, 1.0, 0.001, "constant power at %s" % t)
	assert_eq(EngineSound.mix(5.0), EngineSound.mix(1.0), "clamped")


func test_pitch_stays_modest() -> void:
	assert_almost_eq(EngineSound.mix(0.0).z, 0.9, 0.001)
	assert_almost_eq(EngineSound.mix(1.0).z, 1.15, 0.001)


func test_silent_without_clips() -> void:
	var e := EngineSound.new()
	e.resolver = AssetResolver.new("", "res://tests/fixtures/assets")
	add_child_autofree(e)
	assert_false(e.has_audio())
	e.start_engine()
	e.set_load(1.0)
	await wait_physics_frames(3)
	assert_true(e.running, "runs quietly, nothing crashes")
	assert_eq(e.resolver.source_of_audio("engine/company_idle"), "missing")
	for w in get_errors():
		w.handled = true


func test_plays_clips_from_resolver() -> void:
	var e := EngineSound.new()
	e.prefix = "beep"           # fixture: template_beep.ogg stands in for each clip name
	e.resolver = AssetResolver.new("", "res://tests/fixtures/assets")
	e.resolver._cache["a:beep_idle"] = e.resolver.get_audio("beep")
	e.resolver._cache["a:beep_drive"] = e.resolver.get_audio("beep")
	add_child_autofree(e)
	assert_true(e.has_audio())
	e.start_engine()
	e.set_load(1.0)
	await wait_seconds(0.6)
	assert_gt(e.load_amount, 0.5, "follows the load")
	for w in get_errors():
		w.handled = true
