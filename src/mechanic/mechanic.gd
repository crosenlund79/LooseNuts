class_name Mechanic
extends CharacterBody3D
## A player-controlled mechanic.  Both mechanics can do everything: walk,
## drive any car, carry the scanner, diagnose, run the lift and change oil.
## Slipping in oil is a short, harmless slapstick interruption.

enum State { FREE, WORKING, ENTERING, DRIVING, EXITING, SLIDING, FALLEN, GETTING_UP, CELEBRATE }

const MAX_SPEED := 4.5
const ACCEL := 34.0
const OIL_ACCEL := 6.0          # very little grip while recovering in oil
const TURN := 14.0
const CHAR_SCALE := 1.3
const HIP_Y := 0.47
const HOP_TIME := 0.32
const CARRY_LOCAL := Vector3(0.0, 1.02, 0.55)
const COLORS := [Color("3b82f6"), Color("f97316")]
const MODELS := ["player_a", "player_b"]

var player := 0
var color := Color.WHITE
var input: PlayerInput
var game: LooseNutsGame
var state := State.FREE
var state_time := 0.0
var facing := 0.0                     # yaw; 0 = facing +Z (towards the camera)
var carrying: Scanner = null
var car: Vehicle = null               # the car being driven / entered / exited
var work := ""                        # "scan" or "oil" while WORKING
var work_car: Vehicle = null
var immune := 0.0
var frozen := false                   # round over: no control
var actions := {}                     # current prompts: {"interact": {...}, "pickup": {...}}
var accident_count := 0

var visual: Node3D
var _tilt: Node3D
var _model: Node3D
var _anim: MechanicAnimator
var _ring: MeshInstance3D
var _stars: Array[Node3D] = []
var _wrench: Node3D
var _hop_from := Vector3.ZERO
var _hop_to := Vector3.ZERO
var _slide_vel := Vector3.ZERO
var _frame := InputFrame.new()


func setup(index: int, player_input: PlayerInput, g: LooseNutsGame) -> void:
	player = index
	input = player_input
	game = g
	color = COLORS[index % COLORS.size()]
	name = "Mechanic%d" % (index + 1)
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	wall_min_slide_angle = 0.0
	collision_layer = Layout.L_MECH
	_set_collisions(true)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.5
	cs.shape = cap
	cs.position = Vector3(0, 0.75, 0)
	add_child(cs)
	visual = Node3D.new()
	visual.name = "Visual"
	add_child(visual)
	_tilt = Node3D.new()
	_tilt.position.y = HIP_Y
	visual.add_child(_tilt)
	_model = (load("res://assets/models/%s.glb" % MODELS[index % MODELS.size()]) as PackedScene).instantiate()
	_model.position.y = -HIP_Y
	_model.scale = Vector3.ONE * CHAR_SCALE
	_tilt.add_child(_model)
	GarageMaterials.dress(_model)
	_anim = MechanicAnimator.new(_model)
	_add_silhouette()
	_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.42
	tm.outer_radius = 0.52
	tm.rings = 32
	tm.ring_segments = 4
	_ring.mesh = tm
	_ring.scale = Vector3(1, 0.08, 1)
	_ring.position.y = 0.02
	var rm := StandardMaterial3D.new()
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.albedo_color = Color(color, 0.75)
	_ring.material_override = rm
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	var star_scene: PackedScene = load("res://assets/models/prop_star.glb")
	for i in 3:
		var s: Node3D = star_scene.instantiate()
		GarageMaterials.dress(s)
		s.top_level = true
		s.visible = false
		s.scale = Vector3.ONE * 1.6
		add_child(s)
		_stars.append(s)
	_wrench = (load("res://assets/models/prop_big_wrench.glb") as PackedScene).instantiate()
	GarageMaterials.dress(_wrench)
	_wrench.top_level = true
	_wrench.visible = false
	add_child(_wrench)


func _add_silhouette() -> void:
	var sil := ShaderMaterial.new()
	sil.shader = load("res://assets/shaders/silhouette.gdshader")
	sil.set_shader_parameter("color", Color(color, 0.6))
	for mi in _model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_overlay = sil


