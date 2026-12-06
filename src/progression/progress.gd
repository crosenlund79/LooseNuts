class_name Progress
extends RefCounted
## The team's persistent progress: the best score and stars of every
## destination + vehicle-class combination. Progression stars are the sum of the
## best stars, so replaying a job only adds stars when it beats the old best.

const VERSION := 1

var config: ProgressionConfig
var best := {}          # "dest|class" -> {"score": int, "stars": int}


func _init(cfg: ProgressionConfig) -> void:
	config = cfg


static func key(dest_id: String, class_id: String) -> String:
	return dest_id + "|" + class_id


func best_score(dest_id: String, class_id: String) -> int:
	return int(best.get(key(dest_id, class_id), {}).get("score", 0))


func best_stars(dest_id: String, class_id: String) -> int:
	return int(best.get(key(dest_id, class_id), {}).get("stars", 0))


func has_played(dest_id: String, class_id: String) -> bool:
	return best.has(key(dest_id, class_id))


## Sum of the best stars of combinations that exist in the current config.
func total_stars() -> int:
	var n := 0
	for d in config.destinations:
		for c in config.vehicle_classes:
			n += best_stars(d.id, c.id)
	return n


func destination_stars(dest_id: String) -> int:
	var n := 0
	for c in config.vehicle_classes:
		n += best_stars(dest_id, c.id)
	return n


func is_destination_unlocked(dest_id: String) -> bool:
	return config.destination(dest_id) != null and total_stars() >= config.destination_requirement(dest_id)


func is_class_unlocked(class_id: String) -> bool:
	var c := config.vehicle_class(class_id)
	return c != null and c.is_available() and total_stars() >= config.class_requirement(class_id)


func can_play(dest_id: String, class_id: String) -> bool:
	return is_destination_unlocked(dest_id) and is_class_unlocked(class_id)


## Why a class can't be chosen right now ("" if it can).
func class_lock_reason(class_id: String) -> String:
	var c := config.vehicle_class(class_id)
	if c == null:
		return "Unknown"
	if not c.is_available():
		return "No cars yet"
	var need := config.class_requirement(class_id)
	if total_stars() < need:
		return "Needs %d stars" % need
	return ""


## Records a finished round. Only an improvement changes anything.
## Returns {new_best: bool, stars_gained: int, unlocked: Array[String]} where
## `unlocked` holds "d:<id>" / "c:<id>" items that became available.
func record(dest_id: String, class_id: String, score: int, stars: int) -> Dictionary:
	var result := {"new_best": false, "stars_gained": 0, "unlocked": []}
	if config.destination(dest_id) == null or config.vehicle_class(class_id) == null:
		push_warning("Progress: unknown job %s / %s" % [dest_id, class_id])
		return result
	stars = clampi(stars, 0, config.max_stars_per_job)
	score = maxi(score, 0)
	var before := _unlocked_set()
	var k := key(dest_id, class_id)
	var old: Dictionary = best.get(k, {"score": 0, "stars": 0})
	var new_score := maxi(int(old["score"]), score)
	var new_stars := maxi(int(old["stars"]), stars)
	result["new_best"] = score > int(old["score"]) or not best.has(k)
	result["stars_gained"] = new_stars - int(old["stars"])
	best[k] = {"score": new_score, "stars": new_stars}
	var after := _unlocked_set()
	for item in after:
		if not before.has(item):
			result["unlocked"].append(item)
	return result


func _unlocked_set() -> Dictionary:
	var s := {}
	for d in config.destinations:
		if is_destination_unlocked(d.id):
			s["d:" + d.id] = true
	for c in config.vehicle_classes:
		if is_class_unlocked(c.id):
			s["c:" + c.id] = true
	return s


func to_dict() -> Dictionary:
	return {"version": VERSION, "best": best.duplicate(true)}


## Loads saved data. Unknown combinations are kept (so a later config can use
## them again) but do not count towards the stars. Bad values are clamped.
func from_dict(data: Dictionary) -> void:
	best.clear()
	var b = data.get("best", {})
	if typeof(b) != TYPE_DICTIONARY:
		return
	for k in b:
		var e = b[k]
		if typeof(k) != TYPE_STRING or typeof(e) != TYPE_DICTIONARY or not String(k).contains("|"):
			continue
		best[k] = {
			"score": maxi(int(e.get("score", 0)), 0),
			"stars": clampi(int(e.get("stars", 0)), 0, config.max_stars_per_job),
		}
