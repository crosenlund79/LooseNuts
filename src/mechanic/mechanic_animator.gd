class_name MechanicAnimator
extends RefCounted
## Procedural, exaggerated cartoon animation for the rigid-part mechanic
## models.  Every state produces a target pose (joint -> euler degrees) plus a
## body tilt / bob / squash; joints ease towards the target.

const JOINTS := ["hips", "head", "arm_upper_l", "arm_lower_l", "arm_upper_r", "arm_lower_r", "leg_l", "leg_r", "foot_l", "foot_r"]
const STRIDE := 0.78        # metres per half step cycle

var nodes := {}
var pose := {}
var face: Node3D
var face_ko: Node3D
var cap: Node3D
var cap_rest := Vector3.ZERO
var t := 0.0
var phase := 0.0
var fall := 0.0             # 0 upright .. 1 flat on the back
var bob := 0.0
var squash := 0.0


func _init(model: Node3D) -> void:
	for j in JOINTS:
		var n: Node3D = model.find_child(j, true, false)
		nodes[j] = n
		pose[j] = Vector3.ZERO
	face = model.find_child("face", true, false)
	face_ko = model.find_child("face_ko", true, false)
	cap = model.find_child("cap", true, false)
	if cap:
		cap_rest = cap.position
	if face_ko:
		face_ko.visible = false


## ctx: state (Mechanic.State), speed, max_speed, carrying, work ("scan"/"oil"/""),
## state_time, hop (0..1 progress of enter/exit hops)
func update(dt: float, ctx: Dictionary) -> void:
	t += dt
	var st: int = ctx["state"]
	var speed: float = ctx["speed"]
	var a := clampf(speed / ctx["max_speed"], 0.0, 1.0)
	phase += speed * dt / STRIDE * PI
	var P := {}
	var rate := 16.0
	var want_fall := 0.0
	var want_bob := 0.0
	var ko := false
	var st_t: float = ctx["state_time"]
	match st:
		Mechanic.State.FREE, Mechanic.State.CELEBRATE:
			if st == Mechanic.State.CELEBRATE:
				var j := absf(sin(st_t * 9.0))
				want_bob = j * 0.35
				P = _celebrate(j)
				rate = 24.0
			elif a > 0.05:
				P = _walk(a)
				want_bob = absf(cos(phase)) * 0.07 * a
			else:
				P = _idle()
			if ctx["carrying"] and st != Mechanic.State.CELEBRATE:
				_carry_arms(P)
		Mechanic.State.WORKING:
			if ctx["work"] == "scan":
				P = _scan()
			else:
				P = _oil()
				want_bob = absf(sin(t * 14.0)) * 0.02
			rate = 22.0
		Mechanic.State.ENTERING, Mechanic.State.EXITING:
			P = _hop()
			rate = 30.0
		Mechanic.State.SLIDING:
			P = _slide()
			want_fall = clampf(st_t / SlipRules.SLIDE_TIME, 0.0, 1.0) * 0.45
			rate = 40.0
			ko = true
		Mechanic.State.FALLEN:
			P = _fallen()
			want_fall = 1.0
			rate = 14.0
			ko = true
		Mechanic.State.GETTING_UP:
			var u := clampf(st_t / SlipRules.GETUP_TIME, 0.0, 1.0)
			P = _getup(u)
			# springy pop back up with an overshoot
			want_fall = 1.0 - _back_out(u)
			rate = 30.0
			ko = u < 0.45
		_:
			P = _idle()
	var k := 1.0 - exp(-dt * rate)
	for j in JOINTS:
		var target: Vector3 = P.get(j, Vector3.ZERO)
		pose[j] = (pose[j] as Vector3).lerp(target, k)
		var n: Node3D = nodes[j]
		if n:
			n.rotation_degrees = pose[j]
	if st == Mechanic.State.FALLEN or st == Mechanic.State.SLIDING or st == Mechanic.State.GETTING_UP:
		fall = want_fall if st != Mechanic.State.FALLEN else lerpf(fall, 1.0, 1.0 - exp(-dt * 18.0))
	else:
		fall = lerpf(fall, 0.0, 1.0 - exp(-dt * 14.0))
	bob = lerpf(bob, want_bob, 1.0 - exp(-dt * 20.0))
	squash = lerpf(squash, 0.0, 1.0 - exp(-dt * 10.0))
	if face and face_ko:
		face.visible = not ko
		face_ko.visible = ko
	if cap:
		if st == Mechanic.State.FALLEN:
			var c := sin(minf(st_t * 6.0, PI))
			cap.position = cap_rest + Vector3(0, 0.12 * c, -0.05 * c)
			cap.rotation_degrees = Vector3(-25.0 * c, 0, 15.0 * sin(t * 7.0) * c)
		else:
			cap.position = cap.position.lerp(cap_rest, 1.0 - exp(-dt * 12.0))
			cap.rotation_degrees = cap.rotation_degrees.lerp(Vector3.ZERO, 1.0 - exp(-dt * 12.0))


