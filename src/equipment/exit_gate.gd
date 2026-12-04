class_name ExitGate
extends Node3D
## Boom barrier in the exit door.  It only lifts for cars whose service is
## complete; an unfinished car bumps into it and the gate shakes "no".

var open_amount := 0.0
var _arm: Node3D
var _light: OmniLight3D
var _collider: CollisionShape3D
var _wobble := 0.0
var _t := 0.0


func _ready() -> void:
	var g: Node3D = (load("res://assets/models/prop_gate.glb") as PackedScene).instantiate()
	g.rotation_degrees.y = 90.0
	add_child(g)
	_arm = g.find_child("arm", true, false)
	GarageMaterials.dress(g)
	var sb := StaticBody3D.new()
	sb.collision_layer = Layout.L_GATE
	sb.collision_mask = 0
	_collider = CollisionShape3D.new()
	var bs := BoxShape3D.new()
	var span := Layout.DOOR_Z.y - Layout.DOOR_Z.x
	bs.size = Vector3(0.4, 2.0, span)
	_collider.shape = bs
	_collider.position = Vector3(0, 1.0, -span * 0.5 + 0.2)
	sb.add_child(_collider)
	add_child(sb)
	_light = OmniLight3D.new()
	_light.position = Vector3(0, 1.4, 0)
	_light.omni_range = 2.0
	add_child(_light)


func reset() -> void:
	open_amount = 0.0
	_wobble = 0.0


## Opens for finished cars approaching the exit.
func update_gate(cars: Array, delta: float) -> void:
	var want := false
	for c in cars:
		var v := c as Vehicle
		if v.job.is_complete() and (v.mode == Vehicle.Mode.DRIVEN or v.mode == Vehicle.Mode.LEAVING) and v.global_position.x > 1.5:
			want = true
	open_amount = move_toward(open_amount, 1.0 if want else 0.0, delta / 0.6)
	_collider.disabled = open_amount > 0.4


func reject() -> void:
	if _wobble < 0.3:
		_wobble = 1.0


func _process(delta: float) -> void:
	_t += delta
	_wobble = maxf(0.0, _wobble - delta * 1.5)
	var ang := smoothstep(0.0, 1.0, open_amount) * 82.0 + sin(_t * 30.0) * 4.0 * _wobble
	if _arm:
		_arm.rotation_degrees.z = ang
	_light.light_color = Color(0.3, 1.0, 0.4) if open_amount > 0.5 else Color(1.0, 0.25, 0.2)
	_light.light_energy = 0.8 + 0.6 * _wobble
