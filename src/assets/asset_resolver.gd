class_name AssetResolver
extends RefCounted
## The single entry point for replaceable graphics and audio (assets/README.md).
## A file in the user's `custom/` folder wins over the packaged `template_` asset:
##   get_texture("brands/logo_fiasco")
##     1. <override root>/graphics/brands/logo_fiasco.png   (runtime-loaded)
##     2. res://assets/graphics/brands/template_logo_fiasco.png
##   get_audio("music_map")
##     1. <override root>/audio/music_map.ogg (or .wav)
##     2. res://assets/audio/template_music_map.ogg
## An override that is missing or fails to decode falls back to the template
## (with a warning). Each name resolves once and is cached for the session, so
## changes in `custom/` take effect after restarting the game.

const GRAPHICS_EXT := ["png"]
const AUDIO_EXT := ["ogg", "wav"]

static var _shared: AssetResolver

var override_root: String
var fallback_base: String
var _cache := {}
## Where each resolved name came from: "override", "template" or "missing".
var sources := {}


func _init(root: String, fallback := "res://assets") -> void:
	override_root = root
	fallback_base = fallback


## The game's resolver (override root chosen by `default_root`).
static func shared() -> AssetResolver:
	if _shared == null:
		_shared = AssetResolver.new(default_root())
	return _shared


## Editor/development: the project's `custom/` folder. Exported Windows/Linux
## game: `custom/` next to the executable.
static func default_root() -> String:
	return root_for(OS.has_feature("editor") or not OS.has_feature("template"), OS.get_executable_path())


static func root_for(in_project: bool, executable_path: String) -> String:
	if in_project:
		return ProjectSettings.globalize_path("res://custom")
	return executable_path.get_base_dir().path_join("custom")


func get_texture(logical: String) -> Texture2D:
	var key := "g:" + logical
	if _cache.has(key):
		return _cache[key]
	var tex: Texture2D = null
	var src := "missing"
	var file := _find_override("graphics", logical, GRAPHICS_EXT)
	if file != "":
		var img := Image.load_from_file(file)
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
			src = "override"
		else:
			push_warning("AssetResolver: could not decode %s; using the template." % file)
	if tex == null:
		var fb := _template_path("graphics", logical, "png")
		if ResourceLoader.exists(fb):
			tex = load(fb) as Texture2D
			src = "template" if tex else "missing"
	if tex == null:
		push_warning("AssetResolver: no texture for '%s'." % logical)
	_cache[key] = tex
	sources[key] = src
	return tex


func get_audio(logical: String) -> AudioStream:
	var key := "a:" + logical
	if _cache.has(key):
		return _cache[key]
	var stream: AudioStream = null
	var src := "missing"
	var file := _find_override("audio", logical, AUDIO_EXT)
	if file != "":
		stream = _load_audio_file(file)
		if stream:
			src = "override"
		else:
			push_warning("AssetResolver: could not decode %s; using the template." % file)
	if stream == null:
		for ext in AUDIO_EXT:
			var fb := _template_path("audio", logical, ext)
			if ResourceLoader.exists(fb):
				stream = load(fb) as AudioStream
				if stream:
					src = "template"
					break
	if stream == null:
		push_warning("AssetResolver: no audio for '%s'." % logical)
	_cache[key] = stream
	sources[key] = src
	return stream


func source_of_texture(logical: String) -> String:
	return sources.get("g:" + logical, "")


func source_of_audio(logical: String) -> String:
	return sources.get("a:" + logical, "")


func _find_override(kind: String, logical: String, exts: Array) -> String:
	if override_root == "":
		return ""
	var dir := override_root.path_join(kind).path_join(logical.get_base_dir())
	var base := logical.get_file()
	if not DirAccess.dir_exists_absolute(dir):
		return ""
	# exact names first, then any letter case of the extension (photo.PNG)
	for ext in exts:
		var p := dir.path_join(base + "." + ext)
		if FileAccess.file_exists(p):
			return p
	for f in DirAccess.get_files_at(dir):
		if f.get_basename() == base and f.get_extension().to_lower() in exts:
			return dir.path_join(f)
	return ""


func _template_path(kind: String, logical: String, ext: String) -> String:
	var sub := logical.get_base_dir()
	var folder := fallback_base.path_join(kind)
	if sub != "":
		folder = folder.path_join(sub)
	return folder.path_join("template_" + logical.get_file() + "." + ext)


static func _load_audio_file(path: String) -> AudioStream:
	if not FileAccess.file_exists(path) or FileAccess.get_file_as_bytes(path).size() < 16:
		return null
	match path.get_extension().to_lower():
		"ogg":
			return AudioStreamOggVorbis.load_from_file(path)
		"wav":
			return AudioStreamWAV.load_from_file(path)
	return null
