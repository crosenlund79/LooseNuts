extends TestCase


func test_slips_only_when_fast_in_oil_and_not_immune() -> void:
	assert_true(SlipRules.should_slip(true, 4.0, 0.0))
	assert_false(SlipRules.should_slip(false, 4.0, 0.0), "dry floor")
	assert_false(SlipRules.should_slip(true, 1.5, 0.0), "tiptoeing is safe")
	assert_false(SlipRules.should_slip(true, 4.0, 0.5), "just got up: immune")


func test_downtime_is_short() -> void:
	assert_lt(SlipRules.downtime(), 3.0)
	assert_gt(SlipRules.IMMUNE_TIME, 1.5)
