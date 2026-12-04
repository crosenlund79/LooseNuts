class_name Lift
extends Node3D
## Two-post hydraulic lift with its physical button and the oil drain caddy.
## Cars line up along X between the posts.  A parked car that is roughly
## aligned is pulled into place ("positioning assistance"); the button raises
## it, and lowers it again unless somebody is standing underneath.

enum State { DOWN, RAISING, UP, LOWERING }

const RAISE_HEIGHT := 1.45
const ZONE_HALF := Vector2(1.7, 0.9)      # snap zone around the lift centre (x along the car)
const ALIGN_DEG := 32.0
const UNDER_HALF := Vector2(1.85, 1.1)    # "beneath the car" area
const SNAP_TIME := 0.35
const POST_Z := 1.72

signal pressed(result: String)

var state := State.DOWN
var height := 0.0
var car: Vehicle = null
var travel_time := 2.2

var _carriage: Node3D
var _button_cap: Node3D
var _button_light: OmniLight3D
var _caddy: Node3D
var _bowl: Node3D
var _stream: MeshInstance3D
var _caddy_t := 0.0                # 0 = parked at home, 1 = under the car
var _press_anim := 0.0
var _flash := 0.0
var _flash_col := Color.RED
var _snap_from := Transform3D()
var _snap_t := -1.0
var _snap_to_yaw := 0.0
var draining := 0.0                # 0..1 visual stream amount, set by the oil change


func _ready() -> void:
	var lift: Node3D = (load("res://assets/models/prop_lift_game.glb") as PackedScene).instantiate()
	lift.rotation_degrees.y = 90.0
	add_child(lift)
	_carriage = lift.find_child("carriage", true, false)
	for s in [-1.0, 1.0]:
		_post_collider(Vector3(0.46, 2.8, 0.5), Vector3(0, 1.4, s * POST_Z))
	# button pedestal
	var btn: Node3D = (load("res://assets/models/prop_lift_button.glb") as PackedScene).instantiate()
	btn.position = Layout.LIFT_BUTTON_POS - position
	btn.rotation_degrees.y = 0.0
	add_child(btn)
	_button_cap = btn.find_child("cap", true, false)
	_post_collider(Vector3(0.45, 1.2, 0.45), btn.position + Vector3(0, 0.6, 0))
	_button_light = OmniLight3D.new()
	_button_light.position = btn.position + Vector3(0, 1.5, 0.2)
	_button_light.omni_range = 1.4
	_button_light.light_energy = 0.0
	add_child(_button_light)
	# drain caddy
	_caddy = (load("res://assets/models/prop_drain_caddy.glb") as PackedScene).instantiate()
	add_child(_caddy)
	_bowl = _caddy.find_child("bowl", true, false)
	_stream = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.035
	cm.bottom_radius = 0.05
	cm.height = 1.0
	cm.radial_segments = 10
	_stream.mesh = cm
	var oil := ShaderMaterial.new()
	oil.shader = load("res://assets/shaders/oil.gdshader")
	_stream.material_override = oil
	_stream.visible = false
	add_child(_stream)
	GarageMaterials.dress(self)
	_update_caddy(0.0)


func _post_collider(size: Vector3, pos: Vector3) -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = Layout.L_WORLD
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	sb.position = pos
	add_child(sb)


func reset() -> void:
	state = State.DOWN
	height = 0.0
	car = null
	_snap_t = -1.0
	_caddy_t = 0.0
	draining = 0.0
	_apply_height()
	_update_caddy(0.0)


## Is this car (parked at its current pose) close and straight enough to snap?
static func alignment(car_pos: Vector3, car_yaw: float, center: Vector3) -> Dictionary:
	var d := car_pos - center
	var in_zone := absf(d.x) <= ZONE_HALF.x and absf(d.z) <= ZONE_HALF.y
	# cars may face either way along the lift
	var yaw_a := PI * 0.5
	var yaw_b := -PI * 0.5
	var da := absf(angle_difference(car_yaw, yaw_a))
	var db := absf(angle_difference(car_yaw, yaw_b))
	var target := yaw_a if da <= db else yaw_b
	var aligned := minf(da, db) <= deg_to_rad(ALIGN_DEG)
	return {"in_zone": in_zone, "aligned": aligned, "ok": in_zone and aligned, "yaw": target}


## Called when a mechanic leaves a car: pulls it onto the lift if it is close.
func try_snap(v: Vehicle) -> bool:
	if car != null or state != State.DOWN:
		return false
	var a := alignment(v.global_position, v.yaw, global_position)
	if not a["ok"]:
		return false
	car = v
	v.on_lift = true
	v.set_mode(Vehicle.Mode.LIFT)
	_snap_from = v.global_transform
	_snap_to_yaw = a["yaw"]
	_snap_t = 0.0
	return true