func kick_squash(amount: float) -> void:
	squash = amount


static func _back_out(x: float) -> float:
	var c1 := 2.2
	var c3 := c1 + 1.0
	var y := x - 1.0
	return 1.0 + c3 * y * y * y + c1 * y * y


func _idle() -> Dictionary:
	var br := sin(t * 2.2)
	var look := sin(t * 0.7) * 12.0 + sin(t * 1.9) * 4.0
	return {
		"hips": Vector3(2.0 + br * 1.0, 0, 0),
		"head": Vector3(-3.0 + br * 1.5, look, 0),
		"arm_upper_l": Vector3(4.0 - br * 2.0, 0, 7.0 + br), "arm_lower_l": Vector3(-18.0, 0, 0),
		"arm_upper_r": Vector3(4.0 - br * 2.0, 0, -7.0 - br), "arm_lower_r": Vector3(-18.0, 0, 0),
		"leg_l": Vector3(0, 0, 3), "leg_r": Vector3(0, 0, -3),
	}


func _walk(a: float) -> Dictionary:
	var sw := sin(phase)
	var b := absf(cos(phase))
	return {
		"hips": Vector3(6.0 + 12.0 * a + b * 3.0 * a, 0, sw * 5.0 * a),
		"head": Vector3(-6.0 - 8.0 * a + b * 3.0 * a, -sw * 4.0 * a, -sw * 3.0 * a),
		"leg_l": Vector3(-sw * 48.0 * a, 0, 3.0), "leg_r": Vector3(sw * 48.0 * a, 0, -3.0),
		"foot_l": Vector3(maxf(0.0, sw) * 30.0 * a - 8.0 * a, 0, 0),
		"foot_r": Vector3(maxf(0.0, -sw) * 30.0 * a - 8.0 * a, 0, 0),
		"arm_upper_l": Vector3(sw * 60.0 * a, 0, 12.0), "arm_lower_l": Vector3(-40.0 - sw * 18.0 * a, 0, 0),
		"arm_upper_r": Vector3(-sw * 60.0 * a, 0, -12.0), "arm_lower_r": Vector3(-40.0 + sw * 18.0 * a, 0, 0),
	}


func _carry_arms(P: Dictionary) -> void:
	var b := sin(phase * 2.0) * 3.0
	P["arm_upper_l"] = Vector3(-74.0 + b, 0, 16.0)
	P["arm_lower_l"] = Vector3(-36.0, 0, -6.0)
	P["arm_upper_r"] = Vector3(-74.0 - b, 0, -16.0)
	P["arm_lower_r"] = Vector3(-36.0, 0, 6.0)


func _scan() -> Dictionary:
	var w := sin(t * 11.0)
	return {
		"hips": Vector3(4.0, 0, w * 2.0),
		"head": Vector3(-14.0, w * 6.0, 0),
		"arm_upper_l": Vector3(-150.0 + w * 5.0, 0, 12.0), "arm_lower_l": Vector3(-12.0, 0, -6.0),
		"arm_upper_r": Vector3(-150.0 - w * 5.0, 0, -12.0), "arm_lower_r": Vector3(-12.0, 0, 6.0),
		"leg_l": Vector3(-10.0, 0, 6.0), "leg_r": Vector3(8.0, 0, -6.0),
		"foot_l": Vector3(6.0, 0, 0), "foot_r": Vector3(-4.0, 0, 0),
	}


func _oil() -> Dictionary:
	var w := sin(t * 14.0)
	var w2 := sin(t * 14.0 + 1.3)
	return {
		"hips": Vector3(-8.0, 0, w * 3.0),
		"head": Vector3(-30.0, w2 * 5.0, 0),
		"arm_upper_l": Vector3(-160.0 + w * 10.0, 0, 22.0), "arm_lower_l": Vector3(-30.0 + w2 * 18.0, 0, 0),
		"arm_upper_r": Vector3(-168.0 - w * 10.0, 0, -18.0), "arm_lower_r": Vector3(-20.0 - w2 * 22.0, 0, 0),
		"leg_l": Vector3(0, 0, 10.0), "leg_r": Vector3(0, 0, -10.0),
	}


