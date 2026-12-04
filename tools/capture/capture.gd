extends SceneTree
## Screenshot tool (not part of the game): renders the garage scene at a fixed
## vignette time, optionally from a close-up camera.
## godot --path . -s res://tools/capture/capture.gd -- <out.png> <time> [cam_x cam_y cam_z look_x look_y look_z fov]

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var time := float(a[1]) if a.size() > 1 else 4.0
	var scene: Node3D = (load("res://scenes/garage.tscn") as PackedScene).instantiate()
	get_root().add_child(scene)
	var vig: GarageVignette = scene.get_node("Vignette")
	vig.time_override = time
	if a.size() >= 9:
		var cam: Camera3D = scene.get_node("GameplayCamera")
		var pos := Vector3(float(a[2]), float(a[3]), float(a[4]))
		var look := Vector3(float(a[5]), float(a[6]), float(a[7]))
		cam.fov = float(a[8])
		cam.look_at_from_position(pos, look)
	for i in 40:
		await process_frame
	get_root().get_texture().get_image().save_png(out)
	print("saved ", out)
	quit()