## The car leaves the lift (somebody drives it away).
func release(v: Vehicle) -> void:
	if car == v:
		car = null
		v.on_lift = false


func is_under(p: Vector3) -> bool:
	var d := p - global_position
	return absf(d.x) <= UNDER_HALF.x and absf(d.z) <= UNDER_HALF.y


## Button press.  Returns "raise", "lower", "blocked_under", "no_car", "busy"
## or "occupied" (someone is sitting in the car).
func press(mechanics: Array) -> String:
	_press_anim = 1.0
	var result := _press_result(mechanics)
	match result:
		"raise":
			state = State.RAISING
		"lower":
			state = State.LOWERING
	_flash = 1.0
	_flash_col = Color(0.3, 1.0, 0.4) if result in ["raise", "lower"] else Color(1.0, 0.2, 0.15)
	pressed.emit(result)
	return result


func _press_result(mechanics: Array) -> String:
	match state:
		State.RAISING, State.LOWERING:
			return "busy"
		State.DOWN:
			if car == null or _snap_t >= 0.0:
				return "no_car"
			if car.driver != null:
				return "occupied"
			return "raise"
		State.UP:
			for m in mechanics:
				if is_under((m as Node3D).global_position):
					return "blocked_under"
			return "lower"
	return "busy"


## What pressing the button would do now (for prompts).
func preview(mechanics: Array) -> String:
	return _press_result(mechanics)


func _physics_process(delta: float) -> void:
	if _snap_t >= 0.0 and car:
		_snap_t += delta / SNAP_TIME
		var u := smoothstep(0.0, 1.0, minf(_snap_t, 1.0))
		var p := _snap_from.origin.lerp(Vector3(global_position.x, 0.0, global_position.z), u)
		car.global_position = p
		car.yaw = lerp_angle(_snap_from.basis.get_euler().y, _snap_to_yaw, u)
		car.rotation.y = car.yaw
		if _snap_t >= 1.0:
			_snap_t = -1.0
			car.bump(1.4)
	var speed := RAISE_HEIGHT / maxf(travel_time, 0.1)
	match state:
		State.RAISING:
			height = minf(RAISE_HEIGHT, height + speed * delta)
			if height >= RAISE_HEIGHT:
				state = State.UP
				if car:
					car.bump(1.0)
		State.LOWERING:
			height = maxf(0.0, height - speed * delta)
			if height <= 0.0:
				state = State.DOWN
				if car:
					car.bump(1.8)
	_apply_height()
	var want_caddy := 1.0 if state == State.UP and car and car.job.diagnosed and not car.job.oil_changed else 0.0
	if state == State.LOWERING:
		want_caddy = 0.0
	_caddy_t = move_toward(_caddy_t, want_caddy, delta / 1.1)
	_update_caddy(delta)
	_press_anim = maxf(0.0, _press_anim - delta * 5.0)
	_flash = maxf(0.0, _flash - delta * 1.8)
	if _button_cap:
		_button_cap.position.y = 1.18 - 0.05 * sin(_press_anim * PI)
	_button_light.light_color = _flash_col
	_button_light.light_energy = _flash * 2.0


func _apply_height() -> void:
	# slight ease so the platform starts and stops softly
	var h := height
	if _carriage:
		_carriage.position.y = h
	if car and _snap_t < 0.0 and car.mode == Vehicle.Mode.LIFT:
		car.global_position.y = maxf(0.0, h - 0.06) if h > 0.06 else 0.0


func _update_caddy(_dt: float) -> void:
	if _caddy == null:
		return
	var home := Layout.CADDY_HOME - global_position
	var under := Vector3(1.0, 0.0, -0.15)      # engine end, clear of the camera-side post
	var u := smoothstep(0.0, 1.0, _caddy_t)
	_caddy.position = home.lerp(under, u)
	_caddy.rotation.y = lerpf(0.4, 0.0, u) + sin(u * PI) * 0.4
	if _bowl:
		_bowl.position.y = lerpf(0.45, 0.62, u)
	var show := draining > 0.02 and u > 0.95 and car != null
	_stream.visible = show
	if show:
		var top := car.global_position.y + 0.3 - global_position.y
		var bottom := (_bowl.position.y if _bowl else 0.6) + 0.66
		var len := maxf(0.05, top - bottom)
		_stream.position = Vector3(under.x, bottom + len * 0.5, under.z)
		_stream.scale = Vector3(draining, len, draining)
