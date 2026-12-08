class_name LooseNutsGame
extends Node
## "The Oil Change": two-player couch co-op round.  Builds the garage, the two
## mechanics and the split-screen views, and runs the round rules: customer
## arrivals, the service steps, deliveries, scoring and restart.

enum Phase { PLAYING, ENDED }

const CONFIG_PATH := "res://config/round_config.tres"
const CAM_HEIGHT := 12.6
const CAM_BACK := 8.4
const CAM_FOV := 38.0
const FOCUS_MIN := Vector2(-11.5, -3.6)
const FOCUS_MAX := Vector2(11.5, 1.0)

signal round_reset
signal round_ended
signal car_delivered(car: Vehicle, points: int)
## Results screen: a player chose to go back to the mission map (only with a context).
signal exit_requested

@export var config: RoundConfig
## When false (headless tests), no split-screen viewports or UI are built.
@export var build_views := true
## Set by the mission map: destination, vehicle class and its car models.
## Without one, the round is the original standalone first playable.
var context: RoundContext = null

var round: RoundState
var queue: CustomerQueue
var rng := RandomNumberGenerator.new()
var phase := Phase.PLAYING
var world: Node3D
var level: GarageLevel
var lift: Lift
var scanner: Scanner
var spills: OilSpills
var gate: ExitGate
var fx: Fx
var mechanics: Array[Mechanic] = []
var inputs: Array[PlayerInput] = []
var assigner: DeviceAssigner
var cars: Array[Vehicle] = []
var cameras: Array[Camera3D] = []
var overlays: Array[Control] = []
var hud: Control
var since_accident := 0.0
var end_time := 0.0
var refused := {}                 # Mechanic -> seconds of "nope" feedback
var _focus: Array[Vector3] = []
var _spawned := 0
var _exiting := false
## Keyboard-only Test Mode (set by the app): on the map results screen,
## Tab / Shift+Tab move the focus between the two choices and any "use"
## press (E, F, Enter, A) activates the focused one.
var keyboard_test := false
## 0 = back to map (default, as before), 1 = play again.
var result_focus := 0


func _ready() -> void:
	if config == null:
		config = load(CONFIG_PATH) as RoundConfig
	round = RoundState.new(config)
	queue = CustomerQueue.new(config)
	world = Node3D.new()
	world.name = "World"
	add_child(world)
	level = GarageLevel.new()
	level.name = "Level"
	world.add_child(level)
	lift = Lift.new()
	lift.name = "Lift"
	lift.position = Layout.LIFT_CENTER
	lift.travel_time = config.lift_travel_time
	world.add_child(lift)
	scanner = Scanner.new()
	scanner.name = "Scanner"
	world.add_child(scanner)
	spills = OilSpills.new()
	spills.name = "Spills"
	world.add_child(spills)
	gate = ExitGate.new()
	gate.name = "ExitGate"
	gate.position = Vector3(Layout.GATE_X, 0.0, Layout.DOOR_Z.y + 0.15)
	world.add_child(gate)
	fx = Fx.new()
	fx.name = "Fx"
	world.add_child(fx)
	inputs = [PlayerInput.new(0, PlayerInput.Keys.WASD), PlayerInput.new(1, PlayerInput.Keys.ARROWS)]
	assigner = DeviceAssigner.new(inputs)
	assigner.assign_all(Input.get_connected_joypads())
	Input.joy_connection_changed.connect(_on_joy_changed)
	for i in 2:
		var m := Mechanic.new()
		m.setup(i, inputs[i], self)
		world.add_child(m)
		mechanics.append(m)
		_focus.append(Layout.MECH_SPAWNS[i])
	if build_views:
		_build_views()
	reset_round()


func _on_joy_changed(device: int, connected: bool) -> void:
	if connected:
		assigner.connect_device(device)
	else:
		assigner.disconnect_device(device)


# ------------------------------------------------------------------ split screen

