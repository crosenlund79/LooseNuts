class_name RoundContext
extends RefCounted
## What the mission map asked for: where the team works and which vehicle
## class the customers drive. A round without a context (scenes/game.tscn run on
## its own) behaves like the original first playable.

var destination_id := ""
var destination_name := ""
var class_id := ""
var class_name_text := ""
var car_kinds := PackedStringArray()
## True while every destination reuses the first-playable workshop.
var placeholder_interior := true
## Filled in by the app after the round: Progress.record() result.
var result := {}
var previous_best := 0
var previous_stars := 0


static func from_defs(d: DestinationDef, c: VehicleClassDef) -> RoundContext:
	var r := RoundContext.new()
	r.destination_id = d.id
	r.destination_name = d.display_name
	r.class_id = c.id
	r.class_name_text = c.display_name
	r.car_kinds = c.car_kinds
	r.placeholder_interior = d.interior_is_placeholder
	return r
