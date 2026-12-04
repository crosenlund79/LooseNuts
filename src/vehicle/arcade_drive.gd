class_name ArcadeDrive
extends RefCounted
## Forgiving arcade car handling (pure maths, no physics engine).

const MAX_FORWARD := 7.0
const MAX_REVERSE := 3.4
const ACCEL := 9.0
const REVERSE_ACCEL := 7.0
const BRAKE := 18.0
const DRAG := 4.0
const TURN_RATE := 2.4          # rad/s at full lock
const FULL_STEER_SPEED := 1.8   # m/s at which steering reaches full rate
const MIN_STEER := 0.35         # fraction of steering available almost at rest


## New signed speed (m/s, + = forward) from throttle/brake in 0..1.
static func step_speed(speed: float, throttle: float, brake: float, dt: float) -> float:
	if throttle > 0.05 and throttle >= brake:
		if speed < -0.05:
			return move_toward(speed, 0.0, BRAKE * dt)
		return move_toward(speed, MAX_FORWARD * throttle, ACCEL * dt)
	if brake > 0.05:
		if speed > 0.05:
			return move_toward(speed, 0.0, BRAKE * dt)
		return move_toward(speed, -MAX_REVERSE * brake, REVERSE_ACCEL * dt)
	return move_toward(speed, 0.0, DRAG * dt)


## Yaw rate (rad/s).  steer +1 = turn right as seen by the driver; reversing
## swings the nose the other way, like a real car.  Steering works a little at
## a crawl so cars can be lined up without a run-up.
static func yaw_rate(speed: float, steer: float, throttle_or_brake := 0.0) -> float:
	var f := clampf(absf(speed) / FULL_STEER_SPEED, 0.0, 1.0)
	if throttle_or_brake > 0.05:
		f = maxf(f, MIN_STEER)
	var dir := -1.0 if speed < -0.05 else 1.0
	return -steer * TURN_RATE * f * dir


static func forward_of(yaw: float) -> Vector3:
	return Vector3(sin(yaw), 0.0, cos(yaw))
