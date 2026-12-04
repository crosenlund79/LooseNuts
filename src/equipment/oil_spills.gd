class_name OilSpills
extends Node3D
## Oil spilled during oil changes.  Spills stay on the floor until the next
## round and make running mechanics lose their footing.

const RX := 0.9        # slippery ellipse (model space), scaled per spill
const RZ := 0.72
const FLATTEN := 0.33   # the mesh is modelled thick for clean meshing

var spills: Array[Dictionary] = []
var _models: Array[PackedScene] = []
var _oil: ShaderMaterial


func _ready() -> void:
	_models = [load("res://assets/models/prop_spill_a.glb"), load("res://assets/models/prop_spill_b.glb")]
	_oil = ShaderMaterial.new()
	_oil.shader = load("res://assets/shaders/oil.gdshader")
	_oil.set_shader_parameter("gloss_roughness", 0.3)
	_oil.set_shader_parameter("gloss_specular", 0.35)
	_oil.set_shader_parameter("gloss_clearcoat", 0.25)
	_oil.set_shader_parameter("sheen", 0.6)


func clear() -> void:
	for s in spills:
		(s["node"] as Node).queue_free()
	spills.clear()


func add_spill(pos: Vector3, rng: RandomNumberGenerator) -> Dictionary:
	var n: Node3D = _models[spills.size() % _models.size()].instantiate()
	add_child(n)
	var yaw := rng.randf() * TAU
	var scl := rng.randf_range(0.85, 1.1)
	n.global_position = Vector3(pos.x, 0.006 + 0.002 * spills.size(), pos.z)
	n.rotation.y = yaw
	n.scale = Vector3(0.05, FLATTEN, 0.05)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = _oil
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var s := {"pos": Vector3(pos.x, 0.0, pos.z), "yaw": yaw, "scale": scl, "node": n, "grow": 0.0}
	spills.append(s)
	return s


func is_in_oil(p: Vector3) -> bool:
	for s in spills:
		if s["grow"] < 0.5:
			continue
		var d: Vector3 = p - s["pos"]
		var yaw: float = s["yaw"]
		var lx := d.x * cos(yaw) - d.z * sin(yaw)
		var lz := d.x * sin(yaw) + d.z * cos(yaw)
		var k: float = s["scale"]
		if pow(lx / (RX * k), 2.0) + pow(lz / (RZ * k), 2.0) <= 1.0:
			return true
	return false


## Where the oil splashes: somewhere around the lift, mostly on the walkway
## side, inside the garage.
static func pick_position(rng: RandomNumberGenerator, lift_center: Vector3) -> Vector3:
	var p := lift_center + Vector3(rng.randf_range(-2.2, 2.2), 0.0, rng.randf_range(1.0, 2.6))
	if rng.randf() < 0.25:
		p = lift_center + Vector3(rng.randf_range(-2.6, -2.0) if rng.randf() < 0.5 else rng.randf_range(2.0, 2.6), 0.0, rng.randf_range(-1.0, 1.0))
	p.x = clampf(p.x, Layout.X0 + 1.0, Layout.X1 - 1.0)
	p.z = clampf(p.z, Layout.Z_BACK + 1.0, Layout.Z_FRONT - 1.0)
	return p


func _process(delta: float) -> void:
	for s in spills:
		if s["grow"] < 1.0:
			s["grow"] = minf(1.0, s["grow"] + delta / 0.5)
			var u: float = 1.0 - pow(1.0 - s["grow"], 3.0)
			var k: float = s["scale"] * u
			(s["node"] as Node3D).scale = Vector3(k, FLATTEN, k)
