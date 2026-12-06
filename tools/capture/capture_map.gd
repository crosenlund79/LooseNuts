extends SceneTree
## Dev-only: renders the mission map to a PNG for docs/screenshots.
##   godot --path . -s res://tools/capture/capture_map.gd -- <out.png> <stage> [frames]
## Stages: start (fresh save), progress (some stars), travel (mid-drive), late (most unlocked)


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage: String = a[1] if a.size() > 1 else "start"
	var frames := int(a[2]) if a.size() > 2 else 120
	var cfg := load("res://config/progression.tres") as ProgressionConfig
	var p := Progress.new(cfg)
	var dest := "rustys"
	match stage:
		"progress", "travel":
			p.record("rustys", "junkers", 420, 2)
			p.record("downtown", "junkers", 250, 1)
			p.record("pitstop", "junkers", 610, 3)
			dest = "downtown"
		"late":
			for d in ["rustys", "downtown", "pitstop", "heritage", "turbo"]:
				p.record(d, "junkers", 650, 3)
			p.record("rustys", "muscle", 300, 1)
			dest = "turbo"
	var m := MissionMap.new()
	m.setup(p, dest, "junkers")
	get_root().add_child(m)
	if stage == "travel":
		for i in 10:
			await process_frame
		m.press_destination(1)
		frames = 75
	if stage == "late":
		for i in 5:
			await process_frame
		m.press_class(1)
		m.press_class(1)
	for i in frames:
		await process_frame
	get_root().get_texture().get_image().save_png(out)
	print("saved ", out)
	quit()