func _hop() -> Dictionary:
	return {
		"hips": Vector3(-8.0, 0, 0),
		"head": Vector3(-14.0, 0, 0),
		"arm_upper_l": Vector3(-150.0, 0, 30.0), "arm_lower_l": Vector3(-20.0, 0, 0),
		"arm_upper_r": Vector3(-150.0, 0, -30.0), "arm_lower_r": Vector3(-20.0, 0, 0),
		"leg_l": Vector3(-55.0, 0, 8.0), "leg_r": Vector3(-30.0, 0, -8.0),
		"foot_l": Vector3(40.0, 0, 0), "foot_r": Vector3(30.0, 0, 0),
	}


func _slide() -> Dictionary:
	var s := t * 26.0
	return {
		"hips": Vector3(-18.0, 0, sin(t * 9.0) * 6.0),
		"head": Vector3(-28.0, sin(t * 13.0) * 12.0, 0),
		"arm_upper_l": Vector3(-90.0 + sin(s) * 95.0, 0, 55.0), "arm_lower_l": Vector3(-25.0, 0, 0),
		"arm_upper_r": Vector3(-90.0 + sin(s + PI) * 95.0, 0, -55.0), "arm_lower_r": Vector3(-25.0, 0, 0),
		"leg_l": Vector3(-55.0 + sin(t * 30.0) * 25.0, 0, 10.0), "leg_r": Vector3(-15.0 - sin(t * 30.0) * 25.0, 0, -10.0),
		"foot_l": Vector3(20.0, 0, 0), "foot_r": Vector3(-10.0, 0, 0),
	}


func _fallen() -> Dictionary:
	var tw := pow(maxf(0.0, sin(t * 1.9)), 6.0)
	return {
		"hips": Vector3.ZERO,
		"head": Vector3(-10.0, sin(t * 2.3) * 22.0, 10.0 + sin(t * 1.6) * 8.0),
		"leg_l": Vector3(-58.0 + sin(t * 2.0) * 4.0, 0, 24.0 + sin(t * 13.0) * 5.0 * tw),
		"foot_l": Vector3(-30.0 + sin(t * 16.0) * 25.0 * tw, 0, 0),
		"leg_r": Vector3(-80.0, 0, -24.0), "foot_r": Vector3(15.0, 0, 0),
		"arm_upper_l": Vector3(-20.0, 0, 95.0), "arm_lower_l": Vector3(-40.0, 0, 25.0),
		"arm_upper_r": Vector3(-30.0, 0, -95.0), "arm_lower_r": Vector3(-35.0 + sin(t * 11.0) * 18.0 * tw, 0, -25.0),
	}


func _getup(u: float) -> Dictionary:
	var e := sin(u * PI)
	return {
		"hips": Vector3(-10.0 * e, 0, 0),
		"head": Vector3(-20.0 * e, 0, 0),
		"arm_upper_l": Vector3(-150.0 * e, 0, 30.0), "arm_lower_l": Vector3(-20.0, 0, 0),
		"arm_upper_r": Vector3(-150.0 * e, 0, -30.0), "arm_lower_r": Vector3(-20.0, 0, 0),
		"leg_l": Vector3(-40.0 * (1.0 - u), 0, 6.0), "leg_r": Vector3(-30.0 * (1.0 - u), 0, -6.0),
	}


func _celebrate(j: float) -> Dictionary:
	var w := sin(t * 18.0)
	return {
		"hips": Vector3(-6.0, 0, 0),
		"head": Vector3(-18.0, w * 8.0, 0),
		"arm_upper_l": Vector3(-160.0 + w * 14.0, 0, 34.0), "arm_lower_l": Vector3(-15.0, 0, 0),
		"arm_upper_r": Vector3(-160.0 - w * 14.0, 0, -34.0), "arm_lower_r": Vector3(-15.0, 0, 0),
		"leg_l": Vector3(-30.0 * j, 0, 8.0), "leg_r": Vector3(-20.0 * j, 0, -8.0),
		"foot_l": Vector3(25.0 * j, 0, 0), "foot_r": Vector3(20.0 * j, 0, 0),
	}
