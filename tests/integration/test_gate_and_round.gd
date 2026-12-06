extends GutTest
## Exit gate refuses unfinished cars; round end freezes play and the
## controller-friendly restart resets everything.

var g: LooseNutsGame


func after_each() -> void:
	GameFixture.free_game(g)


func test_unfinished_car_is_refused_at_the_gate() -> void:
	g = GameFixture.make(get_tree())
	var b := TestBot.new(g.mechanics[0], get_tree())
	TestBot.new(g.mechanics[1], get_tree())
	assert_true(await b.until(func() -> bool: return g.car_by_id(g.queue.intake_id) != null and g.car_by_id(g.queue.intake_id).mode == Vehicle.Mode.PARKED, 600))
	var v := g.car_by_id(g.queue.intake_id)
	v.job.add_diagnose(1.0)       # scanned, but no oil change
	assert_true(await TestFlow.collect(b, v))
	var rejected := [false]
	var max_front := -INF
	b.f.throttle = 1.0
	for i in 60 * 6:
		await get_tree().physics_frame
		max_front = maxf(max_front, v.global_position.x + v.length * 0.5)
		if v.reject_time > 0.0:
			rejected[0] = true
	b.idle()
	assert_true(rejected[0], "gate signalled what is missing")
	assert_eq(v.job.missing_steps(), [ServiceJob.Step.OIL_CHANGE])
	assert_lt(max_front, Layout.GATE_X + 0.3, "the barrier stayed shut")
	assert_false(v.job.delivered)
	assert_eq(g.round.score, 0, "incomplete cars earn nothing")
	assert_eq(v.mode, Vehicle.Mode.DRIVEN, "still in the player's hands")


func test_round_end_and_restart() -> void:
	g = GameFixture.make(get_tree(), func(c: RoundConfig) -> void: c.duration = 3.0)
	var p1 := TestBot.new(g.mechanics[0], get_tree())
	var p2 := TestBot.new(g.mechanics[1], get_tree())
	var ended := [0]
	g.round_ended.connect(func() -> void: ended[0] += 1)
	# make a mess: a spill, a scanner on the floor, some points
	var rng := RandomNumberGenerator.new()
	g.spills.add_spill(Vector3(0, 0, 2.5), rng)
	g.scanner.drop(Vector3(2, 0, 2))
	var job := ServiceJob.new(77)
	job.collected = true
	job.add_diagnose(1.0)
	job.add_oil(1.0)
	g.round.award_delivery(job)
	p1.f.move = Vector2(1, 0)
	assert_true(await p1.until(func() -> bool: return g.phase == LooseNutsGame.Phase.ENDED, 300), "time ran out")
	assert_eq(ended[0], 1)
	assert_eq(g.round.time_left, 0.0)
	assert_eq(g.round.stars(), 0)
	var pos := g.mechanics[0].global_position
	await p1.frames(30)
	assert_true(g.mechanics[0].frozen, "play stopped")
	assert_almost_eq(g.mechanics[0].global_position.distance_to(pos), 0.0, 0.05, "no control after the end")
	p1.idle()
	# an early press (still celebrating) is ignored
	await p2.tap("confirm")
	assert_eq(g.phase, LooseNutsGame.Phase.ENDED)
	await p2.until(func() -> bool: return g.end_time > 1.3, 120)
	await p2.tap("confirm")          # player 2 restarts
	assert_eq(g.phase, LooseNutsGame.Phase.PLAYING, "restarted")
	assert_eq(g.round.score, 0)
	assert_eq(g.round.delivered, 0)
	assert_almost_eq(g.round.time_left, 3.0, 0.1)
	assert_eq(g.cars.size(), 0, "vehicles reset")
	assert_eq(g.spills.spills.size(), 0, "spills cleaned")
	assert_eq(g.scanner.state, Scanner.State.DOCKED, "tool back in its dock")
	assert_eq(g.lift.state, Lift.State.DOWN)
	assert_false(g.mechanics[0].frozen)
	assert_almost_eq(g.mechanics[0].global_position.distance_to(Layout.MECH_SPAWNS[0]), 0.0, 0.3, "back at spawn")
	assert_true(await p1.until(func() -> bool: return g.cars.size() > 0, 300), "customers arrive again")
