extends GutTest
## The mission map scene: the company car drives along the road between
## destinations, stops at locked ones, and only starts playable jobs.

var map: MissionMap
var p: Progress


func before_each() -> void:
	p = Progress.new(load("res://config/progression.tres") as ProgressionConfig)


func after_each() -> void:
	if is_instance_valid(map):
		map.get_parent().remove_child(map)
		map.free()


func _make(dest := "") -> void:
	map = MissionMap.new()
	map.build_views = false
	map.setup(p, dest, "")
	get_tree().root.add_child(map)
	await get_tree().process_frame


func test_world_has_every_destination_on_the_road() -> void:
	await _make()
	assert_eq(map.world.stop_offsets.size(), 6)
	for i in 6:
		var b := map.world.building_xforms[i].origin
		assert_gt(map.world.distance_to_road(b.x, b.z), MapWorld.ROAD_HALF + 3.0, "building %d is off the road" % i)
		assert_eq(map.world.height_at(b.x, b.z), 0.0, "on flat ground")
		if i > 0:
			assert_gt(map.world.stop_offsets[i], map.world.stop_offsets[i - 1], "road order")
	assert_not_null(map.world.get_node_or_null("Building_rustys"))
	assert_eq(map.car.global_position.distance_to(map.world.lane_point(map.world.stop_offsets[0], 1.0)), 0.0)


func test_locked_destination_keeps_the_car_home() -> void:
	await _make()
	map.press_destination(1)
	for i in 30:
		await get_tree().process_frame
	assert_true(map.arrived())
	assert_eq(map.nav.destination().id, "rustys")
	assert_true(map.message.contains("Downtown Motors opens at 2 stars"))


func test_car_drives_to_the_next_destination() -> void:
	p.record("rustys", "junkers", 600, 3)
	await _make()
	var start := map.car.global_position
	map.press_destination(1)
	var moved := 0.0
	var max_speed := 0.0
	for i in 600:
		await get_tree().process_frame
		moved = maxf(moved, map.car.global_position.distance_to(start))
		max_speed = maxf(max_speed, absf(map.car_speed))
		if map.arrived():
			break
	assert_true(map.arrived(), "arrived")
	assert_almost_eq(map.car_offset, map.world.stop_offsets[1], 0.05)
	assert_gt(moved, 10.0, "physically drove along the road")
	assert_gt(max_speed, 5.0)
	assert_eq(map.nav.destination().id, "downtown")


func test_start_job_only_when_playable() -> void:
	await _make()
	var started := []
	map.start_job.connect(func(d: DestinationDef, c: VehicleClassDef) -> void: started.append([d.id, c.id]))
	map.press_class(1)          # everyday cars: no cars yet
	map.press_start()
	assert_false(map.leaving)
	assert_true(map.message.contains("No cars yet"))
	map.press_class(-1)
	map.press_start()
	assert_true(map.leaving)
	for i in 120:
		await get_tree().process_frame
		if not started.is_empty():
			break
	assert_eq(started, [["rustys", "junkers"]])
