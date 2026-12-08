class_name MissionMap
extends Node3D
## The mission map: the little yellow company car drives along the island road
## between destinations. Left/right drives to the previous/next destination,
## up/down picks the vehicle class, Use starts the job. Either player's
## controller (or keyboard half) can navigate.

signal start_job(dest: DestinationDef, cls: VehicleClassDef)

const MAX_SPEED := 15.0
const ACCEL := 11.0
const DECEL := 9.0
const CAM_OFFSET := Vector3(0, 30.0, 25.0)
const CAM_INTRO := Vector3(0, 62.0, 52.0)
const STICK := 0.55
const REPEAT := 0.32

## When false (headless tests), no camera, HUD or music.
@export var build_views := true

var progress: Progress
var nav: MapNavigator
var world: MapWorld
var car: CompanyCar
var camera: Camera3D
var hud: MapHud
var music: AudioStreamPlayer
var inputs: Array[PlayerInput] = []
## Keyboard-only Test Mode (set by the app): Tab / Shift+Tab cycle the
## vehicle class; Enter (player 2's "use") already starts the job.
var keyboard_test := false
var assigner: DeviceAssigner
## The round we just came back from (for the results banner), may be null.
var arrival: RoundContext = null

var car_offset := 0.0
var target_offset := 0.0
var car_speed := 0.0
var lane_side := 1.0
var leaving := false
var time := 0.0
var message := ""
var message_t := 0.0
var _leave_t := 0.0
var _facing := 1.0
var _focus := Vector3.ZERO
var _intro := 1.0
var _hold := Vector2i.ZERO
var _hold_t := 0.0
var _signs := {}             # dest id -> {"root", "name", "status", "stars"}
var _star_on: Material
var _star_off: Material
var _wiggle := {}            # dest id -> seconds left


func setup(p: Progress, start_dest := "", start_class := "", came_from: RoundContext = null) -> void:
	progress = p
	nav = MapNavigator.new(p, start_dest, start_class)
	arrival = came_from


func _ready() -> void:
	if progress == null:
		var cfg := load("res://config/progression.tres") as ProgressionConfig
		setup(Progress.new(cfg))
	world = MapWorld.new()
	world.name = "World"
	add_child(world)
	world.build(progress.config.destinations)
	car_offset = world.stop_offsets[nav.dest_index]
	target_offset = car_offset
	car = CompanyCar.new()
	car.name = "CompanyCar"
	car.engine_enabled = build_views
	add_child(car)
	_place_car(0.0, true)
	_build_signs()
	inputs = [PlayerInput.new(0, PlayerInput.Keys.WASD), PlayerInput.new(1, PlayerInput.Keys.ARROWS)]
	assigner = DeviceAssigner.new(inputs)
	assigner.assign_all(Input.get_connected_joypads())
	Input.joy_connection_changed.connect(_on_joy_changed)
	if arrival:
		_intro = 0.0
		_announce_arrival()
	if build_views:
		camera = Camera3D.new()
		camera.name = "Camera"
		camera.fov = 34.0
		camera.far = 400.0
		add_child(camera)
		camera.current = true
		_focus = car.global_position
		_update_camera(0.0)
		var layer := CanvasLayer.new()
		layer.name = "HudLayer"
		add_child(layer)
		hud = MapHud.new()
		hud.setup(self)
		layer.add_child(hud)
		music = AudioStreamPlayer.new()
		music.name = "Music"
		var s := AssetResolver.shared().get_audio("music_map")
		if s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = true
		music.stream = s
		music.volume_db = -30.0
		add_child(music)
		if s:
			music.play()
		car.start_engine()


func _on_joy_changed(device: int, connected: bool) -> void:
	if connected:
		assigner.connect_device(device)
	else:
		assigner.disconnect_device(device)


func _exit_tree() -> void:
	if Input.joy_connection_changed.is_connected(_on_joy_changed):
		Input.joy_connection_changed.disconnect(_on_joy_changed)


# ------------------------------------------------------------------ per frame

func _process(dt: float) -> void:
	time += dt
	message_t = maxf(0.0, message_t - dt)
	for k in _wiggle.keys():
		_wiggle[k] = maxf(0.0, _wiggle[k] - dt)
	_read_input(dt)
	_travel(dt)
	_update_signs()
	if music and music.playing:
		music.volume_db = move_toward(music.volume_db, -9.0 if not leaving else -40.0, dt * (18.0 if not leaving else 30.0))
	if camera:
		_update_camera(dt)
	if leaving:
		_leave_t += dt
		if _leave_t > 1.1 and _leave_t - dt <= 1.1:
			start_job.emit(nav.destination(), nav.vehicle_class())


