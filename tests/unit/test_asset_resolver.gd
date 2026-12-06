extends GutTest
## custom/ override contract (assets/README.md): precedence, fallback when the
## override is missing or invalid, each supported format, caching, override-root
## selection. Uses an injected temporary override folder and fixture templates.

const FIXTURES := "res://tests/fixtures/assets"
const RAW := "res://tests/fixtures/raw"

var root: String


func before_each() -> void:
	root = OS.get_user_data_dir().path_join("test_custom_%d" % Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(root.path_join("graphics/sub"))
	DirAccess.make_dir_recursive_absolute(root.path_join("audio"))


func after_each() -> void:
	_rm(root)


func _rm(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for d in DirAccess.get_directories_at(path):
		_rm(path.path_join(d))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)


func _png(path: String, col: Color, size := 2) -> void:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(col)
	img.save_png(path)


func _copy_raw(file: String, dest: String) -> void:
	var bytes := FileAccess.get_file_as_bytes(ProjectSettings.globalize_path(RAW.path_join(file)))
	var f := FileAccess.open(dest, FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()


func _garbage(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("this is not an image or a sound, just some text pretending to be one")
	f.close()


func test_template_is_used_without_override() -> void:
	var r := AssetResolver.new(root, FIXTURES)
	var t := r.get_texture("dot")
	assert_not_null(t)
	assert_eq(t.get_width(), 4)
	assert_eq(r.source_of_texture("dot"), "template")
	assert_not_null(r.get_audio("beep"))
	assert_eq(r.source_of_audio("beep"), "template")


func test_png_override_wins_including_subfolders() -> void:
	_png(root.path_join("graphics/dot.png"), Color.GREEN, 16)
	_png(root.path_join("graphics/sub/badge.png"), Color.WHITE, 32)
	var r := AssetResolver.new(root, FIXTURES)
	assert_eq(r.get_texture("dot").get_width(), 16)
	assert_eq(r.source_of_texture("dot"), "override")
	assert_eq(r.get_texture("sub/badge").get_width(), 32, "subfolders mirror the template folders")


func test_invalid_override_falls_back() -> void:
	_garbage(root.path_join("graphics/dot.png"))
	_garbage(root.path_join("audio/beep.ogg"))
	var r := AssetResolver.new(root, FIXTURES)
	assert_eq(r.get_texture("dot").get_width(), 4)
	assert_eq(r.source_of_texture("dot"), "template")
	assert_not_null(r.get_audio("beep"))
	assert_eq(r.source_of_audio("beep"), "template")
	assert_push_warning("could not decode", "the user is told why their file was ignored")
	for e in get_errors():
		e.handled = true          # the decoder errors are the expected outcome here


func test_unsupported_extension_is_ignored() -> void:
	_png(root.path_join("graphics/dot.bmp"), Color.GREEN, 16)
	var r := AssetResolver.new(root, FIXTURES)
	assert_eq(r.get_texture("dot").get_width(), 4)


func test_ogg_override() -> void:
	_copy_raw("override_tone.ogg", root.path_join("audio/beep.ogg"))
	var r := AssetResolver.new(root, FIXTURES)
	var s := r.get_audio("beep")
	assert_true(s is AudioStreamOggVorbis)
	assert_eq(r.source_of_audio("beep"), "override")
	assert_almost_eq(s.get_length(), 0.2, 0.05, "the override's own length, not the template's 0.3 s")


func test_wav_override() -> void:
	_copy_raw("override_tone.wav", root.path_join("audio/beep.wav"))
	var r := AssetResolver.new(root, FIXTURES)
	assert_true(r.get_audio("beep") is AudioStreamWAV)
	assert_eq(r.source_of_audio("beep"), "override")


func test_override_for_asset_without_template() -> void:
	_copy_raw("override_tone.ogg", root.path_join("audio/extra.ogg"))
	var r := AssetResolver.new(root, FIXTURES)
	assert_not_null(r.get_audio("extra"))


func test_missing_everywhere_returns_null() -> void:
	var r := AssetResolver.new(root, FIXTURES)
	assert_null(r.get_texture("nothing_here"))
	assert_eq(r.source_of_texture("nothing_here"), "missing")


func test_resolved_once_until_restart() -> void:
	var r := AssetResolver.new(root, FIXTURES)
	var first := r.get_texture("dot")
	_png(root.path_join("graphics/dot.png"), Color.GREEN, 16)
	assert_eq(r.get_texture("dot"), first, "cached for the session")
	var after_restart := AssetResolver.new(root, FIXTURES)
	assert_eq(after_restart.get_texture("dot").get_width(), 16)


func test_override_root_selection() -> void:
	assert_eq(AssetResolver.root_for(true, "/opt/editor/godot"), ProjectSettings.globalize_path("res://custom"))
	assert_eq(AssetResolver.root_for(false, "/home/me/games/LooseNuts/LooseNuts.x86_64"), "/home/me/games/LooseNuts/custom")
	assert_eq(AssetResolver.root_for(false, "C:/Games/LooseNuts/LooseNuts.exe"), "C:/Games/LooseNuts/custom")
	assert_eq(AssetResolver.default_root(), ProjectSettings.globalize_path("res://custom"), "running from the project")


func test_game_templates_exist() -> void:
	var r := AssetResolver.new("")
	var music := r.get_audio("music_map")
	assert_not_null(music, "map music is packaged")
	assert_gt(music.get_length(), 200.0)
