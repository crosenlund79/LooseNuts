class_name Vehicle
extends CharacterBody3D
## A customer car.  Either drives itself along the lane (queueing, rolling into
## the intake, leaving after delivery), stands parked, sits on the lift, or is
## driven by a mechanic with forgiving arcade handling.

enum Mode { AUTOPILOT, PARKED, DRIVEN, LIFT, LEAVING }

const MODELS := {
	"bubble": {"file": "car_bubble", "length": 2.95, "width": 1.9, "paint": "paint_teal", "wheel_r": 0.34, "body_y": 0.34, "badge": Vector3(0.8, 0.8, -0.12)},
	"coupe": {"file": "car_coupe", "length": 3.5, "width": 1.92, "paint": "paint_red", "wheel_r": 0.36, "body_y": 0.35, "badge": Vector3(0.8, 0.68, -0.35)},
}
const PAINTS := {
	"bubble": [Color("36c3c9"), Color("ffcf3a"), Color("ff7fae"), Color("9be15d"), Color("b58cff")],
	"coupe": [Color("e8323a"), Color("2f6fe0"), Color("ff8a1f"), Color("37c08a"), Color("7a4fd8")],
}

const AUTO_SPEED := 4.2

var kind := "bubble"
## Fictional manufacturer (BrandCatalog entry); may be empty.
var brand := {}
var length := 2.95
var width := 1.9
var job: ServiceJob
var mode := Mode.AUTOPILOT
var driver: Node3D = null          # the Mechanic driving
var speed := 0.0                   # signed, along the car's forward
var yaw := PI * 0.5                # facing +X by default
var auto_target_x := 0.0
var on_lift := false
var arrived := false               # reached its autopilot target
var reject_time := 0.0             # > 0: the exit gate just refused this car
var fx: Node = null                # Fx (optional): exhaust / cough puffs

var visual: Node3D
var _body: Node3D
var _wheels: Array[Node3D] = []
var _front_wheels: Array[Node3D] = []
var _wheel_r := 0.34
var _body_y := 0.34
var _steer_vis := 0.0
var _roll := 0.0
var _pitch := 0.0
var _bounce := 0.0
var _bounce_v := 0.0
var _t := 0.0
var _puff_t := 0.0
var _prev_speed := 0.0
var _shape: CollisionShape3D


func setup(car_kind: String, paint: Color, service: ServiceJob, maker := {}) -> void:
	kind = car_kind
	job = service
	brand = maker
	var spec: Dictionary = MODELS[kind]
	length = spec["length"]
	width = spec["width"]
	_wheel_r = spec["wheel_r"]
	_body_y = spec["body_y"]
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.0
	safe_margin = 0.02
	_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(width - 0.08, 1.0, length - 0.1)
	_shape.shape = box
	_shape.position = Vector3(0, 0.65, 0)
	add_child(_shape)
	visual = Node3D.new()
	visual.name = "Visual"
	add_child(visual)
	var m: Node3D = (load("res://assets/models/" + spec["file"] + ".glb") as PackedScene).instantiate()
	visual.add_child(m)
	GarageMaterials.dress(m)
	_body = m.find_child("body", true, false)
	for wn in ["wheel_fl", "wheel_fr", "wheel_rl", "wheel_rr"]:
		var w: Node3D = m.find_child(wn, true, false)
		if w:
			_wheels.append(w)
			if wn.begins_with("wheel_f"):
				_front_wheels.append(w)
	var bonnet: Node3D = m.find_child("bonnet", true, false)
	if bonnet:
		bonnet.rotation_degrees.x = 0.0
	_repaint(m, spec["paint"], paint)
	if not brand.is_empty() and _body:
		var metas: Array = _body.find_children("*", "MeshInstance3D", true, false)
		if _body is MeshInstance3D:
			metas.append(_body)
		for mi in metas:
			(mi as MeshInstance3D).layers |= CompanyCar.DOOR_LAYER
		CompanyCar.add_door_decals(_body, BrandCatalog.logo(brand["id"]), spec["badge"], Vector2(0.46, 0.46))
	set_mode(Mode.AUTOPILOT)
	rotation.y = yaw


func _repaint(root: Node, paint_name: String, col: Color) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			var mat := mesh.surface_get_material(i) as StandardMaterial3D
			if mat and mat.resource_name == paint_name:
				var dup := mat.duplicate() as StandardMaterial3D
				dup.albedo_color = col
				(mi as MeshInstance3D).set_surface_override_material(i, dup)


func set_mode(m: Mode) -> void:
	mode = m
	var mask := Layout.L_WORLD | Layout.L_CAR
	match m:
		Mode.DRIVEN:
			mask |= Layout.L_MECH | Layout.L_CAR_FENCE | Layout.L_GATE
		Mode.PARKED:
			mask |= Layout.L_MECH | Layout.L_GATE
		Mode.AUTOPILOT:
			mask |= Layout.L_MECH
		Mode.LEAVING:
			mask = 0
		Mode.LIFT:
			mask = 0
	collision_layer = Layout.L_CAR if m != Mode.LEAVING else 0
	collision_mask = mask


func forward() -> Vector3:
	return ArcadeDrive.forward_of(yaw)


func right() -> Vector3:
	return Vector3(-cos(yaw), 0.0, sin(yaw))


## Distance from a point to this car's footprint (0 inside).
func distance_to_point(p: Vector3) -> float:
	var d := p - global_position
	var lx := absf(d.dot(right())) - width * 0.5
	var lz := absf(d.dot(forward())) - length * 0.5
	return Vector2(maxf(lx, 0.0), maxf(lz, 0.0)).length()


