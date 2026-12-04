extends TestCase


func test_accelerates_to_top_speed() -> void:
	var s := 0.0
	for i in 120:
		s = ArcadeDrive.step_speed(s, 1.0, 0.0, 1.0 / 60.0)
	assert_almost_eq(s, ArcadeDrive.MAX_FORWARD, 0.01)


func test_brake_then_reverse() -> void:
	var s := 5.0
	s = ArcadeDrive.step_speed(s, 0.0, 1.0, 0.1)
	assert_lt(s, 5.0)
	assert_gt(s, 0.0, "brakes before reversing")
	for i in 200:
		s = ArcadeDrive.step_speed(s, 0.0, 1.0, 1.0 / 60.0)
	assert_almost_eq(s, -ArcadeDrive.MAX_REVERSE, 0.01)


func test_coasts_to_stop() -> void:
	var s := 3.0
	for i in 120:
		s = ArcadeDrive.step_speed(s, 0.0, 0.0, 1.0 / 60.0)
	assert_eq(s, 0.0)


func test_steering_direction() -> void:
	# facing +X (yaw 90deg), steering right should turn towards +Z (yaw decreases)
	assert_lt(ArcadeDrive.yaw_rate(4.0, 1.0), 0.0)
	assert_gt(ArcadeDrive.yaw_rate(-2.0, 1.0), 0.0, "reversing swings the other way")
	assert_eq(ArcadeDrive.yaw_rate(0.0, 1.0), 0.0, "no spinning on the spot")
	assert_lt(ArcadeDrive.yaw_rate(0.0, 1.0, 1.0), 0.0, "but a little steering at a crawl")


func test_forward_vector() -> void:
	var f := ArcadeDrive.forward_of(PI * 0.5)
	assert_almost_eq(f.x, 1.0, 0.0001)
	assert_almost_eq(f.z, 0.0, 0.0001)
