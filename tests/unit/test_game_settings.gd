extends GutTest
## Keyboard-only Test Mode settings: defaults, sensitivity range, persistence.

var path: String


func before_each() -> void:
	path = OS.get_user_data_dir().path_join("test_settings_%d.cfg" % Time.get_ticks_usec())


func after_each() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func test_defaults_are_normal_play() -> void:
	var s := GameSettings.new()
	assert_false(s.keyboard_test_mode)
	assert_eq(s.keyboard_sensitivity, GameSettings.SENSITIVITY_MAX)
	assert_eq(s.ramp_time(), 0.0, "top sensitivity = instant, like normal keys")


func test_sensitivity_is_clamped_and_maps_to_ramp_time() -> void:
	var s := GameSettings.new()
	s.set_sensitivity(0)
	assert_eq(s.keyboard_sensitivity, 1)
	assert_almost_eq(s.ramp_time(), GameSettings.SLOWEST_RAMP, 0.0001)
	s.set_sensitivity(99)
	assert_eq(s.keyboard_sensitivity, 10)
	s.set_sensitivity(5)
	assert_between(s.ramp_time(), 0.01, GameSettings.SLOWEST_RAMP)


func test_round_trip() -> void:
	var s := GameSettings.new()
	s.keyboard_test_mode = true
	s.set_sensitivity(4)
	assert_true(s.save_to(path))
	var t := GameSettings.new()
	t.load_from(path)
	assert_true(t.keyboard_test_mode)
	assert_eq(t.keyboard_sensitivity, 4)


func test_missing_file_keeps_defaults() -> void:
	var s := GameSettings.new()
	s.load_from(path)
	assert_false(s.keyboard_test_mode)


func test_bad_values_fall_back() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("[keyboard_test]\nenabled=\"yes\"\nsensitivity=\"loud\"\n")
	f.close()
	var s := GameSettings.new()
	s.load_from(path)
	assert_false(s.keyboard_test_mode)
	assert_eq(s.keyboard_sensitivity, GameSettings.SENSITIVITY_MAX)


func test_garbage_file_keeps_defaults() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("this is [not a config file")
	f.close()
	var s := GameSettings.new()
	s.load_from(path)
	for e in get_errors():
		e.handled = true
	assert_false(s.keyboard_test_mode)
	assert_eq(s.keyboard_sensitivity, GameSettings.SENSITIVITY_MAX)
