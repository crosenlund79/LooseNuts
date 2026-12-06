extends GutTest
## Customers arrive gradually, queue without overlapping, and the intake
## never deadlocks.

var g: LooseNutsGame


func after_each() -> void:
	GameFixture.free_game(g)


func _lane_cars() -> Array:
	return g.cars.filter(func(v: Vehicle) -> bool: return v.mode == Vehicle.Mode.AUTOPILOT or (v.mode == Vehicle.Mode.PARKED and v.global_position.x < -6.0))


func _overlap() -> String:
	var lane := _lane_cars()
	for i in lane.size():
		for j in range(i + 1, lane.size()):
			var a: Vehicle = lane[i]
			var b: Vehicle = lane[j]
			if absf(a.global_position.x - b.global_position.x) < (a.length + b.length) * 0.5 + 0.1:
				return "%s overlaps %s" % [a.name, b.name]
	return ""


func _run_checked(frames: int, bad: Array) -> void:
	for i in frames:
		await get_tree().physics_frame
		var o := _overlap()
		if o != "" and bad.is_empty():
			bad.append(o)
		if g.queue.waiting.size() > g.config.max_waiting and bad.is_empty():
			bad.append("too many waiting")


func test_starts_empty_and_fills_without_overlap() -> void:
	g = GameFixture.make(get_tree(), func(c: RoundConfig) -> void:
		c.first_arrival_delay = 1.0
		c.arrival_interval = 1.5)
	TestBot.new(g.mechanics[0], get_tree())
	TestBot.new(g.mechanics[1], get_tree())
	await get_tree().physics_frame
	assert_eq(g.cars.size(), 0, "garage and queue start empty")
	assert_true(g.round.running, "timer started")
	var bad := []
	await _run_checked(60 * 20, bad)
	assert_eq(bad, [], "no overlaps, queue limit respected")
	assert_eq(g.cars.size(), 1 + g.config.max_waiting, "intake car plus a full queue")
	var intake := g.car_by_id(g.queue.intake_id)
	assert_eq(intake.mode, Vehicle.Mode.PARKED)
	assert_almost_eq(intake.global_position.x, Layout.INTAKE_STOP_X, 0.15)
	for v in g.cars:
		if v != intake:
			assert_eq(v.mode, Vehicle.Mode.AUTOPILOT, "the rest wait outside")
			assert_lt(v.global_position.x, Layout.INTAKE_ZONE.position.x, "outside the intake")


func test_next_car_admitted_after_each_collection() -> void:
	g = GameFixture.make(get_tree(), func(c: RoundConfig) -> void:
		c.first_arrival_delay = 0.5
		c.arrival_interval = 2.0)
	var b := TestBot.new(g.mechanics[0], get_tree())
	TestBot.new(g.mechanics[1], get_tree())
	var bad := []
	var parked := func() -> Vehicle:
		var v := g.car_by_id(g.queue.intake_id)
		return v if v and v.mode == Vehicle.Mode.PARKED else null
	var targets := [Layout.LIFT_CENTER.x, Layout.ANALYSIS_CENTER.x]   # the first car must not block the second
	var seen := []
	for k in 2:
		assert_true(await b.until(func() -> bool: return parked.call() != null and not seen.has(parked.call()), 900), "car %d in intake" % (k + 1))
		var v: Vehicle = parked.call()
		seen.append(v)
		assert_almost_eq(v.global_position.x, Layout.INTAKE_STOP_X, 0.15)
		assert_true(await TestFlow.collect(b, v), "collected car %d" % (k + 1))
		assert_true(await b.drive_to_x(targets[k]), "drove car %d in" % (k + 1))
		assert_true(await TestFlow.exit(b))
		await b.walk_to(Vector3(-5.5, 0, -0.9))
	assert_true(await b.until(func() -> bool: return parked.call() != null and not seen.has(parked.call()), 900), "third car follows: no deadlock")
	await _run_checked(120, bad)
	assert_eq(bad, [])