func _set_collisions(on: bool) -> void:
	if on:
		collision_layer = Layout.L_MECH
		collision_mask = Layout.L_WORLD | Layout.L_MECH | Layout.L_CAR | Layout.L_MECH_FENCE
	else:
		collision_layer = 0
		collision_mask = 0


func reset(spawn: Vector3) -> void:
	if carrying:
		carrying = null
	car = null
	work = ""
	work_car = null
	immune = 0.0
	frozen = false
	velocity = Vector3.ZERO
	global_position = spawn
	facing = PI
	visual.visible = true
	_ring.visible = true
	_set_collisions(true)
	_enter(State.FREE)


func _enter(s: State) -> void:
	state = s
	state_time = 0.0


# ------------------------------------------------------------------ queries used by others

func drive_input() -> InputFrame:
	return _frame if not frozen else InputFrame.new()


func carry_transform() -> Transform3D:
	var b := Basis(Vector3.UP, facing) * Basis(Vector3.RIGHT, deg_to_rad(-35.0))
	var p := global_position + Basis(Vector3.UP, facing) * CARRY_LOCAL + Vector3(0, visual.position.y, 0)
	if state == State.WORKING and work == "scan":
		# held up towards the car so it stays visible from the camera
		p += Basis(Vector3.UP, facing) * Vector3(0, 0.62, 0.05)
		b = Basis(Vector3.UP, facing) * Basis(Vector3.RIGHT, deg_to_rad(-70.0))
	return Transform3D(b, p)


func is_down() -> bool:
	return state in [State.SLIDING, State.FALLEN, State.GETTING_UP]


func ground_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


# ------------------------------------------------------------------ main loop

func _physics_process(dt: float) -> void:
	if input == null:
		return
	_frame = input.poll()
	if frozen:
		_frame = InputFrame.new()
	state_time += dt
	immune = maxf(0.0, immune - dt)
	match state:
		State.FREE:
			_free(dt)
		State.WORKING:
			_working(dt)
		State.ENTERING:
			_hop(dt, true)
		State.EXITING:
			_hop(dt, false)
		State.DRIVING:
			_driving(dt)
		State.SLIDING:
			_sliding(dt)
		State.FALLEN:
			_slide_decay(dt, 9.0)
			if state_time >= SlipRules.FALLEN_TIME:
				_enter(State.GETTING_UP)
		State.GETTING_UP:
			if state_time >= SlipRules.GETUP_TIME:
				immune = SlipRules.IMMUNE_TIME
				_anim.kick_squash(0.25)
				_enter(State.FREE)
		State.CELEBRATE:
			velocity = Vector3.ZERO
			if state_time >= 1.1:
				_enter(State.FREE)
	global_position.y = 0.0
	_update_visual(dt)


func _free(dt: float) -> void:
	var mv := Vector3(_frame.move.x, 0.0, _frame.move.y)
	var target := mv * MAX_SPEED
	var in_oil := game.spills.is_in_oil(global_position)
	var acc := OIL_ACCEL if in_oil and immune > 0.0 else ACCEL
	var hv := Vector3(velocity.x, 0.0, velocity.z).move_toward(target, acc * dt)
	velocity = hv
	if mv.length() > 0.1:
		facing = lerp_angle(facing, atan2(mv.x, mv.z), 1.0 - exp(-dt * TURN))
	move_and_slide()
	if SlipRules.should_slip(in_oil, ground_speed(), immune):
		slip()
		return
	actions = Interactions.resolve(self, game)
	if _frame.interact_pressed:
		_do(actions.get("interact", {}))
	elif _frame.pickup_pressed:
		_do(actions.get("pickup", {}))


