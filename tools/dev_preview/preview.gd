extends SceneTree
## Dev-only turntable preview: renders one generated model to a PNG.
## godot --path . -s res://tools/dev_preview/preview.gd -- <model.glb> <out.png> [yaw_deg] [dist] [height]

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var model_path: String = a[0]
	var out: String = a[1]
	var yaw := float(a[2]) if a.size() > 2 else 25.0
	var dist := float(a[3]) if a.size() > 3 else 2.4
	var height := float(a[4]) if a.size() > 4 else 0.6
	var root := Node3D.new()
	get_root().add_child(root)
	var inst: Node3D = (load(model_path) as PackedScene).instantiate()
	root.add_child(inst)
	GarageMaterials.dress(inst)
	var aabb := AABB()
	var first := true
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		aabb = b if first else aabb.merge(b)
		first = false
	var c := aabb.get_center()
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new(); pm.size = Vector2(30, 30); floor.mesh = pm
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color(0.82, 0.8, 0.77); fm.roughness = 0.9; floor.material_override = fm
	floor.position.y = aabb.position.y
	root.add_child(floor)
	var cam := Camera3D.new()
	cam.fov = 30
	root.add_child(cam)
	var r := deg_to_rad(yaw)
	cam.position = c + Vector3(sin(r) * dist, height, cos(r) * dist)
	cam.look_at(c)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.shadow_enabled = true
	sun.light_energy = 1.4
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_angular_distance = 3.0
	root.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20, -140, 0)
	fill.light_energy = 0.35
	fill.light_color = Color(0.7, 0.8, 1.0)
	root.add_child(fill)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.62, 0.7)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.78, 0.85)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.ssao_enabled = true
	we.environment = e
	root.add_child(we)
	for i in 12:
		await process_frame
	get_root().get_texture().get_image().save_png(out)
	print("saved ", out)
	quit()
