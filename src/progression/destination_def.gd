class_name DestinationDef
extends Resource
## One place on the mission map the team can drive to.

@export var id := ""
@export var display_name := ""
## Total progression stars needed before the team may work here.
@export var stars_required := 0
@export_multiline var blurb := ""
## Map building style (see MapBuildings).
@export var building := ""
## Which garage interior the round uses. Every destination currently reuses the
## first-playable workshop; `interior_is_placeholder` marks that honestly.
@export var interior := "workshop_v1"
@export var interior_is_placeholder := true
