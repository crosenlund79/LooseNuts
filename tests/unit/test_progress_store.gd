extends GutTest
## Save file: round trip, missing file, corrupt file set aside.

var path: String


func before_each() -> void:
	path = OS.get_user_data_dir().path_join("test_progress_%d.json" % Time.get_ticks_usec())


func after_each() -> void:
	for p in [path, path + ".bad", path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _progress() -> Progress:
	return Progress.new(load("res://config/progression.tres") as ProgressionConfig)


func test_missing_save_starts_fresh() -> void:
	var p := _progress()
	assert_false(ProgressStore.new(path).load_into(p))
	assert_eq(p.total_stars(), 0)


func test_roundtrip() -> void:
	var p := _progress()
	p.record("rustys", "junkers", 420, 2)
	p.record("downtown", "junkers", 610, 3)
	assert_true(ProgressStore.new(path).save(p))
	var q := _progress()
	assert_true(ProgressStore.new(path).load_into(q))
	assert_eq(q.total_stars(), 5)
	assert_eq(q.best_score("downtown", "junkers"), 610)
	assert_false(FileAccess.file_exists(path + ".tmp"))


func test_corrupt_save_is_set_aside() -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{ not json")
	f.close()
	var p := _progress()
	assert_false(ProgressStore.new(path).load_into(p))
	assert_push_warning("unreadable")
	assert_true(FileAccess.file_exists(path + ".bad"), "kept for inspection")
	assert_eq(p.total_stars(), 0)
	for e in get_errors():
		e.handled = true