func _build_views() -> void:
	var screen := HBoxContainer.new()
	screen.name = "Screen"
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_theme_constant_override("separation", 0)
	add_child(screen)
	for i in 2:
		if i == 1:
			var div := ColorRect.new()
			div.color = Color(0.1, 0.09, 0.12)
			div.custom_minimum_size = Vector2(6, 0)
			screen.add_child(div)
		var svc := SubViewportContainer.new()
		svc.name = "View%d" % (i + 1)
		svc.stretch = true
		svc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		svc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		screen.add_child(svc)
		var sv := SubViewport.new()
		sv.name = "Viewport"
		sv.msaa_3d = Viewport.MSAA_2X
		sv.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		sv.positional_shadow_atlas_size = 2048
		sv.audio_listener_enable_3d = false
		svc.add_child(sv)
		var cam := Camera3D.new()
		cam.name = "Camera"
		cam.fov = CAM_FOV
		cam.far = 120.0
		sv.add_child(cam)
		cam.current = true
		cameras.append(cam)
		var ov := WorldOverlay.new()
		ov.setup(self, i, cam)
		sv.add_child(ov)
		overlays.append(ov)
	var layer := CanvasLayer.new()
	layer.name = "HudLayer"
	add_child(layer)
	hud = Hud.new()
	hud.setup(self)
	layer.add_child(hud)
	_update_cameras(1.0)


func _update_cameras(dt: float) -> void:
	for i in cameras.size():
		var m := mechanics[i]
		var target := m.global_position
		if m.car:
			target = m.car.global_position + m.car.forward() * clampf(m.car.speed * 0.25, -1.0, 1.5)
		target.x = clampf(target.x, FOCUS_MIN.x, FOCUS_MAX.x)
		target.z = clampf(target.z, FOCUS_MIN.y, FOCUS_MAX.y)
		target.y = 0.0
		_focus[i] = _focus[i].lerp(target, 1.0 - exp(-dt * 5.0))
		var f := _focus[i]
		cameras[i].look_at_from_position(f + Vector3(0.0, CAM_HEIGHT, CAM_BACK), f + Vector3(0, 0.4, -0.3))


# ------------------------------------------------------------------ round flow

func reset_round() -> void:
	for c in cars:
		c.queue_free()
	cars.clear()
	spills.clear()
	fx.clear()
	lift.reset()
	gate.reset()
	scanner.reset()
	for i in mechanics.size():
		mechanics[i].reset(Layout.MECH_SPAWNS[i])
		_focus[i] = Layout.MECH_SPAWNS[i]
	result_focus = 0
	queue.reset()
	refused.clear()
	if config.rng_seed != 0:
		rng.seed = config.rng_seed
	else:
		rng.randomize()
	_spawned = 0
	since_accident = 0.0
	round.start()
	phase = Phase.PLAYING
	round_reset.emit()


func _end_round() -> void:
	phase = Phase.ENDED
	end_time = 0.0
	for m in mechanics:
		m.frozen = true
	round_ended.emit()


func _physics_process(dt: float) -> void:
	for m in refused.keys():
		refused[m] = maxf(0.0, refused[m] - dt)
	if phase == Phase.PLAYING:
		if round.tick(dt):
			_end_round()
		else:
			since_accident += dt
			_update_queue(dt)
			_check_deliveries()
			_check_gate()
	else:
		end_time += dt
		if end_time > 1.2 and not _exiting:
			for inp in inputs:
				if context:
					if inp.frame.interact_pressed:
						if keyboard_test and result_focus == 1:
							reset_round()
						else:
							leave_to_map()
						break
					if inp.frame.pickup_pressed:
						reset_round()
						break
				elif inp.frame.confirm_pressed:
					reset_round()
					break
	gate.update_gate(cars, dt)
	_cleanup_cars()
	if level.accident_label:
		level.accident_label.text = str(int(since_accident))


## Ask the app to return to the mission map (once).
func leave_to_map() -> void:
	if _exiting:
		return
	_exiting = true
	exit_requested.emit()


func is_leaving() -> bool:
	return _exiting


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if not keyboard_test or context == null or phase != Phase.ENDED or k == null or not k.pressed:
		return
	if k.physical_keycode == KEY_TAB or k.keycode == KEY_TAB:
		result_focus = 1 - result_focus
		get_viewport().set_input_as_handled()


func _process(dt: float) -> void:
	if not cameras.is_empty():
		_update_cameras(dt)


