class_name Layout
extends RefCounted
## Where everything is in the gameplay garage (metres, +X = right on screen,
## +Z = towards the camera).  Cars flow left to right along the lane:
## outside queue -> intake door -> analysis bay -> lift -> exit gate.

const X0 := -8.0
const X1 := 8.0
const Z_BACK := -5.5
const Z_FRONT := 4.0
const WALL_H := 3.4
const WALL_T := 0.32
const LOW_WALL_H := 0.55
const LANE_Z := -2.3
const DOOR_Z := Vector2(-4.4, -0.2)     # z range of both side doors
const DOOR_H := 2.85

# customers
const SPAWN_X := -34.0
const QUEUE_SLOTS: Array[float] = [-12.4, -16.8, -21.2]
const INTAKE_STOP_X := -7.3             # car centre: half in, half out
const INTAKE_ZONE := Rect2(-10.4, -3.7, 4.6, 2.8)
const CAR_FENCE_X := -10.6              # driven cars cannot go back out further

# stations
const ANALYSIS_CENTER := Vector3(-2.3, 0.0, LANE_Z)
const ANALYSIS_HALF := Vector2(1.95, 1.4)
const CONSOLE_POS := Vector3(-3.55, 0.0, -5.0)
const DOCK_POS := Vector3(-0.85, 0.0, -4.95)
const LIFT_CENTER := Vector3(3.5, 0.0, LANE_Z)
const LIFT_BUTTON_POS := Vector3(5.75, 0.0, 0.25)
const CADDY_HOME := Vector3(6.5, 0.0, -4.65)

# delivery
const EXIT_X := X1
const DELIVER_X := 6.9                  # a finished car whose centre passes this is delivered
const GATE_X := 8.45
const DESPAWN_X := 36.0
const MECH_SPAWNS: Array[Vector3] = [Vector3(-1.6, 0.0, 1.6), Vector3(1.4, 0.0, 1.6)]

# collision layers (bit values)
const L_WORLD := 1
const L_MECH := 2
const L_CAR := 4
const L_MECH_FENCE := 8
const L_CAR_FENCE := 16
const L_GATE := 32


static func in_analysis_bay(p: Vector3) -> bool:
	return absf(p.x - ANALYSIS_CENTER.x) <= ANALYSIS_HALF.x and absf(p.z - ANALYSIS_CENTER.z) <= ANALYSIS_HALF.y


static func inside_garage(p: Vector3, margin := 0.0) -> bool:
	return p.x > X0 + margin and p.x < X1 - margin and p.z > Z_BACK + margin and p.z < Z_FRONT - margin
