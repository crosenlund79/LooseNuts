class_name TestBot
extends RefCounted
## Drives one mechanic through PlayerInput.override, the same path real
## controller input takes (poll -> InputFrame -> Mechanic).  Test helper only.

var m: Mechanic
var tree: SceneTree
var f := InputFrame.new()


func _init(mechanic: Mechanic, scene_tree: SceneTree) -> void:
	m = mechanic
	tree = scene_tree
	m.input.override = f


func idle() -> void:
	f.move = Vector2.ZERO
	f.throttle = 0.0
	f.brake = 0.0
	f.interact = false
	f.pickup = false


func frames(n: int) -> void:
	for i in n:
		await tree.physics_frame


## Walk (speed 0..1 of the stick) until within `tol` of `target`.
func walk_to(target: Vector3, tol := 0.25, speed := 1.0, max_frames := 900) -> bool:
	for i in max_frames:
		var d := target - m.global_position
		d.y = 0.0
		if d.length() <= tol:
			idle()
			await frames(2)
			return true
		var dir := d.normalized() * minf(1.0, maxf(0.35, d.length())) * speed
		f.move = Vector2(dir.x, dir.z)
		await tree.physics_frame
	idle()
	return false


## Tap a button: one frame down, one frame up.
func tap(button: String) -> void:
	f.set(button, true)
	await tree.physics_frame
	await tree.physics_frame
	f.set(button, false)
	await tree.physics_frame


## Drive the car along the lane (x axis) and stop with its centre near x.
func drive_to_x(x: float, max_frames := 900) -> bool:
	var v := m.car
	if v == null:
		return false
	for i in max_frames:
		var dx := x - v.global_position.x
		var dir_sign := signf(dx)
		# steer back onto the lane while moving
		var want_yaw := PI * 0.5
		var lane_err := Layout.LANE_Z - v.global_position.z
		want_yaw -= clampf(lane_err * 0.6, -0.6, 0.6) * dir_sign
		var yaw_err := angle_difference(v.yaw, want_yaw)
		var steer := clampf(-yaw_err * 2.5, -1.0, 1.0)
		if v.speed < 0.0:
			steer = -steer
		f.move = Vector2(steer, 0.0)
		var stop_dist := v.speed * v.speed / (2.0 * ArcadeDrive.BRAKE) + 0.15
		if absf(dx) < 0.25 and absf(v.speed) < 0.3:
			idle()
			await frames(3)
			return true
		if dx > 0.0:
			f.throttle = 1.0 if dx > stop_dist and v.speed < minf(5.0, dx * 2.0 + 0.8) else 0.0
			f.brake = 1.0 if v.speed > 0.0 and dx <= stop_dist else 0.0
			if v.speed < -0.1:
				f.brake = 0.0
				f.throttle = 1.0
		else:
			f.brake = 1.0 if -dx > stop_dist or v.speed > 0.0 else 0.0
			f.throttle = 1.0 if v.speed < -0.1 and -dx <= stop_dist else 0.0
		await tree.physics_frame
	idle()
	return false


## Wait until cond() is true (or time out).
func until(cond: Callable, max_frames := 600) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await tree.physics_frame
	return cond.call()


func walk_path(points: Array, tol := 0.25) -> bool:
	for i in points.size():
		var ok: bool = await walk_to(points[i], tol if i == points.size() - 1 else 0.45)
		if not ok:
			return false
	return true
