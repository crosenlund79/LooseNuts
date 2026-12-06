class_name CompanyCar
extends Node3D
## The team's little yellow company car (the Fiasco Bambino): the mascot that
## carries the mechanics between jobs. Purely visual: whoever moves this node
## (the mission map, or nobody when parked) drives it, and it works out its own
## speed and turning to animate springy suspension, wheel spin and steering,
## and to feed the engine sound.

const WHEEL_R := 0.3
const BODY_Y := 0.3
const DOOR_LAYER := 1 << 10          # render layer that only the door decals project onto

@export var engine_enabled := false
@export var cruise_speed := 9.0       # speed treated as full engine load

var engine: EngineSound
var speed := 0.0
var turn := 0.0

var _model: Node3D
var _body: Node3D
var _wheels: Array[Node3D] = []
var _front: Array[Node3D] = []
var _last_pos := Vector3.ZERO
var _last_yaw := 0.0
var _bounce := 0.0
var _bounce_v := 0.0
var _pitch := 0.0
var _roll := 0.0
var _prev_speed := 0.0
var _t := 0.0
var _started := false


func _ready() -> void:
	_model = (load("res://assets/models/car_company.glb") as PackedScene).instantiate()
	_model.name = "Model"
	add_child(_model)
	GarageMaterials.dress(_model)
	_body = _model.find_child("body", true, false)
	for wn in ["wheel_fl", "wheel_fr", "wheel_rl", "wheel_rr"]:
		var w: Node3D = _model.find_child(wn, true, false)
		if w:
			_wheels.append(w)
			if wn.begins_with("wheel_f"):
				_front.append(w)
	for mi in _model.find_children("*", "MeshInstance3D", true, false):
		if mi == _body or mi.get_parent() == _body:
			(mi as MeshInstance3D).layers |= DOOR_LAYER
	if _body:
		add_door_decals(_body, AssetResolver.shared().get_texture("company_door"), Vector3(0.79, 0.63, -0.14), Vector2(0.8, 0.4))
	if engine_enabled:
		engine = EngineSound.new()
		engine.name = "Engine"
		add_child(engine)
	_last_pos = global_position
	_last_yaw = global_rotation.y


## Projects `tex` onto both flanks of `body` (local space: +X/-X sides).
## Meshes that should receive it need DOOR_LAYER in their render layers.
static func add_door_decals(body: Node3D, tex: Texture2D, side_center: Vector3, size: Vector2) -> void:
	if tex == null:
		return
	for sx in [-1.0, 1.0]:
		var d := Decal.new()
		d.name = "DoorDecal" + ("R" if sx > 0 else "L")
		d.texture_albedo = tex
		d.size = Vector3(size.x, 0.5, size.y)
		d.cull_mask = DOOR_LAYER
		d.normal_fade = 0.35
		d.upper_fade = 0.05
		d.lower_fade = 0.05
		# local Y = outward normal (projection goes along -Y), X = texture right
		# as seen from outside, Z = texture down.
		var n := Vector3(sx, 0, 0)
		var right := Vector3(0, 0, -sx)
		d.transform = Transform3D(Basis(right, n, right.cross(n)), Vector3(side_center.x * sx, side_center.y, side_center.z))
		body.add_child(d)


func start_engine() -> void:
	if engine and not _started:
		_started = true
		engine.start_engine()


func rev() -> void:
	bump(1.4)
	if engine:
		engine.rev()


func bump(amount := 1.0) -> void:
	_bounce_v -= amount


func _process(dt: float) -> void:
	if dt <= 0.0:
		return
	_t += dt
	var p := global_position
	var fwd := global_transform.basis.z
	var moved := p - _last_pos
	var yaw := global_rotation.y
	var dyaw := wrapf(yaw - _last_yaw, -PI, PI)
	_last_pos = p
	_last_yaw = yaw
	speed = lerpf(speed, moved.dot(fwd) / dt, 1.0 - exp(-dt * 10.0))
	turn = lerpf(turn, clampf(dyaw / dt, -3.0, 3.0), 1.0 - exp(-dt * 8.0))
	_animate(dt)
	if engine:
		engine.set_load(absf(speed) / cruise_speed)


func _animate(dt: float) -> void:
	if _body == null:
		return
	var accel := (speed - _prev_speed) / dt
	_prev_speed = speed
	_pitch = lerpf(_pitch, clampf(-accel * 0.5, -5.0, 5.0), 1.0 - exp(-dt * 6.0))
	_roll = lerpf(_roll, clampf(-turn * absf(speed) * 0.9, -6.0, 6.0), 1.0 - exp(-dt * 6.0))
	_bounce_v += (-_bounce * 140.0 - _bounce_v * 8.0) * dt
	_bounce += _bounce_v * dt
	var moving := clampf(absf(speed) / 3.0, 0.0, 1.0)
	# a two-cylinder shiver at idle, a little road buzz while moving
	var shiver := sin(_t * 47.0) * 0.004 * (1.0 - moving) + sin(_t * 11.0) * 0.01 * moving
	_body.position.y = BODY_Y + _bounce * 0.12 + shiver
	_body.rotation_degrees = Vector3(_pitch, 0.0, _roll + sin(_t * 5.1) * 0.6 * moving)
	var sc := 1.0 - _bounce * 0.05
	_body.scale = Vector3(1.0 / sqrt(sc), sc, 1.0 / sqrt(sc))
	for w in _wheels:
		w.rotation.x += speed * dt / WHEEL_R
	for w in _front:
		w.rotation.y = clampf(turn * 0.35, -0.5, 0.5)
