class_name MapNavigator
extends RefCounted
## Mission-map selection rules, independent of any scene: which destination
## the car is heading to and which vehicle class is chosen. Destinations are
## visited in road order; the car drives past locked ones to the next open one
## (so an unusual threshold order can never trap it), and stops with a "locked"
## notice when nothing further along is open. Vehicle classes can all be
## browsed, but only unlocked classes with cars can be started.

var progress: Progress
var dest_index := 0
var class_index := 0


func _init(p: Progress, start_dest := "", start_class := "") -> void:
	progress = p
	var ds := p.config.destinations
	for i in range(ds.size() - 1, -1, -1):
		if p.is_destination_unlocked(ds[i].id):
			dest_index = i              # ends on the first open destination
	for i in ds.size():
		if ds[i].id == start_dest and p.is_destination_unlocked(start_dest):
			dest_index = i
	class_index = _first_playable_class()
	var cs := p.config.vehicle_classes
	for i in cs.size():
		if cs[i].id == start_class and p.is_class_unlocked(start_class):
			class_index = i


func _first_playable_class() -> int:
	var cs := progress.config.vehicle_classes
	for i in cs.size():
		if progress.is_class_unlocked(cs[i].id):
			return i
	return 0


func destination() -> DestinationDef:
	return progress.config.destinations[dest_index]


func vehicle_class() -> VehicleClassDef:
	return progress.config.vehicle_classes[class_index]


## Moves the selection one destination along the road (dir -1 / +1).
## Returns {"moved": bool, "locked": DestinationDef or null}.
func step_destination(dir: int) -> Dictionary:
	var ds := progress.config.destinations
	var i := dest_index + signi(dir)
	var first_locked: DestinationDef = null
	while i >= 0 and i < ds.size():
		if progress.is_destination_unlocked(ds[i].id):
			dest_index = i
			return {"moved": true, "locked": null}
		if first_locked == null:
			first_locked = ds[i]
		i += signi(dir)
	return {"moved": false, "locked": first_locked}


## Cycles through all vehicle classes (locked ones too, to show what's coming).
func step_class(dir: int) -> void:
	var n := progress.config.vehicle_classes.size()
	class_index = wrapi(class_index + signi(dir), 0, n)


func can_start() -> bool:
	return progress.can_play(destination().id, vehicle_class().id)


## Why the chosen job can't start ("" when it can).
func start_problem() -> String:
	if not progress.is_destination_unlocked(destination().id):
		return "Destination locked"
	return progress.class_lock_reason(vehicle_class().id)
