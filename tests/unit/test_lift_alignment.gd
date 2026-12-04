extends TestCase

const C := Vector3(3.5, 0.0, -2.3)


func test_centered_and_straight_is_ok() -> void:
	var a := Lift.alignment(C, PI * 0.5, C)
	assert_true(a["ok"])


func test_forgiving_offsets_and_angles() -> void:
	assert_true(Lift.alignment(C + Vector3(1.2, 0, 0.6), PI * 0.5 + deg_to_rad(25.0), C)["ok"])
	assert_true(Lift.alignment(C, -PI * 0.5 + deg_to_rad(-20.0), C)["ok"], "reversed onto the lift")
	var b := Lift.alignment(C, -PI * 0.5, C)
	assert_almost_eq(b["yaw"], -PI * 0.5, 0.001)


func test_too_far_or_crooked() -> void:
	assert_false(Lift.alignment(C + Vector3(2.5, 0, 0), PI * 0.5, C)["ok"])
	assert_false(Lift.alignment(C + Vector3(0, 0, 1.3), PI * 0.5, C)["ok"])
	assert_false(Lift.alignment(C, 0.0, C)["ok"], "sideways")
