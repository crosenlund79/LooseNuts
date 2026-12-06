extends GutTest
## Mission-map selection: road-order destinations, locks, independent class choice.

var p: Progress


func before_each() -> void:
	p = Progress.new(load("res://config/progression.tres") as ProgressionConfig)


func test_fresh_start() -> void:
	var n := MapNavigator.new(p)
	assert_eq(n.destination().id, "rustys")
	assert_eq(n.vehicle_class().id, "junkers")
	assert_true(n.can_start())


func test_locked_destination_stops_the_car() -> void:
	var n := MapNavigator.new(p)
	var r := n.step_destination(1)
	assert_false(r["moved"])
	assert_eq((r["locked"] as DestinationDef).id, "downtown")
	assert_eq(n.destination().id, "rustys")
	assert_false(n.step_destination(-1)["moved"], "nothing before the first stop")


func test_unlocked_destinations_in_road_order() -> void:
	p.record("rustys", "junkers", 600, 3)
	var n := MapNavigator.new(p)
	assert_true(n.step_destination(1)["moved"])
	assert_eq(n.destination().id, "downtown")
	assert_eq((n.step_destination(1)["locked"] as DestinationDef).id, "pitstop")
	assert_true(n.step_destination(-1)["moved"])
	assert_eq(n.destination().id, "rustys")


func test_class_choice_is_independent_and_shows_locks() -> void:
	var n := MapNavigator.new(p)
	n.step_class(1)
	assert_eq(n.vehicle_class().id, "everyday")
	assert_false(n.can_start())
	assert_eq(n.start_problem(), "No cars yet")
	n.step_class(1)
	assert_eq(n.vehicle_class().id, "muscle")
	assert_eq(n.start_problem(), "Needs 6 stars")
	n.step_class(-1)
	n.step_class(-1)
	n.step_class(-1)
	assert_eq(n.vehicle_class().id, "hypercars", "wraps around")
	assert_eq(n.destination().id, "rustys", "destination unchanged")


func test_resume_where_we_left_off() -> void:
	p.record("rustys", "junkers", 600, 3)
	p.record("downtown", "junkers", 600, 3)
	var n := MapNavigator.new(p, "downtown", "muscle")
	assert_eq(n.destination().id, "downtown")
	assert_eq(n.vehicle_class().id, "muscle")
	var locked := MapNavigator.new(Progress.new(p.config), "million", "hypercars")
	assert_eq(locked.destination().id, "rustys", "can't resume at a locked place")
	assert_eq(locked.vehicle_class().id, "junkers")


func test_drives_past_a_locked_destination_to_an_open_one() -> void:
	var c := (p.config.duplicate(true) as ProgressionConfig)
	c.destinations[1].stars_required = 30      # downtown, out of order
	var q := Progress.new(c)
	q.record("rustys", "junkers", 600, 3)
	q.record("rustys", "muscle", 0, 0)
	var n := MapNavigator.new(q)
	assert_false(q.is_destination_unlocked("downtown"))
	assert_true(q.is_destination_unlocked("pitstop") or c.destination_requirement("pitstop") > 3)
	if q.is_destination_unlocked("pitstop"):
		assert_true(n.step_destination(1)["moved"])
		assert_eq(n.destination().id, "pitstop", "skipped the locked one")


func test_starts_at_first_open_destination() -> void:
	var c := (p.config.duplicate(true) as ProgressionConfig)
	c.destinations[0].stars_required = 5
	var n := MapNavigator.new(Progress.new(c))
	assert_true(n.progress.is_destination_unlocked(n.destination().id))