# ------------------------------------------------------------------ customers

func _update_queue(dt: float) -> void:
	var spawn_clear := true
	for c in cars:
		if c.global_position.x < Layout.SPAWN_X + 5.0:
			spawn_clear = false
	var id := queue.update(dt, spawn_clear)
	if id > 0:
		_spawn_car(id)
	var intake_clear := true
	for c in cars:
		if c.mode != Vehicle.Mode.LEAVING and c.overlaps_rect(Layout.INTAKE_ZONE):
			intake_clear = false
	var admitted := queue.try_admit(intake_clear)
	if admitted > 0:
		var v := car_by_id(admitted)
		if v:
			v.auto_target_x = Layout.INTAKE_STOP_X
			v.arrived = false          # it had arrived at its queue slot, not at intake
	# outside queue: each car keeps to its slot and behind the car ahead
	var ahead: Vehicle = car_by_id(queue.intake_id) if queue.intake_id > 0 else null
	for i in queue.waiting.size():
		var v := car_by_id(queue.waiting[i])
		if v == null:
			continue
		var tx: float = Layout.QUEUE_SLOTS[mini(i, Layout.QUEUE_SLOTS.size() - 1)]
		if ahead and ahead.mode == Vehicle.Mode.AUTOPILOT:
			tx = minf(tx, ahead.global_position.x - (ahead.length + v.length) * 0.5 - 0.8)
		v.auto_target_x = tx
		ahead = v
	# the intake car stops half inside and waits for a mechanic
	if queue.intake_id > 0:
		var iv := car_by_id(queue.intake_id)
		if iv and iv.mode == Vehicle.Mode.AUTOPILOT and iv.arrived and absf(iv.global_position.x - Layout.INTAKE_STOP_X) < 0.2:
			iv.set_mode(Vehicle.Mode.PARKED)
			iv.bump(1.5)
			fx.popup("Beep beep!", iv.global_position + Vector3(0, 2.4, 0), Color(1, 0.95, 0.6))


func _spawn_car(id: int) -> Vehicle:
	var v := Vehicle.new()
	var kinds: Array = Array(context.car_kinds) if context and not context.car_kinds.is_empty() else ["bubble", "coupe"]
	var kind: String = kinds[rng.randi() % kinds.size()]
	var brand := BrandCatalog.pick_for_kind(kind, rng, context.class_id if context else "")
	var paints: Array = Vehicle.PAINTS[kind]
	var paint: Color = paints[(_spawned * 2 + rng.randi() % 2) % paints.size()]
	_spawned += 1
	v.name = "Car%d" % id
	v.setup(kind, paint, ServiceJob.new(id), brand)
	v.fx = fx
	world.add_child(v)
	v.global_position = Vector3(Layout.SPAWN_X, 0.0, Layout.LANE_Z)
	v.auto_target_x = Layout.QUEUE_SLOTS[mini(queue.slot_of(id), Layout.QUEUE_SLOTS.size() - 1)]
	cars.append(v)
	return v


func car_by_id(id: int) -> Vehicle:
	for c in cars:
		if c.job.id == id:
			return c
	return null


func _cleanup_cars() -> void:
	var i := 0
	while i < cars.size():
		var c := cars[i]
		if c.mode == Vehicle.Mode.LEAVING and c.global_position.x > Layout.DESPAWN_X:
			cars.remove_at(i)
			c.queue_free()
			continue
		i += 1


# ------------------------------------------------------------------ service events

func on_car_entered(_m: Mechanic, v: Vehicle) -> void:
	v.job.collected = true
	queue.notify_collected(v.job.id)
	lift.release(v)


func on_diagnosed(_m: Mechanic, v: Vehicle) -> void:
	fx.stars(v.global_position + Vector3(0, 1.8, 0), 6)
	fx.popup("Needs an oil change!", v.global_position + Vector3(0, 2.8, 0), Color(1.0, 0.85, 0.3))
	v.bump(1.6)


