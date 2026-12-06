extends GutTest
## Both mechanics working on the same cars at the same time; progress
## belongs to the vehicle, not to whoever started a task.

var g: LooseNutsGame


func after_each() -> void:
	GameFixture.free_game(g)


func _parked_intake() -> Vehicle:
	var v := g.car_by_id(g.queue.intake_id)
	return v if v and v.mode == Vehicle.Mode.PARKED else null


func test_parallel_work_and_shared_progress() -> void:
	g = GameFixture.make(get_tree(), func(c: RoundConfig) -> void:
		c.arrival_interval = 3.0
		c.diagnose_time = 3.0)
	var p1 := TestBot.new(g.mechanics[0], get_tree())
	var p2 := TestBot.new(g.mechanics[1], get_tree())
	assert_true(await p1.until(func() -> bool: return _parked_intake() != null, 600), "first car in intake")
	var a := _parked_intake()

	# P1 collects car A while P2 fetches the scanner at the same time
	var p2_done := [false]
	var fetch := func() -> void:
		await p2.walk_to(Layout.DOCK_POS + Vector3(0, 0, 1.0))
		await p2.tap("pickup")
		p2_done[0] = true
	fetch.call()
	assert_true(await TestFlow.collect(p1, a), "P1 drives car A")
	assert_true(await p1.drive_to_x(Layout.ANALYSIS_CENTER.x))
	assert_true(await TestFlow.exit(p1))
	assert_true(await p1.until(func() -> bool: return p2_done[0], 300), "P2 fetched the scanner meanwhile")
	assert_eq(p2.m.carrying, g.scanner)

	# the queue admits car B as soon as A has been collected and intake is clear
	assert_true(await p1.until(func() -> bool: return _parked_intake() != null and _parked_intake() != a, 900), "car B rolled into intake")
	var b_car := _parked_intake()
	assert_almost_eq(b_car.global_position.x, Layout.INTAKE_STOP_X, 0.15, "B parked at intake, not at its queue slot")

	# P2 starts the scan, stops half way and drops the scanner...
	var around := a.global_position.x + a.length * 0.5 + 0.7
	assert_true(await p2.walk_path([Vector3(around, 0, -3.7), Vector3(around, 0, -0.8), a.global_position + Vector3(0, 0, a.width * 0.5 + 0.45)]), "P2 walks round to the car's other side")
	await p2.tap("interact")
	assert_true(await p2.until(func() -> bool: return a.job.diagnose_progress > 0.4, 300), "P2 scanning")
	await p2.tap("pickup")          # first press interrupts the scan...
	assert_eq(p2.m.state, Mechanic.State.FREE)
	await p2.tap("pickup")          # ...the second drops the scanner
	var kept := a.job.diagnose_progress
	assert_false(a.job.diagnosed)
	assert_eq(g.scanner.state, Scanner.State.FLOOR)
	# ...and goes to collect car B while P1 picks the scanner up and finishes
	var collect_b := func() -> void:
		await TestFlow.collect(p2, b_car)
	collect_b.call()
	assert_true(await p1.walk_path([Vector3(around, 0, -3.7), Vector3(around, 0, -0.6), g.scanner.global_position + Vector3(0, 0, 0.5)], 0.5), "P1 walks round to the dropped scanner")
	await p1.tap("pickup")
	assert_eq(p1.m.carrying, g.scanner, "either mechanic can use the tool")
	assert_true(await p1.walk_to(a.global_position + Vector3(0.6, 0, a.width * 0.5 + 0.45)))
	assert_eq(a.job.diagnose_progress, kept, "progress stayed with the car")
	await p1.tap("interact")
	assert_true(await p1.until(func() -> bool: return a.job.diagnosed, 300), "P1 finished P2's scan")
	assert_true(await p2.until(func() -> bool: return p2.m.state == Mechanic.State.DRIVING and p2.m.car == b_car, 200), "P2 is driving car B at the same time")
	assert_true(b_car.job.collected)
	assert_eq(g.round.score, 0)
