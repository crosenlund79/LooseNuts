extends TestCase


func test_step_order() -> void:
	var j := ServiceJob.new(1)
	assert_eq(j.next_step(false), ServiceJob.Step.COLLECT)
	j.collected = true
	assert_eq(j.next_step(false), ServiceJob.Step.ANALYSIS)
	j.add_diagnose(1.0)
	assert_eq(j.next_step(false), ServiceJob.Step.LIFT_UP)
	assert_eq(j.next_step(true), ServiceJob.Step.OIL_CHANGE)
	j.add_oil(1.0)
	assert_eq(j.next_step(true), ServiceJob.Step.LIFT_DOWN)
	assert_eq(j.next_step(false), ServiceJob.Step.DELIVER)
	assert_true(j.mark_delivered())
	assert_eq(j.next_step(false), ServiceJob.Step.DONE)


func test_progress_accumulates_and_reports_completion_once() -> void:
	var j := ServiceJob.new(1)
	assert_false(j.add_diagnose(0.4))
	assert_false(j.add_diagnose(0.4))
	assert_true(j.add_diagnose(0.4))
	assert_eq(j.diagnose_progress, 1.0)
	assert_false(j.add_diagnose(0.4))


func test_oil_change_needs_diagnosis() -> void:
	var j := ServiceJob.new(1)
	assert_false(j.add_oil(1.0))
	assert_eq(j.oil_progress, 0.0)
	j.add_diagnose(1.0)
	assert_true(j.add_oil(1.0))


func test_missing_steps_and_delivery_guard() -> void:
	var j := ServiceJob.new(1)
	assert_eq(j.missing_steps().size(), 2)
	assert_false(j.mark_delivered())
	j.add_diagnose(1.0)
	assert_eq(j.missing_steps(), [ServiceJob.Step.OIL_CHANGE])
	j.add_oil(1.0)
	assert_true(j.missing_steps().is_empty())
	assert_true(j.mark_delivered())
	assert_false(j.mark_delivered(), "exactly once")