func _do(action: Dictionary) -> void:
	if action.is_empty() or not action.get("enabled", false):
		if not action.is_empty():
			game.on_refused(self, action)
		return
	var target = action.get("target")
	match action["kind"]:
		"enter":
			enter_car(target)
		"scan":
			_start_work("scan", target)
		"oil":
			_start_work("oil", target)
		"lift":
			game.lift.press(game.mechanics)
		"pickup":
			carrying = target
			carrying.pick_up(self)
			_anim.kick_squash(0.15)
		"drop":
			carrying.drop(global_position + Basis(Vector3.UP, facing) * Vector3(0, 0, 0.6))
			carrying = null
		"dock":
			carrying.put_in_dock()
			carrying = null


func _start_work(kind: String, v: Vehicle) -> void:
	work = kind
	work_car = v
	velocity = Vector3.ZERO
	var to := v.global_position - global_position
	if kind == "scan":
		facing = atan2(to.x, to.z)
	else:
		facing = 0.0
	_enter(State.WORKING)


func _working(dt: float) -> void:
	velocity = Vector3.ZERO
	actions = {"interact": {"kind": "stop", "label": "Working", "enabled": false, "icon": work}}
	var stop := _frame.move.length() > 0.5 or _frame.pickup_pressed or _frame.interact_pressed
	if not Interactions.work_valid(self, game, work, work_car):
		stop = true
	if stop:
		_stop_work()
		return
	var job := work_car.job
	if work == "scan":
		carrying.scanning = true
		if job.add_diagnose(dt / game.config.diagnose_time):
			game.on_diagnosed(self, work_car)
			_stop_work()
	else:
		game.lift.draining = clampf(1.0 - absf(job.oil_progress - 0.4) / 0.4, 0.0, 1.0)
		if job.add_oil(dt / game.config.oil_change_time):
			game.on_oil_changed(self, work_car)
			_stop_work()


func _stop_work() -> void:
	if carrying:
		carrying.scanning = false
	if work == "oil":
		game.lift.draining = 0.0
	work = ""
	work_car = null
	_enter(State.FREE)


# ------------------------------------------------------------------ cars

func enter_car(v: Vehicle) -> void:
	if carrying:
		carrying.drop(global_position)
		carrying = null
	car = v
	v.driver = self          # reserve it so nobody else jumps in mid-hop
	_hop_from = global_position
	_hop_to = v.global_position + (-v.right()) * (v.width * 0.5 - 0.1)
	velocity = Vector3.ZERO
	_set_collisions(false)
	facing = atan2(_hop_to.x - _hop_from.x, _hop_to.z - _hop_from.z)
	_enter(State.ENTERING)


func exit_car() -> void:
	var v := car
	if v == null:
		return
	var spot := game.find_exit_spot(v)
	v.clear_driver()
	if not game.lift.try_snap(v):
		pass
	_hop_from = v.global_position + (-v.right()) * (v.width * 0.5 - 0.1)
	_hop_to = spot
	global_position = _hop_from
	facing = atan2(_hop_to.x - _hop_from.x, _hop_to.z - _hop_from.z)
	visual.visible = true
	_ring.visible = true
	car = null
	_enter(State.EXITING)


## Delivery: hop out next to the exit and cheer.
func eject_celebrate(spot: Vector3) -> void:
	exit_car_to(spot)
	_celebrate_after_hop = true


var _celebrate_after_hop := false


func exit_car_to(spot: Vector3) -> void:
	var v := car
	if v == null:
		return
	_hop_from = v.global_position + (-v.right()) * (v.width * 0.5 - 0.1)
	_hop_to = spot
	global_position = _hop_from
	facing = atan2(_hop_to.x - _hop_from.x, _hop_to.z - _hop_from.z)
	visual.visible = true
	_ring.visible = true
	car = null
	_enter(State.EXITING)


func _hop(_dt: float, entering: bool) -> void:
	var u := clampf(state_time / HOP_TIME, 0.0, 1.0)
	var to := _hop_to
	if entering and car:
		to = car.global_position + (-car.right()) * (car.width * 0.5 - 0.1)
	var p := _hop_from.lerp(to, u)
	global_position = Vector3(p.x, 0.0, p.z)
	visual.position.y = sin(u * PI) * 0.7
	var s := lerpf(1.0, 0.25, u) if entering else lerpf(0.3, 1.0, u)
	visual.scale = Vector3(s, s, s)
	if u >= 1.0:
		visual.scale = Vector3.ONE
		visual.position.y = 0.0
		if entering:
			visual.visible = false
			_ring.visible = false
			car.set_driver(self)
			game.on_car_entered(self, car)
			_enter(State.DRIVING)
		else:
			_set_collisions(true)
			_anim.kick_squash(0.3)
			if _celebrate_after_hop:
				_celebrate_after_hop = false
				_enter(State.CELEBRATE)
			else:
				_enter(State.FREE)