func arrived() -> bool:
	return absf(target_offset - car_offset) < 0.05 and absf(car_speed) < 0.1


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if not keyboard_test or leaving or k == null or not k.pressed:
		return
	if k.physical_keycode == KEY_TAB or k.keycode == KEY_TAB:
		press_class(-1 if k.shift_pressed else 1)
		get_viewport().set_input_as_handled()


func _read_input(dt: float) -> void:
	if leaving:
		for inp in inputs:
			inp.poll()
		return
	var move := Vector2.ZERO
	var use := false
	for inp in inputs:
		var f := inp.poll()
		if f.move.length() > move.length():
			move = f.move
		use = use or f.interact_pressed
	var dir := Vector2i(int(signf(move.x)) if absf(move.x) > STICK else 0, int(signf(move.y)) if absf(move.y) > STICK else 0)
	if absf(move.x) > absf(move.y):
		dir.y = 0
	else:
		dir.x = 0
	var fire := false
	if dir != _hold:
		_hold = dir
		_hold_t = REPEAT * 1.4
		fire = dir != Vector2i.ZERO
	elif dir != Vector2i.ZERO:
		_hold_t -= dt
		if _hold_t <= 0.0:
			_hold_t = REPEAT
			fire = true
	if fire:
		if dir.x != 0:
			press_destination(dir.x)
		elif dir.y != 0:
			press_class(dir.y)
	if use:
		press_start()


## Drive to the neighbouring destination (dir -1 / +1).
func press_destination(dir: int) -> void:
	var r := nav.step_destination(dir)
	if r["moved"]:
		target_offset = world.stop_offsets[nav.dest_index]
		car.bump(0.6)
	elif r["locked"] != null:
		var d: DestinationDef = r["locked"]
		_wiggle[d.id] = 0.6
		car.bump(1.2)
		say("%s opens at %d stars" % [d.display_name, progress.config.destination_requirement(d.id)])


func press_class(dir: int) -> void:
	nav.step_class(dir)
	if hud:
		hud.class_pop = 1.0


func press_start() -> void:
	if leaving:
		return
	if not arrived():
		say("Still driving!")
		return
	var problem := nav.start_problem()
	if problem != "":
		say("%s: %s" % [nav.vehicle_class().display_name, problem])
		car.bump(1.0)
		return
	leaving = true
	_leave_t = 0.0
	car.rev()
	say("Off to work!")


func say(text: String, seconds := 2.4) -> void:
	message = text
	message_t = seconds


func _travel(dt: float) -> void:
	var dist := target_offset - car_offset
	var want := 0.0
	if absf(dist) > 0.01:
		want = signf(dist) * minf(MAX_SPEED, sqrt(2.0 * DECEL * absf(dist)))
	var rate := ACCEL if absf(want) > absf(car_speed) else DECEL * 1.6
	car_speed = move_toward(car_speed, want, rate * dt)
	var before := car_offset
	car_offset += car_speed * dt
	if signf(target_offset - car_offset) != signf(target_offset - before) and absf(dist) > 0.0:
		car_offset = target_offset
		car_speed = 0.0
	if absf(car_speed) > 0.3:
		_facing = signf(car_speed)
	_place_car(dt, false)


func _place_car(dt: float, snap: bool) -> void:
	var k := 1.0 if snap else 1.0 - exp(-dt * 3.0)
	lane_side = lerpf(lane_side, _facing, k)
	var p := world.lane_point(car_offset, lane_side)
	car.global_position = p
	var t := world.road_tangent(car_offset) * _facing
	var yaw := atan2(t.x, t.z)
	car.rotation.y = yaw if snap else lerp_angle(car.rotation.y, yaw, 1.0 - exp(-dt * 7.0))


