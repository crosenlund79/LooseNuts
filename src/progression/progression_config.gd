class_name ProgressionConfig
extends Resource
## Destinations, vehicle classes and their cumulative star thresholds.
## Edit `res://config/progression.tres` to rebalance. Whatever the thresholds,
## `effective_requirements` guarantees progression can never be blocked.

@export var destinations: Array[DestinationDef] = []
@export var vehicle_classes: Array[VehicleClassDef] = []
## Stars one job (garage + vehicle class combination) can award.
@export var max_stars_per_job := 3

func destination(id: String) -> DestinationDef:
	for d in destinations:
		if d.id == id:
			return d
	return null


func vehicle_class(id: String) -> VehicleClassDef:
	for c in vehicle_classes:
		if c.id == id:
			return c
	return null


## Star requirement actually applied ("d:<id>" / "c:<id>" -> stars). Normally
## the configured value. If a threshold could never be reached with the jobs
## unlocked before it (for example because a vehicle class has no cars yet),
## it is lowered to the stars that are reachable, so the game never stalls.
func effective_requirements() -> Dictionary:
	var items := []          # [required, kind, id]
	for d in destinations:
		items.append([maxi(d.stars_required, 0), "d", d.id])
	for c in vehicle_classes:
		if c.is_available():
			items.append([maxi(c.stars_required, 0), "c", c.id])
	items.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var out := {}
	var n_dest := 0
	var n_cls := 0
	for it in items:
		var reachable: int = n_dest * n_cls * max_stars_per_job
		var req: int = it[0]
		# A requirement above what is reachable is lowered to the reachable
		# maximum (0 while nothing is playable yet).
		var eff := mini(req, reachable)
		out[it[1] + ":" + it[2]] = eff
		if it[1] == "d":
			n_dest += 1
		else:
			n_cls += 1
	for c in vehicle_classes:
		if not c.is_available():
			out["c:" + c.id] = c.stars_required
	return out


## Human-readable notes about thresholds that had to be lowered.
func blocking_problems() -> PackedStringArray:
	var eff := effective_requirements()
	var out := PackedStringArray()
	for d in destinations:
		if eff["d:" + d.id] < d.stars_required:
			out.append("%s needs %d stars, but at most %d are reachable before it; lowered." % [d.display_name, d.stars_required, eff["d:" + d.id]])
	for c in vehicle_classes:
		if c.is_available() and eff["c:" + c.id] < c.stars_required:
			out.append("%s needs %d stars, but at most %d are reachable before it; lowered." % [c.display_name, c.stars_required, eff["c:" + c.id]])
	return out


func destination_requirement(id: String) -> int:
	return effective_requirements().get("d:" + id, 0)


func class_requirement(id: String) -> int:
	return effective_requirements().get("c:" + id, 0)


func max_total_stars() -> int:
	var avail := 0
	for c in vehicle_classes:
		if c.is_available():
			avail += 1
	return destinations.size() * avail * max_stars_per_job
