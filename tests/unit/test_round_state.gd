extends TestCase


func _cfg() -> RoundConfig:
	var c := RoundConfig.new()
	c.duration = 10.0
	return c


func _done_job(id := 1) -> ServiceJob:
	var j := ServiceJob.new(id)
	j.collected = true
	j.add_diagnose(1.0)
	j.add_oil(1.0)
	return j


func test_defaults_match_playtest_values() -> void:
	var c := load("res://config/round_config.tres") as RoundConfig
	assert_eq(c.duration, 300.0)
	assert_eq(c.points_per_delivery, 100)
	assert_eq(c.star_thresholds, PackedInt32Array([200, 400, 600]))


func test_timer_counts_down_and_ends_once() -> void:
	var r := RoundState.new(_cfg())
	r.start()
	assert_false(r.tick(9.0))
	assert_almost_eq(r.time_left, 1.0, 0.001)
	assert_true(r.tick(2.0), "ends on this tick")
	assert_true(r.ended)
	assert_false(r.tick(1.0), "only reports the end once")
	assert_eq(r.time_left, 0.0)


func test_award_once_per_vehicle() -> void:
	var r := RoundState.new(_cfg())
	r.start()
	var j := _done_job()
	assert_eq(r.award_delivery(j), 100)
	assert_eq(r.award_delivery(j), 0, "second award for the same car")
	assert_eq(r.score, 100)
	assert_eq(r.delivered, 1)


func test_incomplete_job_scores_nothing() -> void:
	var r := RoundState.new(_cfg())
	r.start()
	var j := ServiceJob.new(2)
	j.add_diagnose(1.0)
	assert_eq(r.award_delivery(j), 0)
	assert_false(j.delivered)
	assert_eq(r.score, 0)


func test_no_points_after_round_end() -> void:
	var r := RoundState.new(_cfg())
	r.start()
	r.tick(20.0)
	assert_eq(r.award_delivery(_done_job()), 0)


func test_stars() -> void:
	var th := PackedInt32Array([200, 400, 600])
	assert_eq(RoundState.stars_for(0, th), 0)
	assert_eq(RoundState.stars_for(199, th), 0)
	assert_eq(RoundState.stars_for(200, th), 1)
	assert_eq(RoundState.stars_for(400, th), 2)
	assert_eq(RoundState.stars_for(600, th), 3)
	assert_eq(RoundState.stars_for(1000, th), 3)


func test_start_resets_everything() -> void:
	var r := RoundState.new(_cfg())
	r.start()
	r.award_delivery(_done_job())
	r.tick(20.0)
	r.start()
	assert_eq(r.score, 0)
	assert_eq(r.delivered, 0)
	assert_eq(r.time_left, 10.0)
	assert_true(r.running)
	assert_false(r.ended)
