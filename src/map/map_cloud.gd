class_name MapCloud
extends Node3D
## A puffy cloud drifting over the map (its shadow drifts across the island).

const DRIFT := Vector3(1.1, 0, 0.25)
const WRAP_X := 100.0

var _bob := 0.0


func build(rng: RandomNumberGenerator, mat: Material) -> void:
	_bob = rng.randf() * TAU
	var n := rng.randi_range(4, 6)
	for i in n:
		var s := MeshInstance3D.new()
		var sm := SphereMesh.new()
		var r := rng.randf_range(1.6, 2.8) * (1.25 if i == 0 else 1.0)
		sm.radius = r
		sm.height = r * 1.6
		sm.radial_segments = 20
		sm.rings = 10
		s.mesh = sm
		s.material_override = mat
		s.position = Vector3((i - n * 0.5) * 1.9 + rng.randf_range(-0.4, 0.4), rng.randf_range(-0.3, 0.6), rng.randf_range(-0.9, 0.9))
		add_child(s)


func _process(dt: float) -> void:
	_bob += dt * 0.4
	position += DRIFT * dt
	position.y += sin(_bob) * dt * 0.08
	if position.x > WRAP_X:
		position.x = -WRAP_X
