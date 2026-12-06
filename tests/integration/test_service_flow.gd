class_name TestFlow
extends GutTest
## End-to-end: the whole oil-change procedure played through the input path.

var g: LooseNutsGame


func after_each() -> void:
	GameFixture.free_game(g)


func _intake_car() -> Vehicle:
	for v in g.cars:
		if v.mode == Vehicle.Mode.PARKED and v.job.id == g.queue.intake_id:
			return v
	return null


## Walk up to the parked intake car and drive it in.
static func collect(b: TestBot, v: Vehicle) -> bool:
	var ok: bool = await b.walk_to(v.global_position + Vector3(0, 0, v.width * 0.5 + 0.4))
	if not ok:
		return false
	await b.tap("interact")
	return await b.until(func() -> bool: return b.m.state == Mechanic.State.DRIVING, 60)


static func exit(b: TestBot) -> bool:
	await b.tap("interact")
	return await b.until(func() -> bool: return b.m.state == Mechanic.State.FREE, 90)


func test_full_service_procedure_by_one_player() -> void:
	g = GameFixture.make(get_tree())
	var b := TestBot.new(g.mechanics[0], get_tree())
	TestBot.new(g.mechanics[1], get_tree())   # P2 stands still
	var arrived := await b.until(func() -> bool: return _intake_car() != null, 600)
	assert_true(arrived, "a car rolls into intake and stops")
	var v := _intake_car()
	assert_almost_eq(v.global_position.x, Layout.INTAKE_STOP_X, 0.15, "stops half inside")
	assert_eq(v.job.next_step(false), ServiceJob.Step.COLLECT)

	# 1. collect
	assert_true(await collect(b, v), "entered the car")
	assert_true(v.job.collected)
	assert_eq(v.mode, Vehicle.Mode.DRIVEN)

	# 2. analysis
	assert_true(await b.drive_to_x(Layout.ANALYSIS_CENTER.x), "drove to the analysis bay")
	assert_true(await exit(b), "got out")
	assert_eq(v.mode, Vehicle.Mode.PARKED)
	assert_true(Layout.in_analysis_bay(v.global_position), "parked in the bay")
	var dock_spot := Layout.DOCK_POS + Vector3(0, 0, 1.0)
	assert_true(await b.walk_to(dock_spot), "walked to the scanner dock")
	await b.tap("pickup")
	assert_eq(b.m.carrying, g.scanner, "picked up the scanner")
	assert_eq(g.scanner.state, Scanner.State.CARRIED)
	assert_true(await b.walk_to(v.global_position + Vector3(0, 0, -(v.width * 0.5 + 0.45))), "walked to the car")
	assert_eq(b.m.actions.get("interact", {}).get("kind", ""), "scan")
	await b.tap("interact")
	assert_eq(b.m.state, Mechanic.State.WORKING)
	assert_true(await b.until(func() -> bool: return v.job.diagnosed, 200), "diagnosed")
	assert_eq(b.m.state, Mechanic.State.FREE)
	assert_true(await b.walk_to(dock_spot))
	await b.tap("pickup")
	assert_eq(g.scanner.state, Scanner.State.DOCKED, "returned the scanner")
	assert_eq(b.m.carrying, null)

	# 3. lift
	assert_true(await b.walk_to(v.global_position + Vector3(0, 0, -(v.width * 0.5 + 0.4))))
	await b.tap("interact")
	assert_true(await b.until(func() -> bool: return b.m.state == Mechanic.State.DRIVING, 60), "back in the car")
	assert_true(await b.drive_to_x(Layout.LIFT_CENTER.x + 0.4), "drove onto the lift")
	assert_true(await exit(b))
	assert_eq(g.lift.car, v, "snapped onto the lift")
	await b.frames(30)
	assert_almost_eq(v.global_position.x, Layout.LIFT_CENTER.x, 0.05, "positioning assistance centres the car")
	assert_true(await b.walk_to(Layout.LIFT_BUTTON_POS + Vector3(-0.75, 0, 0.1)), "walked to the button")
	await b.tap("interact")
	assert_eq(g.lift.state, Lift.State.RAISING)
	assert_true(await b.until(func() -> bool: return g.lift.state == Lift.State.UP, 120))
	assert_true(v.raised())
	assert_false(v.enterable(), "cannot drive a raised car")

	# 4. oil change underneath
	assert_true(await b.walk_to(Layout.LIFT_CENTER + Vector3(1.3, 0, 0.6)), "walked under the car")
	assert_true(g.lift.is_under(b.m.global_position))
	# lowering is refused while someone is underneath
	assert_eq(g.lift.preview(g.mechanics), "blocked_under")
	await b.tap("interact")
	assert_eq(b.m.state, Mechanic.State.WORKING)
	assert_true(await b.until(func() -> bool: return g.lift.draining > 0.0, 60), "oil visibly drains")
	assert_true(await b.until(func() -> bool: return v.job.oil_changed, 200), "oil changed")

	# 5. lower
	assert_true(await b.walk_to(Layout.LIFT_BUTTON_POS + Vector3(-0.75, 0, 0.1)))
	await b.tap("interact")
	assert_true(await b.until(func() -> bool: return g.lift.state == Lift.State.DOWN, 120), "lowered")
	assert_true(v.enterable(), "drivable again once down")

	# 6. deliver (approach beside the lift post)
	assert_true(await b.walk_to(v.global_position + Vector3(1.0, 0, v.width * 0.5 + 0.4)))
	await b.tap("interact")
	assert_true(await b.until(func() -> bool: return b.m.state == Mechanic.State.DRIVING, 60))
	assert_eq(g.lift.car, null, "driving off releases the lift")
	var delivered := [0]
	g.car_delivered.connect(func(_c: Vehicle, p: int) -> void: delivered[0] += p)
	b.f.throttle = 1.0
	assert_true(await b.until(func() -> bool: return v.job.delivered, 300), "delivered through the gate")
	b.idle()
	assert_eq(g.round.score, 100)
	assert_eq(g.round.delivered, 1)
	assert_eq(v.mode, Vehicle.Mode.LEAVING)
	await b.frames(420)
	assert_eq(g.round.score, 100, "points awarded exactly once")
	assert_eq(delivered[0], 100)
	assert_false(is_instance_valid(v) and g.cars.has(v), "car drove away and despawned")
	assert_ne(b.m.state, Mechanic.State.DRIVING, "driver hopped out")