## Footprint corners in world XZ (for overlap tests).
func footprint() -> PackedVector2Array:
	var f := forward() * length * 0.5
	var r := right() * width * 0.5
	var c := global_position
	var pts := PackedVector2Array()
	for s in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1), Vector2(-1, 1)]:
		var p: Vector3 = c + f * s.x + r * s.y
		pts.append(Vector2(p.x, p.z))
	return pts


func overlaps_rect(r: Rect2) -> bool:
	for p in footprint():
		if r.has_point(p):
			return true
	var c := Vector2(global_position.x, global_position.z)
	return r.has_point(c)


func raised() -> bool:
	return on_lift and global_position.y > 0.05


## Can a mechanic get in right now?
func enterable() -> bool:
	if driver != null or job.delivered:
		return false
	if mode == Mode.PARKED:
		return true
	if mode == Mode.LIFT:
		return global_position.y < 0.01
	return false


func set_driver(m: Node3D) -> void:
	driver = m
	on_lift = false
	set_mode(Mode.DRIVEN)
	_bounce_v -= 1.6


func clear_driver() -> void:
	driver = null
	speed = 0.0
	set_mode(Mode.PARKED)
	_bounce_v -= 1.2


func _physics_process(delta: float) -> void:
	_t += delta
	reject_time = maxf(0.0, reject_time - delta)
	match mode:
		Mode.DRIVEN:
			_drive(delta)
		Mode.AUTOPILOT, Mode.LEAVING:
			_autopilot(delta)
		Mode.PARKED:
			speed = 0.0
		Mode.LIFT:
			speed = 0.0
	_animate(delta)


func _drive(dt: float) -> void:
	var inp: InputFrame = driver.call("drive_input") if driver else InputFrame.new()
	var steer := inp.move.x
	speed = ArcadeDrive.step_speed(speed, inp.throttle, inp.brake, dt)
	var w := ArcadeDrive.yaw_rate(speed, steer, maxf(inp.throttle, inp.brake))
	yaw = wrapf(yaw + w * dt, -PI, PI)
	rotation.y = yaw
	_steer_vis = lerpf(_steer_vis, steer, 1.0 - exp(-dt * 12.0))
	velocity = forward() * speed
	move_and_slide()
	if get_slide_collision_count() > 0:
		var actual := get_real_velocity().dot(forward())
		if absf(actual) < absf(speed) - 0.3:
			_bounce_v -= absf(speed - actual) * 0.4
			speed = actual * 0.5
	global_position.y = 0.0


func _autopilot(dt: float) -> void:
	var target := auto_target_x
	var dx := target - global_position.x
	var want := clampf(dx * 1.6, 0.0, AUTO_SPEED)
	if mode == Mode.LEAVING:
		want = 6.0
	speed = move_toward(speed, want, (8.0 if want > speed else 10.0) * dt)
	if dx <= 0.01 and mode == Mode.AUTOPILOT:
		speed = 0.0
	yaw = lerp_angle(yaw, PI * 0.5, 1.0 - exp(-dt * 4.0))
	rotation.y = yaw
	velocity = Vector3(speed, 0, 0)
	if mode == Mode.LEAVING:
		global_position += velocity * dt
	else:
		move_and_slide()
		global_position.z = lerpf(global_position.z, Layout.LANE_Z, 1.0 - exp(-dt * 3.0))
	global_position.y = 0.0
	arrived = mode == Mode.AUTOPILOT and absf(dx) < 0.08 and absf(speed) < 0.1


# ------------------------------------------------------------------ visuals

func _animate(dt: float) -> void:
	if _body == null:
		return
	var accel := (speed - _prev_speed) / maxf(dt, 0.001)
	_prev_speed = speed
	_pitch = lerpf(_pitch, clampf(-accel * 0.6, -4.0, 4.0), 1.0 - exp(-dt * 6.0))
	var turn := _steer_vis * clampf(absf(speed) / 4.0, 0.0, 1.0) if mode == Mode.DRIVEN else 0.0
	_roll = lerpf(_roll, turn * 4.0, 1.0 - exp(-dt * 6.0))
	# springy body
	_bounce_v += (-_bounce * 140.0 - _bounce_v * 9.0) * dt
	_bounce += _bounce_v * dt
	var sick := not job.oil_changed and mode != Mode.LEAVING
	var cough := pow(maxf(0.0, sin(_t * 2.1 + float(job.id))), 12.0) if sick and absf(speed) < 0.5 else 0.0
	var moving := clampf(absf(speed) / 3.0, 0.0, 1.0)
	_body.position.y = _body_y + _bounce * 0.12 + sin(_t * 9.0) * 0.012 * moving + cough * 0.035
	_body.rotation_degrees = Vector3(_pitch - cough * 2.5, 0.0, _roll + sin(_t * 5.3) * 0.5 * moving)
	var sc := 1.0 + cough * 0.04 - _bounce * 0.05
	_body.scale = Vector3(1.0 / sqrt(sc), sc, 1.0 / sqrt(sc))
	for w in _wheels:
		w.rotation.x += speed * dt / _wheel_r
	for w in _front_wheels:
		w.rotation.y = _steer_vis * 0.45 if mode == Mode.DRIVEN else 0.0
	if fx:
		_puff_t -= dt
		if cough > 0.6 and _puff_t <= 0.0:
			_puff_t = 0.6
			fx.call("puff", global_position + forward() * (length * 0.5 - 0.2) + Vector3(0, 1.0, 0), 0.35, Color(0.35, 0.33, 0.38))
		elif mode == Mode.DRIVEN and accel > 2.0 and _puff_t <= 0.0:
			_puff_t = 0.18
			fx.call("puff", global_position - forward() * (length * 0.5 + 0.1) + Vector3(0, 0.35, 0), 0.22, Color(0.75, 0.75, 0.78))


func bump(amount := 1.0) -> void:
	_bounce_v -= amount
