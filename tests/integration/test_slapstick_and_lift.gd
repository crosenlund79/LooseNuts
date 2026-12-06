extends GutTest
## Oil spills, cartoon falls with recovery, and lift safety rules.

var g: LooseNutsGame


func after_each() -> void:
	GameFixture.free_game(g)


func test_running_through_oil_slips_then_recovers() -> void:
	g = GameFixture.make(get_tree(), func(c: RoundConfig) -> void: c.first_arrival_delay = 999.0)
	var p1 := TestBot.new(g.mechanics[0], get_tree())
	var p2 := TestBot.new(g.mechanics[1], get_tree())
	var m := g.mechanics[0]
	var rng := RandomNumberGenerator.new()
	g.spills.add_spill(Vector3(0.0, 0, 1.6), rng)
	g.mechanics[1].global_position = Vector3(1.4, 0, 3.0)
	await p1.frames(45)
	assert_true(g.spills.is_in_oil(Vector3(0.0, 0, 1.6)), "spill on the floor")
	g.scanner.pick_up(m)
	m.carrying = g.scanner
	g.since_accident = 50.0
	p1.f.move = Vector2(1, 0)
	assert_true(await p1.until(func() -> bool: return m.state == Mechanic.State.SLIDING, 90), "slipped at running speed")
	p1.idle()
	assert_eq(m.carrying, null, "dropped the scanner")
	assert_eq(g.scanner.state, Scanner.State.FLYING, "the scanner goes flying")
	assert_eq(g.since_accident, 0.0, "accident sign resets")
	assert_true(await p1.until(func() -> bool: return m.state == Mechanic.State.FALLEN, 90), "falls over")
	assert_true(m.is_down())
	assert_true(await p1.until(func() -> bool: return m.state == Mechanic.State.FREE, 200), "gets back up")
	assert_lt(m.state_time, 0.5)
	assert_eq(g.scanner.state, Scanner.State.FLOOR, "scanner landed and can be picked up again")
	assert_gt(m.immune, 1.0, "brief immunity: no slip-trapping")
	# runs back through the same puddle without falling again
	var target := Vector3(-1.4, 0, 1.6)
	var fell := [false]
	var done := [false]
	var walk := func() -> void:
		await p1.walk_to(target, 0.3)
		done[0] = true
	walk.call()
	for i in 200:
		if m.state != Mechanic.State.FREE:
			fell[0] = true
		if done[0]:
			break
		await get_tree().physics_frame
	assert_true(done[0], "walked back across")
	assert_false(fell[0], "no repeat slip while immune")
	assert_eq(m.accident_count, 1)
	# P2 tiptoes (half stick) across safely
	var m2 := g.mechanics[1]
	m2.global_position = Vector3(-1.2, 0, 1.6)
	await p2.walk_to(Vector3(1.4, 0, 1.6), 0.3, 0.45)
	assert_eq(m2.accident_count, 0, "walking slowly through oil is safe")


func test_oil_change_can_spill() -> void:
	g = GameFixture.make(get_tree(), func(c: RoundConfig) -> void:
		c.first_arrival_delay = 999.0
		c.spill_chance = 1.0
		c.max_spills = 2)
	await get_tree().physics_frame
	var v := g._spawn_car(50)
	for i in 3:
		g.on_oil_changed(g.mechanics[0], v)
	assert_eq(g.spills.spills.size(), 2, "spills persist, capped by max_spills")
	g.config.spill_chance = 0.0
	g.spills.clear()
	g.on_oil_changed(g.mechanics[0], v)
	assert_eq(g.spills.spills.size(), 0, "configurable chance")


func test_lift_safety() -> void:
	g = GameFixture.make(get_tree(), func(c: RoundConfig) -> void: c.first_arrival_delay = 999.0)
	await get_tree().physics_frame
	var v := g._spawn_car(60)
	v.global_position = Layout.LIFT_CENTER + Vector3(0.5, 0, 0.3)
	v.yaw = PI * 0.5 + 0.2
	v.rotation.y = v.yaw
	v.set_mode(Vehicle.Mode.DRIVEN)
	v.driver = g.mechanics[0]
	assert_eq(g.lift.preview(g.mechanics), "no_car")
	v.clear_driver()
	assert_true(g.lift.try_snap(v), "forgiving snap")
	for i in 30:
		await get_tree().physics_frame
	assert_almost_eq(v.global_position.distance_to(Layout.LIFT_CENTER), 0.0, 0.02)
	assert_almost_eq(v.yaw, PI * 0.5, 0.01)
	v.driver = g.mechanics[1]
	assert_eq(g.lift.press(g.mechanics), "occupied", "not with someone in the car")
	v.driver = null
	assert_eq(g.lift.press(g.mechanics), "raise")
	assert_eq(g.lift.press(g.mechanics), "busy")
	for i in 70:
		await get_tree().physics_frame
	assert_eq(g.lift.state, Lift.State.UP)
	assert_false(v.enterable(), "a raised car cannot be driven")
	g.mechanics[0].global_position = Layout.LIFT_CENTER + Vector3(0.8, 0, 0.4)
	await get_tree().physics_frame
	assert_eq(g.lift.press(g.mechanics), "blocked_under", "not with a mechanic underneath")
	for i in 30:
		await get_tree().physics_frame
	assert_eq(g.lift.state, Lift.State.UP, "stayed up")
	g.mechanics[0].global_position = Layout.MECH_SPAWNS[0]
	await get_tree().physics_frame
	assert_eq(g.lift.press(g.mechanics), "lower")
	for i in 70:
		await get_tree().physics_frame
	assert_eq(g.lift.state, Lift.State.DOWN)
	assert_true(v.enterable())
