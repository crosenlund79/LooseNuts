extends GutTest
## Progression rules: thresholds, per-job best scores and stars, improvements
## only, unavailable classes, and the guarantee that progression never blocks.

const CFG := "res://config/progression.tres"


func _cfg() -> ProgressionConfig:
	return (load(CFG) as ProgressionConfig).duplicate(true) as ProgressionConfig


func _ids(arr: Array) -> Array:
	return arr.map(func(x: Resource) -> String: return x.id)


func test_default_destinations_and_thresholds() -> void:
	var c := _cfg()
	assert_eq(_ids(c.destinations), ["rustys", "downtown", "pitstop", "heritage", "turbo", "million"])
	assert_eq(c.destinations.map(func(d: DestinationDef) -> int: return d.stars_required), [0, 2, 5, 8, 11, 14])
	assert_eq(c.destinations[5].display_name, "Million Dollar Motors")
	for d in c.destinations:
		assert_true(d.interior_is_placeholder, "%s reuses the first workshop (placeholder)" % d.id)


func test_default_vehicle_classes() -> void:
	var c := _cfg()
	assert_eq(_ids(c.vehicle_classes), ["junkers", "everyday", "muscle", "classics", "sports", "hypercars"])
	assert_eq(c.vehicle_classes.map(func(v: VehicleClassDef) -> int: return v.stars_required), [0, 3, 6, 9, 12, 15])
	var available := c.vehicle_classes.filter(func(v: VehicleClassDef) -> bool: return v.is_available())
	assert_eq(_ids(available), ["junkers", "muscle"], "only classes with real cars are available")
	for v in c.vehicle_classes:
		for k in v.car_kinds:
			assert_true(Vehicle.MODELS.has(k), "%s uses a real car model" % v.id)


func test_default_config_is_not_blocked() -> void:
	var c := _cfg()
	assert_eq(c.blocking_problems().size(), 0, str(c.blocking_problems()))
	assert_eq(c.destination_requirement("million"), 14)
	assert_eq(c.class_requirement("muscle"), 6)


func test_unavailable_class_is_locked_whatever_the_stars() -> void:
	var p := Progress.new(_cfg())
	for d in ["rustys", "downtown", "pitstop", "heritage", "turbo", "million"]:
		p.record(d, "junkers", 999, 3)
		p.record(d, "muscle", 999, 3)
	assert_eq(p.total_stars(), 36)
	assert_false(p.is_class_unlocked("everyday"))
	assert_eq(p.class_lock_reason("everyday"), "No cars yet")
	assert_false(p.can_play("rustys", "hypercars"))


func test_stars_are_sum_of_best_per_job() -> void:
	var p := Progress.new(_cfg())
	assert_eq(p.total_stars(), 0)
	assert_true(p.can_play("rustys", "junkers"))
	assert_false(p.is_destination_unlocked("downtown"))
	var r := p.record("rustys", "junkers", 420, 2)
	assert_true(r["new_best"])
	assert_eq(r["stars_gained"], 2)
	assert_eq(r["unlocked"], ["d:downtown"])
	assert_eq(p.total_stars(), 2)
	p.record("downtown", "junkers", 200, 1)
	assert_eq(p.total_stars(), 3)
	assert_eq(p.best_score("rustys", "junkers"), 420)


func test_only_improvements_add_stars() -> void:
	var p := Progress.new(_cfg())
	p.record("rustys", "junkers", 420, 2)
	var worse := p.record("rustys", "junkers", 100, 0)
	assert_false(worse["new_best"])
	assert_eq(worse["stars_gained"], 0)
	assert_eq(p.best_score("rustys", "junkers"), 420, "the best is kept")
	assert_eq(p.best_stars("rustys", "junkers"), 2)
	var same_stars := p.record("rustys", "junkers", 500, 2)
	assert_true(same_stars["new_best"], "higher score is a new best")
	assert_eq(same_stars["stars_gained"], 0, "but earns no new stars")
	var better := p.record("rustys", "junkers", 700, 3)
	assert_eq(better["stars_gained"], 1)
	assert_eq(p.total_stars(), 3, "replaying never double-counts")


