extends TestCase


func _q() -> CustomerQueue:
	var c := RoundConfig.new()
	c.first_arrival_delay = 1.0
	c.arrival_interval = 5.0
	c.max_waiting = 3
	return CustomerQueue.new(c)


func test_empty_at_start_then_gradual_arrivals() -> void:
	var q := _q()
	assert_true(q.waiting.is_empty())
	assert_eq(q.update(0.5), -1)
	var a := q.update(0.6)
	assert_gt(a, 0)
	assert_eq(q.update(4.0), -1, "next one only after the interval")
	assert_gt(q.update(1.1), 0)
	assert_eq(q.waiting.size(), 2)


func test_queue_never_exceeds_max_and_waits_for_room() -> void:
	var q := _q()
	for i in 20:
		q.update(5.0)
	assert_eq(q.waiting.size(), 3)
	q.try_admit(true)
	assert_eq(q.waiting.size(), 2)
	assert_gt(q.update(0.01), 0, "a held-back arrival comes as soon as there is room")


func test_spawn_blocked_until_clear() -> void:
	var q := _q()
	assert_eq(q.update(2.0, false), -1)
	assert_gt(q.update(0.01, true), 0)


func test_fifo_admission_only_when_clear_and_collected() -> void:
	var q := _q()
	var a := q.update(1.1)
	var b := q.update(5.0)
	assert_eq(q.try_admit(false), -1, "intake occupied")
	assert_eq(q.try_admit(true), a, "front car first")
	assert_eq(q.slot_of(b), 0)
	assert_eq(q.try_admit(true), -1, "previous intake car not collected yet")
	q.notify_collected(a)
	assert_eq(q.try_admit(true), b)


func test_reset_empties_queue() -> void:
	var q := _q()
	q.update(1.1)
	q.try_admit(true)
	q.reset()
	assert_true(q.waiting.is_empty())
	assert_eq(q.intake_id, -1)
