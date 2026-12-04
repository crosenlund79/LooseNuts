class_name GarageVignette
extends Node
## Staged (non-interactive) animation for the V001 diorama.
## Every pose is a pure function of time, so any frame can be reproduced:
## set `time_override` >= 0 to freeze the vignette at that moment.

var time_override := -1.0
var t := 0.0
var a := {}

# arriving car
const CAR_START_Z := -11.0
const CAR_END_Z := -2.9
const CAR_ARRIVE := 10.0
# fetching mechanic patrol
const PATH_A := Vector3(-0.55, 0, 0.45)
const PATH_B := Vector3(-4.3, 0, 0.55)
const WALK := 3.9
const RUMMAGE := 1.4
const TURN := 0.35
const AT_LIFT := 1.0
const CYCLE := WALK + RUMMAGE + TURN + WALK + AT_LIFT + TURN

var steam: Array[Node3D] = []
var exhaust: Array[Node3D] = []
var drops: Array[Node3D] = []
var hubcap: Node3D
var foliage: Array[Node3D] = []


func setup(actors: Dictionary) -> void:
	a = actors
	var root := get_parent()
	var puff_scene: PackedScene = load("res://assets/models/prop_puff.glb")
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color(0.62, 0.62, 0.66)
	grey.roughness = 1.0
	grey.rim_enabled = true
	grey.rim = 0.5
	for i in 10:
		var p: Node3D = puff_scene.instantiate()
		root.add_child(p)
		GarageMaterials.dress(p)
		steam.append(p)
	for i in 5:
		var p: Node3D = puff_scene.instantiate()
		root.add_child(p)
		for mi in p.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = grey
		exhaust.append(p)
	var drop_mesh := SphereMesh.new()
	drop_mesh.radius = 0.035
	drop_mesh.height = 0.09
	var oil := load("res://assets/shaders/oil.gdshader") as Shader
	var om := ShaderMaterial.new()
	om.shader = oil
	for i in 2:
		var d := MeshInstance3D.new()
		d.mesh = drop_mesh
		d.material_override = om
		root.add_child(d)
		drops.append(d)
	hubcap = root.find_child("prop_hubcap*", true, false)
	for n in root.get_children():
		if n.name.begins_with("prop_tree") or n.name.begins_with("prop_bush"):
			foliage.append(n)
	_apply()


func _process(delta: float) -> void:
	t = time_override if time_override >= 0.0 else t + delta
	_apply()


func _apply() -> void:
	_car_arrival()
	_steam()
	_mechanic_fetch()
	_mechanic_dazed()
	_drip()
	_ambient()

# ------------------------------------------------------------------ car 1

func _ease_out(x: float) -> float:
	x = clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - x, 3.0)


func _car_z(time: float) -> float:
	return lerpf(CAR_START_Z, CAR_END_Z, _ease_out(time / CAR_ARRIVE))


func _car_arrival() -> void:
	var car: Node3D = a["bubble"]
	var z := _car_z(t)
	car.position.z = z
	var speed := (_car_z(t + 0.05) - z) / 0.05
	var dist := z - CAR_START_Z
	var body: Node3D = car.find_child("body", true, false)
	# springy body: bounce while driving, a sick shudder + cough when idling
	var moving := clampf(speed / 1.5, 0.0, 1.0)
	var cough := pow(maxf(0.0, sin(t * 2.1)), 12.0)
	body.position.y = 0.34 + sin(t * 9.0) * 0.012 * moving + sin(t * 31.0) * 0.004 + cough * 0.035
	body.rotation_degrees.x = -moving * 2.0 + sin(t * 7.0) * 0.6 * moving - cough * 2.5
	body.rotation_degrees.z = sin(t * 5.3) * 0.8
	var sc := 1.0 + cough * 0.04
	body.scale = Vector3(1.0 / sqrt(sc), sc, 1.0 / sqrt(sc))
	for wn in ["wheel_fl", "wheel_fr", "wheel_rl", "wheel_rr"]:
		var w: Node3D = car.find_child(wn, true, false)
		w.rotation.x = dist / 0.34


func _steam() -> void:
	var car: Node3D = a["bubble"]
	var interval := 0.32
	var life := 2.4
	for i in steam.size():
		var p := steam[i]
		# puff k is the most recent puff whose index ≡ i (mod pool size)
		var n := steam.size()
		var k := int(floor((t / interval - i) / n)) * n + i
		var age := t - float(k) * interval
		if k < 0 or age > life:
			p.visible = false
			continue
		p.visible = true
		var u := age / life
		var rnd := sin(float(k) * 12.9898) * 43758.5453
		rnd = rnd - floor(rnd)
		var base := car.position + Vector3(-0.08 + rnd * 0.16, 1.02, 1.0)
		p.position = base + Vector3((rnd - 0.5) * 0.7 * u, u * 2.3, 0.4 * u)
		var s := sin(clampf(u, 0.0, 1.0) * PI) * (0.36 + rnd * 0.22) + 0.03
		p.scale = Vector3.ONE * s
		p.rotation.y = rnd * TAU + age
	for i in exhaust.size():
		var p := exhaust[i]
		var n2 := exhaust.size()
		var interval2 := 0.6
		var k2 := int(floor((t / interval2 - i) / n2)) * n2 + i
		var age2 := t - float(k2) * interval2
		var life2 := 2.0
		if k2 < 0 or age2 > life2:
			p.visible = false
			continue
		p.visible = true
		var u2 := age2 / life2
		p.position = car.position + Vector3(-0.42, 0.33 + u2 * 0.6, -1.45 - u2 * 0.6)
		p.scale = Vector3.ONE * sin(u2 * PI) * 0.3