func test_unlock_order_with_default_thresholds() -> void:
	var p := Progress.new(_cfg())
	p.record("rustys", "junkers", 600, 3)
	assert_true(p.is_destination_unlocked("downtown"))
	assert_false(p.is_class_unlocked("muscle"))
	p.record("downtown", "junkers", 600, 3)
	assert_true(p.is_destination_unlocked("pitstop"))
	assert_true(p.is_class_unlocked("muscle"), "6 stars")
	assert_eq(p.class_lock_reason("muscle"), "")


func test_record_rejects_unknown_jobs_and_clamps() -> void:
	var p := Progress.new(_cfg())
	var r := p.record("narnia", "junkers", 999, 3)
	assert_eq(r["stars_gained"], 0)
	assert_push_warning("unknown job")
	p.record("rustys", "junkers", -50, 9)
	assert_eq(p.best_stars("rustys", "junkers"), 3)
	assert_eq(p.best_score("rustys", "junkers"), 0)


func test_save_data_roundtrip_and_bad_values() -> void:
	var p := Progress.new(_cfg())
	p.record("rustys", "junkers", 420, 2)
	var q := Progress.new(_cfg())
	q.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	assert_eq(q.best_score("rustys", "junkers"), 420)
	assert_eq(q.total_stars(), 2)
	q.from_dict({"best": {"rustys|junkers": {"score": "x", "stars": 99}, "bad": 5, "old|job": {"score": 10, "stars": 3}}})
	assert_eq(q.best_stars("rustys", "junkers"), 3, "stars clamped")
	assert_eq(q.total_stars(), 3, "unknown jobs are kept but don't count")
	q.from_dict({"best": "nonsense"})
	assert_eq(q.total_stars(), 0)


## Plays greedily (3 stars on every playable job) until nothing new unlocks.
func _reaches_everything(c: ProgressionConfig) -> bool:
	var p := Progress.new(c)
	for _i in 100:
		var changed := false
		for d in c.destinations:
			for v in c.vehicle_classes:
				if p.can_play(d.id, v.id) and p.best_stars(d.id, v.id) < 3:
					p.record(d.id, v.id, 1000, 3)
					changed = true
		if not changed:
			break
	for d in c.destinations:
		if not p.is_destination_unlocked(d.id):
			return false
	for v in c.vehicle_classes:
		if v.is_available() and not p.is_class_unlocked(v.id):
			return false
	return true


func test_default_progression_reaches_everything() -> void:
	assert_true(_reaches_everything(_cfg()))


func test_impossible_thresholds_are_lowered_not_blocking() -> void:
	var c := _cfg()
	c.destinations[1].stars_required = 50          # more than one job can give
	c.destinations[5].stars_required = 999
	c.vehicle_classes[2].stars_required = 400      # muscle
	assert_gt(c.blocking_problems().size(), 0, "the config is reported")
	assert_lt(c.destination_requirement("downtown"), 50, "lowered to what is reachable")
	assert_lt(c.class_requirement("muscle"), 400)
	assert_true(_reaches_everything(c))


func test_no_free_start_is_repaired() -> void:
	var c := _cfg()
	c.destinations[0].stars_required = 5
	c.vehicle_classes[0].stars_required = 4
	var free_dest := c.destinations.filter(func(d: DestinationDef) -> bool: return c.destination_requirement(d.id) == 0)
	assert_gt(free_dest.size(), 0, "somewhere is open from the start")
	assert_eq(c.class_requirement("junkers"), 0, "the only class with free start")
	assert_true(_reaches_everything(c))


func test_random_configs_never_block() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for _n in 40:
		var c := _cfg()
		for d in c.destinations:
			d.stars_required = rng.randi_range(0, 60)
		for v in c.vehicle_classes:
			v.stars_required = rng.randi_range(0, 60)
			if rng.randf() < 0.4:
				v.car_kinds = PackedStringArray()
		if c.max_total_stars() == 0:
			c.vehicle_classes[0].car_kinds = PackedStringArray(["bubble"])
		assert_true(_reaches_everything(c))
