class_name VehicleClassDef
extends Resource
## A tier of customer vehicles, chosen independently of the destination.

@export var id := ""
@export var display_name := ""
@export var tier := 1
## Total progression stars needed before the team may take these jobs.
@export var stars_required := 0
@export_multiline var blurb := ""
## Car models (keys of Vehicle.MODELS) that represent this class. A class with
## no representative car is unavailable, whatever its star requirement.
@export var car_kinds := PackedStringArray()


func is_available() -> bool:
	return not car_kinds.is_empty()