func _driving(_dt: float) -> void:
	if car == null:
		_enter(State.FREE)
		return
	global_position = Vector3(car.global_position.x, 0.0, car.global_position.z)
	velocity = Vector3.ZERO
	actions = {"interact": Interactions.exit_action(self, game)}
	if _frame.interact_pressed:
		exit_car()


# ------------------------------------------------------------------ slapstick

func slip() -> void:
	var dir := Vector3(velocity.x, 0.0, velocity.z)
	if dir.length() < 0.1:
		dir = Basis(Vector3.UP, facing) * Vector3(0, 0, 1)
	if carrying:
		carrying.fling(carry_transform().origin, dir)
		carrying = null
	if work != "":
		_stop_work()
	_slide_vel = dir.normalized() * maxf(dir.length(), 3.2) * 1.15
	facing = atan2(dir.x, dir.z)
	accident_count += 1
	game.on_slipped(self)
	_enter(State.SLIDING)


func _sliding(dt: float) -> void:
	velocity = _slide_vel
	move_and_slide()
	_slide_vel = _slide_vel.move_toward(Vector3.ZERO, 3.0 * dt)
	if get_slide_collision_count() > 0:
		_slide_vel *= 0.3
	if state_time >= SlipRules.SLIDE_TIME:
		game.fx.stars(global_position + Vector3(0, 0.6, 0), 5)
		_anim.kick_squash(-0.3)
		_enter(State.FALLEN)


func _slide_decay(dt: float, k: float) -> void:
	_slide_vel = _slide_vel.move_toward(Vector3.ZERO, k * dt)
	velocity = _slide_vel
	move_and_slide()


# ------------------------------------------------------------------ visuals

func _update_visual(dt: float) -> void:
	visual.rotation.y = facing
	_anim.update(dt, {
		"state": state, "speed": ground_speed() if state == State.FREE else 0.0, "max_speed": MAX_SPEED,
		"carrying": carrying != null, "work": work, "state_time": state_time})
	_tilt.rotation.x = -deg_to_rad(90.0) * _anim.fall
	if state != State.ENTERING and state != State.EXITING:
		visual.position.y = _anim.bob - 0.2 * _anim.fall
		var sq := _anim.squash
		visual.scale = Vector3(1.0 + sq * 0.5, 1.0 - sq, 1.0 + sq * 0.5)
	var dizzy := state == State.FALLEN or (state == State.GETTING_UP and state_time < 0.3)
	var head: Node3D = _anim.nodes["head"]
	for i in _stars.size():
		var s := _stars[i]
		s.visible = dizzy
		if dizzy:
			var ang := _anim.t * 4.0 + TAU * float(i) / _stars.size()
			var c := head.global_position + Vector3(0, 0.5, 0)
			s.global_position = c + Vector3(cos(ang) * 0.38, 0.06 * sin(ang * 2.0), sin(ang) * 0.32)
			s.rotation = Vector3(-0.6, sin(ang) * 0.5, _anim.t * 3.0 + float(i))
	var oil_work := state == State.WORKING and work == "oil"
	_wrench.visible = oil_work
	if oil_work:
		var hand: Node3D = _anim.nodes["arm_lower_r"]
		_wrench.global_transform = hand.global_transform * Transform3D(Basis.from_euler(Vector3(0.0, 0.0, -PI * 0.5 + sin(_anim.t * 14.0) * 0.6)) * Basis.from_scale(Vector3.ONE * 0.5), Vector3(-0.03, -0.42, 0.06))
	_ring.visible = visual.visible and state != State.FALLEN
