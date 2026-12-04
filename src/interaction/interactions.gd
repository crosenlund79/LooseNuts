class_name Interactions
extends RefCounted
## Decides what a mechanic's two buttons would do right now.  The same rules
## serve both mechanics; the result also drives the on-screen prompts.
##
## An action is {kind, target, label, icon, enabled}.  Disabled actions are
## hints ("needs the scanner", "someone is under the car").

const ENTER_RANGE := 0.75        # gap between mechanic and car body
const SCAN_RANGE := 1.1
const BUTTON_RANGE := 1.25


static func resolve(m: Mechanic, g: LooseNutsGame) -> Dictionary:
	var out := {}
	var p := m.global_position
	var inter := {}
	# 1. under a raised car: change the oil
	var lift := g.lift
	if lift.state == Lift.State.UP and lift.car and lift.is_under(p) and m.carrying == null:
		var job := lift.car.job
		if not job.oil_changed:
			if job.diagnosed:
				inter = _a("oil", lift.car, "Change oil", "oil", true)
			else:
				inter = _a("hint", lift.car, "Scan first", "scan", false)
	# 2. scanner in hand: diagnose a car
	if inter.is_empty() and m.carrying:
		var best: Vehicle = null
		var bd := SCAN_RANGE
		for v in g.cars:
			if v.job.diagnosed or v.driver != null or v.mode == Vehicle.Mode.LEAVING:
				continue
			var d := v.distance_to_point(p)
			if d < bd:
				bd = d
				best = v
		if best:
			if Layout.in_analysis_bay(best.global_position) and best.mode == Vehicle.Mode.PARKED:
				inter = _a("scan", best, "Scan", "scan", true)
			else:
				inter = _a("hint", best, "Park in bay", "bay", false)
	# 3. lift button / getting into a car, whichever is closer
	if inter.is_empty():
		var bd := (Layout.LIFT_BUTTON_POS - p)
		bd.y = 0.0
		var button_d := bd.length()
		var car_d := INF
		var car_v: Vehicle = null
		if m.carrying == null:
			for v in g.cars:
				if not v.enterable():
					continue
				var d := v.distance_to_point(p)
				if d < ENTER_RANGE and d < car_d:
					car_d = d
					car_v = v
		if button_d <= BUTTON_RANGE and button_d <= car_d + 0.5:
			inter = _lift_action(g)
		elif car_v:
			inter = _a("enter", car_v, "Drive", "steer", true)
	if not inter.is_empty():
		out["interact"] = inter
	# pickup button
	var scanner := g.scanner
	if m.carrying:
		if scanner.near_dock(p):
			out["pickup"] = _a("dock", scanner, "Return", "dock", true)
		else:
			out["pickup"] = _a("drop", scanner, "Drop", "drop", true)
	elif scanner.can_pick_up(p):
		out["pickup"] = _a("pickup", scanner, "Grab scanner", "scan", true)
	return out


static func _lift_action(g: LooseNutsGame) -> Dictionary:
	var r := g.lift.preview(g.mechanics)
	match r:
		"raise":
			return _a("lift", g.lift, "Raise", "lift_up", true)
		"lower":
			return _a("lift", g.lift, "Lower", "lift_down", true)
		"blocked_under":
			return _a("lift", g.lift, "Clear below!", "warn", false)
		"no_car":
			return _a("lift", g.lift, "No car", "lift_up", false)
		"occupied":
			return _a("lift", g.lift, "Exit car", "lift_up", false)
	return _a("lift", g.lift, "Wait", "lift_up", false)


## The prompt while driving: get out (and park on the lift if aligned).
static func exit_action(m: Mechanic, g: LooseNutsGame) -> Dictionary:
	var v := m.car
	var label := "Exit"
	if v and g.lift.car == null and g.lift.state == Lift.State.DOWN:
		var al := Lift.alignment(v.global_position, v.yaw, g.lift.global_position)
		if al["ok"]:
			label = "Park on lift"
	return _a("exit", v, label, "exit", true)


## Is an ongoing task still possible?  (Mechanic, car and tools in place.)
static func work_valid(m: Mechanic, g: LooseNutsGame, kind: String, v: Vehicle) -> bool:
	if v == null or not is_instance_valid(v):
		return false
	if kind == "scan":
		return m.carrying != null and v.driver == null and v.mode == Vehicle.Mode.PARKED \
			and Layout.in_analysis_bay(v.global_position) and v.distance_to_point(m.global_position) < SCAN_RANGE + 0.2 \
			and not v.job.diagnosed
	if kind == "oil":
		return g.lift.state == Lift.State.UP and g.lift.car == v and g.lift.is_under(m.global_position) \
			and v.job.diagnosed and not v.job.oil_changed
	return false


static func _a(kind: String, target: Object, label: String, icon: String, enabled: bool) -> Dictionary:
	return {"kind": kind, "target": target, "label": label, "icon": icon, "enabled": enabled}
