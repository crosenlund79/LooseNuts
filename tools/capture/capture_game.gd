extends SceneTree
## Screenshot tool for the playable game (not part of the game).  Stages a
## representative moment, lets it run briefly and saves the window.
## godot --path . --fixed-fps 60 --resolution 1920x1080 -s res://tools/capture/capture_game.gd -- <out.png> <stage> [frames]
## stages: start | busy | slip | end | deliver; prefix "ctx_" (e.g. ctx_busy,
## ctx_end) to stage it as a mission-map job with branded customer cars

var game: LooseNutsGame


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage: String = a[1] if a.size() > 1 else "busy"
	var ctx := stage.begins_with("ctx_")
	stage = stage.trim_prefix("ctx_")
	var frames := int(a[2]) if a.size() > 2 else 30
	var cfg := (load("res://config/round_config.tres") as RoundConfig).duplicate() as RoundConfig
	cfg.rng_seed = 7
	game = (load("res://scenes/game.tscn") as PackedScene).instantiate()
	game.config = cfg
	if ctx:
		var pc := load("res://config/progression.tres") as ProgressionConfig
		game.context = RoundContext.from_defs(pc.destination("downtown"), pc.vehicle_class("muscle"))
		game.context.previous_best = 300
		game.context.result = {"new_best": true, "stars_gained": 1, "unlocked": ["d:pitstop"], "score": 400, "stars": 2}
	get_root().add_child(game)
	await process_frame
	match stage:
		"busy":
			_stage_busy()
		"slip":
			_stage_busy()
			_stage_slip()
		"end":
			_stage_busy()
			game.round.time_left = 0.05
		"deliver":
			_stage_deliver()
		_:
			pass
	for i in frames:
		await process_frame
	get_root().get_texture().get_image().save_png(out)
	print("saved ", out)
	quit()


func _car(id: int, kind: String, paint: Color, pos: Vector3, yaw := PI * 0.5) -> Vehicle:
	var v := Vehicle.new()
	v.setup(kind, paint, ServiceJob.new(id), BrandCatalog.pick_for_kind(kind, RandomNumberGenerator.new(), ""))
	v.fx = game.fx
	game.world.add_child(v)
	v.global_position = pos
	v.yaw = yaw
	v.rotation.y = yaw
	v.set_mode(Vehicle.Mode.PARKED)
	v.job.collected = true
	game.cars.append(v)
	return v


func _stage_busy() -> void:
	game.queue.first_delay = 9999.0
	game.queue.reset()
	game.round.time_left = 187.0
	game.round.score = 200
	game.round.delivered = 2
	# waiting customers outside + one in the intake
	for i in 2:
		var q := _car(20 + i, ["coupe", "bubble"][i], Vehicle.PAINTS[["coupe", "bubble"][i]][i + 1], Vector3(Layout.QUEUE_SLOTS[i], 0, Layout.LANE_Z))
		q.set_mode(Vehicle.Mode.AUTOPILOT)
		q.auto_target_x = Layout.QUEUE_SLOTS[i]
		q.job.collected = false
		game.queue.waiting.append(20 + i)
	var intake := _car(10, "bubble", Vehicle.PAINTS["bubble"][1], Vector3(Layout.INTAKE_STOP_X, 0, Layout.LANE_Z))
	intake.job.collected = false
	game.queue.intake_id = 10
	# analysis bay: P2 scanning a coupe
	var bay := _car(11, "coupe", Vehicle.PAINTS["coupe"][1], Layout.ANALYSIS_CENTER + Vector3(0, 0, 0.05))
	bay.job.diagnose_progress = 0.55
	var m2 := game.mechanics[1]
	m2.global_position = bay.global_position + Vector3(0.2, 0, 1.55)
	game.scanner.pick_up(m2)
	m2.carrying = game.scanner
	m2.work = "scan"
	m2.work_car = bay
	m2.facing = PI
	m2.state = Mechanic.State.WORKING
	# lift: raised car, P1 changing the oil underneath
	var lifted := _car(12, "bubble", Vehicle.PAINTS["bubble"][0], Layout.LIFT_CENTER)
	lifted.job.diagnosed = true
	lifted.job.diagnose_progress = 1.0
	lifted.job.oil_progress = 0.45
	game.lift.car = lifted
	lifted.on_lift = true
	lifted.set_mode(Vehicle.Mode.LIFT)
	game.lift.state = Lift.State.UP
	game.lift.height = Lift.RAISE_HEIGHT
	game.lift._caddy_t = 1.0
	var m1 := game.mechanics[0]
	m1.global_position = Layout.LIFT_CENTER + Vector3(-0.3, 0, 0.45)
	m1.work = "oil"
	m1.work_car = lifted
	m1.facing = 0.0
	m1.state = Mechanic.State.WORKING
	game.lift.draining = 1.0
	# an earlier spill and a finished car waiting to leave
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	game.spills.add_spill(Layout.LIFT_CENTER + Vector3(-1.6, 0, 2.4), rng)
	var done := _car(13, "coupe", Vehicle.PAINTS["coupe"][0], Vector3(1.0, 0, 1.35), PI * 0.5)
	done.job.diagnosed = true
	done.job.oil_changed = true


func _stage_slip() -> void:
	var m2 := game.mechanics[1]
	game.scanner.drop(Layout.LIFT_CENTER + Vector3(-0.4, 0, 3.0))
	m2.carrying = null
	m2.work = ""
	m2.global_position = Layout.LIFT_CENTER + Vector3(-1.6, 0, 2.4)
	m2.velocity = Vector3(4.0, 0, 0)
	m2.state = Mechanic.State.FREE
	m2.slip()


func _stage_deliver() -> void:
	game.round.time_left = 61.0
	var v := _car(30, "bubble", Vehicle.PAINTS["bubble"][3], Vector3(6.0, 0, Layout.LANE_Z))
	v.job.diagnosed = true
	v.job.oil_changed = true
	var m1 := game.mechanics[0]
	m1.car = v
	v.set_driver(m1)
	m1.visual.visible = false
	m1._set_collisions(false)       # as enter_car() does
	m1.state = Mechanic.State.DRIVING
	m1.input.override = InputFrame.new()
	m1.input.override.throttle = 1.0