func _update_camera(dt: float) -> void:
	var target := car.global_position + Vector3(0, 0, 1.0) + world.road_tangent(car_offset) * _facing * clampf(car_speed * 0.15, -2.0, 2.0)
	_focus = _focus.lerp(target, 1.0 - exp(-dt * 3.5)) if dt > 0.0 else target
	_intro = maxf(0.0, _intro - dt * 0.55)
	var e := _intro * _intro * (3.0 - 2.0 * _intro)
	var off := CAM_OFFSET.lerp(CAM_INTRO, e)
	camera.look_at_from_position(_focus + off, _focus)


# ------------------------------------------------------------------ signs

func _build_signs() -> void:
	_star_on = null
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 1.0
	var off := StandardMaterial3D.new()
	off.albedo_color = Color(0.55, 0.55, 0.6, 0.55)
	off.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	off.roughness = 0.6
	_star_off = off
	for i in progress.config.destinations.size():
		var d := progress.config.destinations[i]
		var root := Node3D.new()
		root.name = "Sign_" + d.id
		root.position = _sign_base(i)
		add_child(root)
		var name_l := _label(d.display_name, 150, Color(1, 1, 1), font)
		root.add_child(name_l)
		var status := _label("", 96, Color(1, 0.9, 0.5), font)
		status.position = Vector3(0, -1.25, 0)
		root.add_child(status)
		var stars: Array[Node3D] = []
		for s in 3:
			var st := world.model("prop_star", Transform3D(Basis(), Vector3.ZERO), 5.0)
			if st == null:
				continue
			world.remove_child(st)
			root.add_child(st)
			st.position = Vector3((s - 1) * 1.6, 1.3, 0)
			stars.append(st)
		_signs[d.id] = {"root": root, "name": name_l, "status": status, "stars": stars}


## Above the building's front edge, so the sign stays near the road.
func _sign_base(i: int) -> Vector3:
	var xf := world.building_xforms[i]
	return xf.origin + xf.basis.z * 2.5 + Vector3(0, 5.6, 0)


func _label(text: String, size: int, col: Color, font: Font) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = font
	l.font_size = size
	l.pixel_size = 0.0095
	l.modulate = col
	l.outline_size = 34
	l.outline_modulate = Color(0.16, 0.13, 0.2)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = false
	l.double_sided = true
	return l


func _update_signs() -> void:
	var cls := nav.vehicle_class()
	for i in progress.config.destinations.size():
		var d := progress.config.destinations[i]
		var s: Dictionary = _signs[d.id]
		var root: Node3D = s["root"]
		var status: Label3D = s["status"]
		var unlocked := progress.is_destination_unlocked(d.id)
		var w: float = _wiggle.get(d.id, 0.0)
		var selected := i == nav.dest_index
		root.position = _sign_base(i) + Vector3(sin(w * 40.0) * w * 0.6, sin(time * 3.0) * 0.25 + 0.4 if selected else 0.0, 0)
		(s["name"] as Label3D).modulate = Color(1, 1, 1) if unlocked else Color(0.75, 0.75, 0.8)
		var best := progress.best_stars(d.id, cls.id)
		if not unlocked:
			status.text = "LOCKED - %d stars to open" % progress.config.destination_requirement(d.id)
			status.modulate = Color(1.0, 0.55, 0.5)
		elif progress.has_played(d.id, cls.id):
			status.text = "Best %d pts" % progress.best_score(d.id, cls.id)
			status.modulate = Color(1.0, 0.9, 0.5)
		else:
			status.text = "New job!" if cls.is_available() else ""
			status.modulate = Color(0.6, 1.0, 0.7)
		var stars: Array = s["stars"]
		for k in stars.size():
			var st: Node3D = stars[k]
			st.visible = unlocked
			var on := k < best
			for mi in st.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).material_override = null if on else _star_off
			st.rotation.y = sin(time * 1.5 + k) * 0.3 if on else 0.0


# ------------------------------------------------------------------ results from a round

func _announce_arrival() -> void:
	var r := arrival.result
	if r.is_empty():
		return
	var parts := []
	if int(r.get("stars_gained", 0)) > 0:
		parts.append("+%d stars!" % int(r["stars_gained"]))
	elif r.get("new_best", false):
		parts.append("New best score!")
	for item in r.get("unlocked", []):
		var id: String = String(item).substr(2)
		if String(item).begins_with("d:"):
			parts.append("%s is open!" % progress.config.destination(id).display_name)
		else:
			parts.append("%s unlocked!" % progress.config.vehicle_class(id).display_name)
	if not parts.is_empty():
		say("  ".join(parts), 6.0)
