class_name ProgressStore
extends RefCounted
## Saves and loads Progress as JSON (default: user://progress.json). Writes go
## to a temporary file first, so a crash mid-save can't destroy the old save.
## An unreadable save is set aside as `.bad` and the game starts fresh.

const DEFAULT_PATH := "user://progress.json"

var path: String


func _init(file_path := DEFAULT_PATH) -> void:
	path = file_path


## Returns false (and leaves `progress` empty) when there is no usable save.
func load_into(progress: Progress) -> bool:
	progress.best.clear()
	if not FileAccess.file_exists(path):
		return false
	var text := FileAccess.get_file_as_string(path)
	var data = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		push_warning("ProgressStore: %s is unreadable; keeping it as %s.bad and starting fresh." % [path, path.get_file()])
		DirAccess.rename_absolute(path, path + ".bad")
		return false
	progress.from_dict(data)
	return true


func save(progress: Progress) -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("ProgressStore: cannot write %s" % tmp)
		return false
	f.store_string(JSON.stringify(progress.to_dict(), "  "))
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	return DirAccess.rename_absolute(tmp, path) == OK
