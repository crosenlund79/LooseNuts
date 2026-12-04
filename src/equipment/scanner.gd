class_name Scanner
extends Node3D
## The handheld diagnostic device.  It is a single physical object shared by
## both mechanics: docked on its charging stand, carried, lying on the floor,
## or flying through the air after a slip.

enum State { DOCKED, CARRIED, FLOOR, FLYING }

const PICK_RANGE := 1.15
const CRADLE := Vector3(0.0, 1.02, 0.03)

var state := State.DOCKED
var holder: Node3D = null
var scanning := false
var _model: Node3D
var _rings: Array[MeshInstance3D] = []
var _fly_from := Vector3.ZERO
var _fly_to := Vector3.ZERO
var _fly_t := 0.0
var _t := 0.0
var _floor_yaw := 0.0


func _ready() -> void:
	_model = (load("res://assets/models/prop_scanner.glb") as PackedScene).instantiate()
	_model.scale = Vector3.ONE * 1.15
	add_child(_model)
	GarageMaterials.dress(_model)
	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.albedo_color = Color(0.3, 1.0, 0.9, 0.7)
	ring_mat.emission_enabled = true
	for i in 3:
		var r := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.2
		tm.outer_radius = 0.24
		tm.rings = 24
		tm.ring_segments = 6
		r.mesh = tm
		r.material_override = ring_mat.duplicate()
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		r.top_level = true
		r.visible = false
		add_child(r)
		_rings.append(r)
	reset()


func reset() -> void:
	state = State.DOCKED
	holder = null
	scanning = false
	global_position = Layout.DOCK_POS + CRADLE
	rotation = Vector3(deg_to_rad(-25.0), 0.0, 0.0)


func can_pick_up(p: Vector3) -> bool:
	if state == State.CARRIED or state == State.FLYING:
		return false
	var d := global_position - p
	d.y = 0.0
	# the dock sits behind its own collider: be as forgiving there as for returning
	return d.length() <= (PICK_RANGE + 0.35 if state == State.DOCKED else PICK_RANGE)


func near_dock(p: Vector3) -> bool:
	var d := Layout.DOCK_POS - p
	d.y = 0.0
	return d.length() <= PICK_RANGE + 0.35


func pick_up(m: Node3D) -> void:
	state = State.CARRIED
	holder = m


func drop(at: Vector3) -> void:
	state = State.FLOOR
	holder = null
	scanning = false
	_floor_yaw = randf() * TAU
	global_position = Vector3(at.x, 0.07, at.z)
	rotation = Vector3(0.0, _floor_yaw, 0.0)


func put_in_dock() -> void:
	state = State.DOCKED
	holder = null
	scanning = false
	global_position = Layout.DOCK_POS + CRADLE
	rotation = Vector3(deg_to_rad(-25.0), 0.0, 0.0)


## Knocked out of a mechanic's hands: flies in an arc and lands on the floor.
func fling(from: Vector3, dir: Vector3) -> void:
	state = State.FLYING
	holder = null
	scanning = false
	_fly_from = from
	var to := from + dir.normalized() * 1.9
	to.x = clampf(to.x, Layout.X0 + 0.5, Layout.X1 - 0.5)
	to.z = clampf(to.z, Layout.Z_BACK + 0.5, Layout.Z_FRONT - 0.5)
	_fly_to = Vector3(to.x, 0.07, to.z)
	_fly_t = 0.0
	_floor_yaw = randf() * TAU


func _process(delta: float) -> void:
	_t += delta
	match state:
		State.CARRIED:
			if holder:
				global_transform = holder.call("carry_transform")
		State.FLYING:
			_fly_t = minf(1.0, _fly_t + delta / 0.6)
			var p := _fly_from.lerp(_fly_to, _fly_t)
			p.y = lerpf(_fly_from.y, _fly_to.y, _fly_t) + sin(_fly_t * PI) * 1.2
			global_position = p
			rotation = Vector3(_fly_t * TAU * 1.5, _floor_yaw, _fly_t * TAU)
			if _fly_t >= 1.0:
				state = State.FLOOR
				rotation = Vector3(0.0, _floor_yaw, 0.0)
		State.FLOOR:
			global_position.y = 0.07
	# a bit oversized away from the dock so it reads clearly in a mechanic's hands
	var want := 1.15 if state == State.DOCKED else 1.5
	_model.scale = _model.scale.move_toward(Vector3.ONE * want, delta * 4.0)
	_update_rings()


func _update_rings() -> void:
	for i in _rings.size():
		var r := _rings[i]
		r.visible = scanning
		if not scanning:
			continue
		var u := fmod(_t * 1.6 + float(i) / _rings.size(), 1.0)
		var fwd := global_transform.basis.z      # the holder's facing direction
		r.global_position = global_position + Vector3(0, 0.1, 0) + Vector3(fwd.x, 0, fwd.z).normalized() * u * 0.9
		var s := 0.6 + u * 1.6
		r.scale = Vector3(s, s, s)
		r.rotation = Vector3(PI * 0.5, atan2(fwd.x, fwd.z), 0.0)
		(r.material_override as StandardMaterial3D).albedo_color.a = 0.75 * (1.0 - u)