# ------------------------------------------------------------------ mechanic A

func _mechanic_fetch() -> void:
	var m: Node3D = a["mech_a"]
	var held: Node3D = a["held_wrench"]
	var c := fmod(t + CYCLE - 2.2, CYCLE)
	var walking := false
	var pos := PATH_A
	var yaw := -90.0
	var dist := 0.0
	var carrying := false
	var rummage := 0.0
	var seg := c
	if seg < WALK:
		var u := seg / WALK
		pos = PATH_A.lerp(PATH_B, u)
		dist = PATH_A.distance_to(PATH_B) * u
		walking = true
	else:
		seg -= WALK
		if seg < RUMMAGE:
			pos = PATH_B
			rummage = seg / RUMMAGE
		else:
			seg -= RUMMAGE
			if seg < TURN:
				pos = PATH_B
				yaw = lerpf(-90.0, 90.0, smoothstep(0.0, 1.0, seg / TURN))
				carrying = true
			else:
				seg -= TURN
				carrying = true
				yaw = 90.0
				if seg < WALK:
					var u2 := seg / WALK
					pos = PATH_B.lerp(PATH_A, u2)
					dist = PATH_A.distance_to(PATH_B) * u2
					walking = true
				else:
					seg -= WALK
					pos = PATH_A
					if seg < AT_LIFT:
						pass
					else:
						seg -= AT_LIFT
						yaw = lerpf(90.0, 270.0, smoothstep(0.0, 1.0, seg / TURN))
						carrying = false
	var phase := dist / 0.72 * PI
	var sw := sin(phase)
	var bob := absf(cos(phase))
	m.position = pos + Vector3(0, bob * 0.08 if walking else 0.0, 0)
	m.rotation_degrees.y = yaw
	var P := {}
	if walking:
		P["hips"] = Vector3(14.0 + bob * 3.0, 0, sw * 5.0)
		P["head"] = Vector3(-10.0 + bob * 3.0, sw * -4.0, sw * -3.0)
		P["leg_l"] = Vector3(-sw * 42.0, 0, 3.0)
		P["leg_r"] = Vector3(sw * 42.0, 0, -3.0)
		P["foot_l"] = Vector3(maxf(0.0, sw) * 25.0 - 10.0, 0, 0)
		P["foot_r"] = Vector3(maxf(0.0, -sw) * 25.0 - 10.0, 0, 0)
		P["arm_upper_l"] = Vector3(sw * 55.0, 0, 14.0)
		P["arm_lower_l"] = Vector3(-55.0 - sw * 15.0, 0, 0)
		if carrying:
			P["arm_upper_r"] = Vector3(-165.0 + sw * 6.0, 0, -12.0)
			P["arm_lower_r"] = Vector3(-15.0, 0, 0)
		else:
			P["arm_upper_r"] = Vector3(-sw * 55.0, 0, -14.0)
			P["arm_lower_r"] = Vector3(-55.0 + sw * 15.0, 0, 0)
	elif rummage > 0.0:
		var r := sin(rummage * TAU * 2.0)
		P["hips"] = Vector3(32.0, 0, r * 4.0)
		P["head"] = Vector3(8.0, r * 10.0, 0)
		P["leg_l"] = Vector3(-24.0, 0, 6.0)
		P["leg_r"] = Vector3(-24.0, 0, -6.0)
		P["foot_l"] = Vector3(-8.0, 0, 0)
		P["foot_r"] = Vector3(-8.0, 0, 0)
		P["arm_upper_l"] = Vector3(-75.0 + r * 15.0, 0, 8.0)
		P["arm_lower_l"] = Vector3(-30.0, 0, 0)
		P["arm_upper_r"] = Vector3(-75.0 - r * 15.0, 0, -8.0)
		P["arm_lower_r"] = Vector3(-30.0, 0, 0)
	else:
		# triumphant spanner-raise at the lift
		var w := sin(t * 10.0)
		P["hips"] = Vector3(-4.0, 0, 0)
		P["head"] = Vector3(-12.0, 0, 0)
		P["leg_l"] = Vector3(0, 0, 8.0)
		P["leg_r"] = Vector3(0, 0, -8.0)
		P["foot_l"] = Vector3.ZERO
		P["foot_r"] = Vector3.ZERO
		P["arm_upper_l"] = Vector3(-20.0, 0, 30.0)
		P["arm_lower_l"] = Vector3(-60.0, 0, 0)
		P["arm_upper_r"] = Vector3(-170.0 if carrying else -20.0, 0, -12.0 + w * 4.0)
		P["arm_lower_r"] = Vector3(-15.0 if carrying else -60.0, 0, 0)
	for k in P:
		var n: Node3D = m.find_child(k, true, false)
		n.rotation_degrees = P[k]
	held.visible = carrying
	if carrying:
		var hand: Node3D = m.find_child("arm_lower_r", true, false)
		held.global_transform = hand.global_transform * Transform3D(Basis.from_euler(Vector3(0.0, 0.0, -PI * 0.5)) * Basis.from_scale(Vector3.ONE * 0.85), Vector3(-0.03, -0.42, 0.06))