func on_oil_changed(_m: Mechanic, v: Vehicle) -> void:
	fx.stars(v.global_position + Vector3(0, 0.5, 0), 8)
	fx.popup("Fresh oil!", v.global_position + Vector3(0, 0.9, 1.2), Color(0.5, 1.0, 0.6))
	if spills.spills.size() < config.max_spills and rng.randf() < config.spill_chance:
		var p := OilSpills.pick_position(rng, lift.global_position)
		spills.add_spill(p, rng)
		fx.splash(p)
		fx.popup("Oops! Spill!", p + Vector3(0, 1.2, 0), Color(1.0, 0.55, 0.3))


func on_slipped(m: Mechanic) -> void:
	since_accident = 0.0
	fx.popup(["Whoa!", "Wheee!", "Oof!", "Yikes!"][m.accident_count % 4], m.global_position + Vector3(0, 2.2, 0), Color(1, 1, 1))


func on_refused(m: Mechanic, _action: Dictionary) -> void:
	refused[m] = 0.45


func _check_deliveries() -> void:
	for v in cars:
		if v.mode == Vehicle.Mode.DRIVEN and v.global_position.x > Layout.DELIVER_X and v.job.is_complete():
			deliver(v)


func deliver(v: Vehicle) -> void:
	var points := round.award_delivery(v.job)
	var m := v.driver as Mechanic
	v.driver = null
	v.set_mode(Vehicle.Mode.LEAVING)
	v.auto_target_x = Layout.DESPAWN_X
	if m:
		var spot := Vector3(Layout.X1 - 1.4, 0.0, clampf(v.global_position.z + 2.0, Layout.Z_BACK + 0.8, Layout.Z_FRONT - 0.8))
		m.eject_celebrate(_free_spot_near(spot))
	fx.confetti(v.global_position + Vector3(0, 1.6, 0))
	if points > 0:
		fx.popup("+%d" % points, v.global_position + Vector3(0, 2.6, 0), Color(1.0, 0.86, 0.2))
	car_delivered.emit(v, points)


func _check_gate() -> void:
	for v in cars:
		if v.mode == Vehicle.Mode.DRIVEN and not v.job.is_complete() and v.global_position.x + v.length * 0.5 > Layout.GATE_X - 0.6:
			if v.reject_time <= 0.0:
				gate.reject()
				fx.popup("Not finished!", v.global_position + Vector3(0, 2.4, 0), Color(1.0, 0.4, 0.35))
			v.reject_time = 0.9


# ------------------------------------------------------------------ placement helpers

## Where a mechanic stepping out of `v` should land: beside the driver's door if
## free, otherwise the passenger side, behind or in front.
func find_exit_spot(v: Vehicle) -> Vector3:
	var c := v.global_position
	var cands := [
		c - v.right() * (v.width * 0.5 + 0.6),
		c + v.right() * (v.width * 0.5 + 0.6),
		c - v.forward() * (v.length * 0.5 + 0.6),
		c + v.forward() * (v.length * 0.5 + 0.6),
		c - v.right() * (v.width * 0.5 + 0.6) + v.forward() * 1.0,
		c + v.right() * (v.width * 0.5 + 0.6) + v.forward() * 1.0,
	]
	for p in cands:
		if spot_free(p, v):
			return Vector3(p.x, 0.0, p.z)
	return _free_spot_near(cands[0])


func spot_free(p: Vector3, ignore: Object = null) -> bool:
	if not Layout.inside_garage(p, 0.45):
		return false
	var space := world.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.4
	q.shape = cap
	q.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, 0.8, p.z))
	q.collision_mask = Layout.L_WORLD | Layout.L_CAR | Layout.L_MECH
	if ignore is CollisionObject3D:
		q.exclude = [(ignore as CollisionObject3D).get_rid()]
	return space.intersect_shape(q, 1).is_empty()


func _free_spot_near(p: Vector3) -> Vector3:
	p.x = clampf(p.x, Layout.X0 + 0.6, Layout.X1 - 0.6)
	p.z = clampf(p.z, Layout.Z_BACK + 0.6, Layout.Z_FRONT - 0.6)
	if spot_free(p):
		return p
	for r in [0.8, 1.4, 2.0, 2.8]:
		for k in 8:
			var a := TAU * k / 8.0
			var q: Vector3 = p + Vector3(cos(a), 0, sin(a)) * r
			if spot_free(q):
				return q
	return p