# ------------------------------------------------------------------ mechanic B

func _mechanic_dazed() -> void:
	var m: Node3D = a["mech_b"]
	var twitch := pow(maxf(0.0, sin(t * 1.3)), 6.0)
	var head: Node3D = m.find_child("head", true, false)
	head.rotation_degrees = Vector3(-10.0, -38.0 + sin(t * 1.7) * 10.0, 12.0 + sin(t * 1.1) * 6.0)
	var foot: Node3D = m.find_child("foot_l", true, false)
	foot.rotation_degrees = Vector3(-30.0 + sin(t * 16.0) * 22.0 * twitch, sin(t * 8.0) * 12.0 * twitch, 0)
	var leg: Node3D = m.find_child("leg_l", true, false)
	leg.rotation_degrees = Vector3(-42.0 + sin(t * 2.0) * 3.0, 0, 24.0 + sin(t * 13.0) * 4.0 * twitch)
	var hand: Node3D = m.find_child("arm_lower_r", true, false)
	hand.rotation_degrees = Vector3(-30.0 + sin(t * 11.0) * 18.0 * twitch, 0, -10.0)
	var center: Vector3 = a["star_center"]
	var stars: Array = a["stars"]
	for i in stars.size():
		var s: Node3D = stars[i]
		var ang := t * 2.4 + TAU * float(i) / float(stars.size())
		s.position = center + Vector3(cos(ang) * 0.34, 0.08 * sin(ang * 2.0 + 1.0), sin(ang) * 0.3)
		s.rotation = Vector3(-0.75, sin(ang) * 0.5, t * 2.0 + float(i))
	var fw: Node3D = a["flying_wrench"]
	fw.position = Vector3(0.8, 1.9 + sin(t * 1.6) * 0.06, 1.1)
	fw.rotation = Vector3(0.35, 0.5 + t * 0.6, 1.0 + sin(t * 1.6) * 0.15)
	var cap: Node3D = a["flying_cap"]
	cap.position = Vector3(-0.85, 1.25 + sin(t * 1.9 + 1.0) * 0.05, 1.9)
	cap.rotation = Vector3(0.35 + sin(t * 1.3) * 0.1, -1.3 + sin(t * 0.8) * 0.35, 0.45)

# ------------------------------------------------------------------ environment

func _drip() -> void:
	var start := Vector3(2.5, 0.95, 0.05)
	for i in drops.size():
		var d := drops[i]
		var period := 1.7
		var u := fmod(t + float(i) * period * 0.5, period)
		var fall := u - 0.6
		if fall < 0.0:
			d.position = start
			d.scale = Vector3(1, 0.6 + u, 1) * (u / 0.6)
		else:
			var y := start.y - 4.9 * fall * fall
			d.position = Vector3(start.x, maxf(y, 0.0), start.z)
			d.scale = Vector3(0.8, 1.4, 0.8) if y > 0.0 else Vector3(1.6, 0.2, 1.6)
		d.visible = d.position.y > 0.0 or fall < 0.55


func _ambient() -> void:
	var clock: Node3D = a.get("clock")
	if clock:
		# it is always nearly closing time
		var mins := 52.0 + t * 0.5
		_hand(clock.get_node("MinuteHand"), mins / 60.0 * TAU, 0.09)
		_hand(clock.get_node("HourHand"), (4.0 + mins / 60.0) / 12.0 * TAU, 0.06)
	if hubcap:
		hubcap.rotation = Vector3(sin(t * 6.0) * 0.12, t * 6.0, cos(t * 6.0) * 0.12)
	for i in foliage.size():
		var f := foliage[i]
		f.rotation.z = sin(t * 0.9 + float(i)) * 0.015


func _hand(h: Node3D, ang: float, off: float) -> void:
	h.rotation.z = -ang
	h.position = Vector3(sin(ang) * off, cos(ang) * off, h.position.z)
