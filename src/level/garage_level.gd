class_name GarageLevel
extends Node3D
## Builds the static gameplay garage: lighting, walls, floor markings, props,
## signage, the outside lanes and every static collider.  Moving equipment
## (lift, scanner, gate, cars, mechanics) is created by the game itself.

const MODELS := "res://assets/models/"
const SHADERS := "res://assets/shaders/"

## Counter on the "SECONDS WITHOUT AN ACCIDENT" board (updated by the game).
var accident_label: Label3D
var clock: Node3D
var _font: FontVariation


func _ready() -> void:
	_font = FontVariation.new()
	_font.base_font = ThemeDB.fallback_font
	_font.variation_embolden = 1.1
	_build_environment()
	_build_shell()
	_build_exterior()
	_build_props()
	_build_signs()
	_build_clock()
	_build_fences()
	GarageMaterials.dress(self)


func _process(_delta: float) -> void:
	if clock:
		var t := Time.get_ticks_msec() / 1000.0
		var mins := 52.0 + t / 60.0 * 2.0
		_hand(clock.get_node("MinuteHand"), mins / 60.0 * TAU, 0.09)
		_hand(clock.get_node("HourHand"), (4.0 + mins / 60.0) / 12.0 * TAU, 0.06)


# ------------------------------------------------------------------ helpers

func model(file: String, pos: Vector3, rot_deg := Vector3.ZERO, scl := 1.0, parent: Node = self) -> Node3D:
	var n: Node3D = (load(MODELS + file + ".glb") as PackedScene).instantiate()
	n.position = pos
	n.rotation_degrees = rot_deg
	n.scale = Vector3.ONE * scl
	parent.add_child(n)
	return n


func _shader_mat(file: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SHADERS + file)
	return m


func _box(size: Vector3, pos: Vector3, mat: Material, parent: Node = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.position = pos
	mi.material_override = mat
	parent.add_child(mi)
	return mi


static func std(col: Color, rough := 0.6, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


## Static box collider (centre `pos`, rotated about Y by `yaw_deg`).
func collider(size: Vector3, pos: Vector3, layer := Layout.L_WORLD, yaw_deg := 0.0) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.collision_layer = layer
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	sb.position = pos
	sb.rotation_degrees.y = yaw_deg
	add_child(sb)
	return sb


## A prop with a box collider of footprint (sx, sz) centred on it.
func solid(file: String, pos: Vector3, yaw := 0.0, footprint := Vector2(0.6, 0.6), scl := 1.0, height := 1.2) -> Node3D:
	var n := model(file, pos, Vector3(0, yaw, 0), scl)
	collider(Vector3(footprint.x, height, footprint.y), pos + Vector3(0, height * 0.5, 0), Layout.L_WORLD, yaw)
	return n


func _label(text: String, pos: Vector3, size: int, col: Color, px := 0.0026, rot := Vector3.ZERO, outline := 0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = _font
	l.font_size = size
	l.pixel_size = px
	l.modulate = col
	l.outline_size = outline
	l.outline_modulate = Color(0.1, 0.1, 0.14)
	l.shaded = true
	l.double_sided = false
	l.position = pos
	l.rotation_degrees = rot
	l.line_spacing = -8
	add_child(l)
	return l


# ------------------------------------------------------------------ world

func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.36, 0.6, 0.92)
	sm.sky_horizon_color = Color(0.86, 0.9, 0.95)
	sm.ground_bottom_color = Color(0.42, 0.5, 0.36)
	sm.ground_horizon_color = Color(0.8, 0.84, 0.82)
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.6
	env.ambient_light_sky_contribution = 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.08
	env.ssao_enabled = true
	env.ssao_radius = 0.9
	env.ssao_intensity = 2.0
	env.ssao_power = 1.6
	env.ssao_detail = 0.6
	env.ssil_enabled = true
	env.ssil_radius = 4.0
	env.ssil_intensity = 0.7
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.35
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	env.adjustment_contrast = 1.1
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-58, -150, 0)
	sun.light_color = Color(1.0, 0.92, 0.8)
	sun.light_energy = 1.8
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.light_angular_distance = 2.0
	sun.directional_shadow_max_distance = 40.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_bias = 0.07
	sun.shadow_normal_bias = 2.2
	add_child(sun)

	for p in [Vector3(-5.0, 3.6, -1.0), Vector3(0.0, 3.6, -1.6), Vector3(4.8, 3.6, -1.0), Vector3(-3.0, 3.3, 2.2), Vector3(3.0, 3.3, 2.2)]:
		var o := OmniLight3D.new()
		o.position = p
		o.omni_range = 7.5
		o.omni_attenuation = 1.2
		o.light_energy = 0.42
		o.light_color = Color(1.0, 0.88, 0.7)
		o.light_specular = 0.3
		add_child(o)
	var bounce := DirectionalLight3D.new()
	bounce.rotation_degrees = Vector3(-25, 20, 0)
	bounce.light_color = Color(0.7, 0.8, 1.0)
	bounce.light_energy = 0.28
	bounce.light_specular = 0.15
	add_child(bounce)

	var probe := ReflectionProbe.new()
	probe.position = Vector3(0, 1.8, -0.75)
	probe.size = Vector3(16.6, 4.5, 9.6)
	probe.box_projection = true
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	add_child(probe)


func _build_shell() -> void:
	var fm := _shader_mat("floor_game.gdshader")
	var floor_mi := _box(Vector3(Layout.X1 - Layout.X0 + Layout.WALL_T * 2, 0.3, Layout.Z_FRONT - Layout.Z_BACK + Layout.WALL_T * 2), Vector3(0, -0.15, (Layout.Z_FRONT + Layout.Z_BACK) * 0.5), fm)
	floor_mi.name = "Floor"
	var wall := _shader_mat("wall.gdshader")
	wall.set_shader_parameter("top_y", Layout.WALL_H)
	var low := _shader_mat("wall.gdshader")
	low.set_shader_parameter("top_y", Layout.LOW_WALL_H)
	low.set_shader_parameter("band", 0.4)
	var t := Layout.WALL_T
	# back wall with two windows
	var zb := Layout.Z_BACK - t * 0.5
	var win_xs := [Vector2(-6.9, -5.3), Vector2(0.55, 2.15)]
	var x := Layout.X0 - t
	var win_y := Vector2(1.45, 2.55)
	for w in win_xs:
		_wall(Vector3(w.x - x, Layout.WALL_H, t), Vector3((w.x + x) * 0.5, Layout.WALL_H * 0.5, zb), wall)
		_wall(Vector3(w.y - w.x, win_y.x, t), Vector3((w.x + w.y) * 0.5, win_y.x * 0.5, zb), wall)
		_wall(Vector3(w.y - w.x, Layout.WALL_H - win_y.y, t), Vector3((w.x + w.y) * 0.5, (Layout.WALL_H + win_y.y) * 0.5, zb), wall)
		_window(w, win_y, zb)
		x = w.y
	_wall(Vector3(Layout.X1 + t - x, Layout.WALL_H, t), Vector3((Layout.X1 + t + x) * 0.5, Layout.WALL_H * 0.5, zb), wall)
	# side walls with a door each (left: intake, right: exit)
	for side in [-1.0, 1.0]:
		var wx: float = (Layout.X0 - t * 0.5) if side < 0 else (Layout.X1 + t * 0.5)
		var z0 := Layout.Z_BACK
		var z1 := Layout.Z_FRONT
		_wall(Vector3(t, Layout.WALL_H, Layout.DOOR_Z.x - z0), Vector3(wx, Layout.WALL_H * 0.5, (Layout.DOOR_Z.x + z0) * 0.5), wall)
		_wall(Vector3(t, Layout.WALL_H, z1 - Layout.DOOR_Z.y), Vector3(wx, Layout.WALL_H * 0.5, (Layout.DOOR_Z.y + z1) * 0.5), wall)
		var header := _box(Vector3(t, Layout.WALL_H - Layout.DOOR_H, Layout.DOOR_Z.y - Layout.DOOR_Z.x), Vector3(wx, (Layout.WALL_H + Layout.DOOR_H) * 0.5, (Layout.DOOR_Z.x + Layout.DOOR_Z.y) * 0.5), wall)
		header.name = "DoorHeader"
		var haz := _shader_mat("hazard.gdshader")
		for z in [Layout.DOOR_Z.x + 0.09, Layout.DOOR_Z.y - 0.09]:
			_box(Vector3(t + 0.12, Layout.DOOR_H, 0.18), Vector3(wx, Layout.DOOR_H * 0.5, z), haz)
		_box(Vector3(t + 0.12, 0.16, Layout.DOOR_Z.y - Layout.DOOR_Z.x + 0.36), Vector3(wx, Layout.DOOR_H + 0.08, (Layout.DOOR_Z.x + Layout.DOOR_Z.y) * 0.5), std(Color(0.35, 0.38, 0.42), 0.4, 0.6))
		var drum := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.24
		cm.bottom_radius = 0.24
		cm.height = Layout.DOOR_Z.y - Layout.DOOR_Z.x + 0.2
		drum.mesh = cm
		drum.rotation_degrees = Vector3(90, 0, 0)
		drum.position = Vector3(wx + side * (t * 0.5 + 0.26), Layout.DOOR_H + 0.3, (Layout.DOOR_Z.x + Layout.DOOR_Z.y) * 0.5)
		drum.material_override = std(Color(0.62, 0.66, 0.7), 0.35, 0.5)
		add_child(drum)
	# low front wall (cut-away side facing the camera)
	_wall(Vector3(Layout.X1 - Layout.X0 + t * 2, Layout.LOW_WALL_H, t), Vector3(0, Layout.LOW_WALL_H * 0.5, Layout.Z_FRONT + t * 0.5), low)


func _wall(size: Vector3, pos: Vector3, mat: Material) -> void:
	var b := _box(size, pos, mat)
	b.name = "Wall"
	collider(size, pos)


func _window(wx: Vector2, wy: Vector2, z: float) -> void:
	var frame := std(Color(0.97, 0.95, 0.9), 0.5)
	var wc := Vector3((wx.x + wx.y) * 0.5, (wy.x + wy.y) * 0.5, z)
	var ww := wx.y - wx.x
	var wh := wy.y - wy.x
	var t := Layout.WALL_T + 0.1
	_box(Vector3(ww + 0.16, 0.1, t), wc + Vector3(0, -wh * 0.5, 0), frame)
	_box(Vector3(ww + 0.16, 0.1, t), wc + Vector3(0, wh * 0.5, 0), frame)
	_box(Vector3(0.1, wh, t), wc + Vector3(-ww * 0.5, 0, 0), frame)
	_box(Vector3(0.1, wh, t), wc + Vector3(ww * 0.5, 0, 0), frame)
	_box(Vector3(0.05, wh, 0.06), wc, frame)
	var glass := std(Color(0.75, 0.9, 1.0, 0.28), 0.03)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.emission_enabled = true
	glass.emission = Color(0.6, 0.8, 1.0)
	glass.emission_energy_multiplier = 0.25
	var g := _box(Vector3(ww, wh, 0.02), wc, glass)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_exterior() -> void:
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(110, 60)
	ground.mesh = pm
	ground.position = Vector3(0, -0.012, -2)
	ground.material_override = _shader_mat("ground_game.gdshader")
	ground.name = "Ground"
	add_child(ground)
	# greenery and street furniture (kept clear of both lanes)
	model("prop_tree", Vector3(-11.5, 0, -7.6), Vector3(0, 30, 0), 1.1)
	model("prop_tree", Vector3(12.5, 0, -7.4), Vector3(0, 200, 0), 1.2)
	model("prop_tree", Vector3(-14.5, 0, 3.6), Vector3(0, 100, 0), 1.0)
	model("prop_tree", Vector3(14.0, 0, 3.0), Vector3(0, 10, 0), 1.05)
	model("prop_bush2", Vector3(-9.6, 0, 2.2), Vector3(0, 20, 0))
	model("prop_bush", Vector3(-9.4, 0, -6.6), Vector3(0, 70, 0))
	model("prop_bush", Vector3(9.6, 0, 2.4), Vector3(0, 10, 0), 1.1)
	model("prop_bush2", Vector3(9.8, 0, -6.4), Vector3(0, 40, 0), 0.9)
	model("prop_bush", Vector3(-3.0, 0, 5.6), Vector3(0, 0, 0), 0.9)
	model("prop_bush2", Vector3(3.6, 0, 5.7), Vector3(0, 60, 0), 0.9)
	model("prop_bush", Vector3(0.4, 0, -6.8), Vector3(0, 0, 0), 1.0)
	model("prop_street_lamp", Vector3(-13.8, 0, -4.7), Vector3(0, 90, 0))
	model("prop_street_lamp", Vector3(12.0, 0, -4.7), Vector3(0, -90, 0))
	model("prop_hydrant", Vector3(-10.0, 0, 0.6))
	# the team's company car, parked outside while they work
	var company := CompanyCar.new()
	company.name = "CompanyCar"
	company.position = Vector3(-12.7, 0, 0.9)
	company.rotation_degrees = Vector3(0, 72, 0)
	add_child(company)
	for zc in [-4.65, 0.05]:
		model("prop_cone", Vector3(-9.0, 0, zc), Vector3(0, 30, 0))
		model("prop_cone", Vector3(9.15, 0, zc), Vector3(0, -20, 0))
	# queue sign
	var post := model("prop_sign_white", Vector3(-11.0, 1.55, -4.9), Vector3(0, 0, 0), 0.8)
	post.name = "QueueSign"
	_box(Vector3(0.08, 1.2, 0.08), Vector3(-11.0, 0.6, -4.95), std(Color(0.5, 0.52, 0.56), 0.4, 0.6))
	_label("PLEASE\nQUEUE HERE", Vector3(-11.0, 1.57, -4.83), 44, Color(0.2, 0.2, 0.26), 0.0026)


func _build_props() -> void:
	# back wall, left to right
	solid("prop_tire_stack", Vector3(-7.45, 0, -5.0), 0.0, Vector2(0.75, 0.75))
	solid("prop_analysis_console", Layout.CONSOLE_POS, 0.0, Vector2(0.95, 0.65), 1.0, 1.8)
	model("prop_scanner_dock", Layout.DOCK_POS)
	collider(Vector3(0.5, 1.0, 0.5), Layout.DOCK_POS + Vector3(0, 0.5, 0))
	solid("prop_shelf", Vector3(1.25, 0, -5.18), 0.0, Vector2(2.0, 0.55), 1.0, 2.2)
	model("prop_oil_can", Vector3(1.9, 0, -4.95), Vector3(0, 60, 0))
	solid("prop_tool_chest", Vector3(6.1, 0, -5.12), 0.0, Vector2(1.15, 0.65))
	solid("prop_drum_red", Vector3(7.45, 0, -5.0), 0.0, Vector2(0.62, 0.62))
	solid("prop_drum_blue", Vector3(7.35, 0, -0.0 + 3.35), 0.0, Vector2(0.62, 0.62))
	model("prop_oil_can", Vector3(7.35, 0.88, 3.35), Vector3(0, 200, 0))
	# left wall (front part): workbench + pegboard, tool chest in the corner
	solid("prop_workbench", Vector3(-7.48, 0, 1.4), 90.0, Vector2(2.35, 0.85))
	model("prop_pegboard", Vector3(-7.95, 1.25, 1.4), Vector3(0, 90, 0))
	solid("prop_drum_red", Vector3(-7.35, 0, 3.35), 10.0, Vector2(0.62, 0.62))
	model("prop_jerry_can", Vector3(-6.7, 0, 3.55), Vector3(0, 30, 0))
	# right wall (front part): tyre rack
	solid("prop_tire_rack", Vector3(7.6, 0, 1.25), -90.0, Vector2(2.1, 0.7), 1.0, 1.8)
	model("prop_tire_loose", Vector3(6.85, 0.0, 2.75), Vector3(0, 90, -14))
	solid("prop_compressor", Vector3(4.9, 0, 3.4), 0.0, Vector2(1.25, 0.72))
	# the front low wall corners
	model("prop_wet_floor_sign", Vector3(-0.2, 0, 3.55), Vector3(0, 90, 0))
	model("prop_creeper", Vector3(-4.6, 0, 3.4), Vector3(0, 80, 0))
	model("prop_hubcap", Vector3(1.9, 0.0, 3.45))


func _build_signs() -> void:
	var dz := Layout.Z_BACK + 0.06
	var s1 := model("prop_sign_green", Vector3(-1.1, 3.0, dz))
	s1.scale = Vector3(1.75, 0.85, 1.0)
	_label("LOOSE NUTS GARAGE", Vector3(-1.1, 3.0, dz + 0.05), 118, Color(1, 0.97, 0.88), 0.0027)
	# accident counter (live)
	model("prop_sign_white", Vector3(4.8, 2.35, dz))
	_label("SECONDS WITHOUT\nAN ACCIDENT", Vector3(4.8, 2.52, dz + 0.05), 44, Color(0.2, 0.2, 0.26), 0.0026)
	accident_label = _label("0", Vector3(4.8, 2.17, dz + 0.05), 150, Color(0.88, 0.16, 0.16), 0.0026)
	# station names painted on the back wall
	_label("ANALYSIS", Vector3(Layout.ANALYSIS_CENTER.x, 1.95, dz + 0.01), 120, Color(0.18, 0.45, 0.85), 0.0028)
	_label("LIFT", Vector3(Layout.LIFT_CENTER.x, 3.12, dz + 0.01), 120, Color(0.9, 0.6, 0.05), 0.0028)
	# in/out signs above the doors (facing the camera side)
	for info in [[Layout.X0, "IN", Color(0.95, 0.95, 0.9), "prop_sign_white"], [Layout.X1, "EXIT", Color(1, 0.97, 0.88), "prop_sign_green"]]:
		var sx: float = info[0]
		var inward := 1.0 if sx < 0 else -1.0
		var pos := Vector3(sx + inward * 0.2, Layout.DOOR_H + 0.32, (Layout.DOOR_Z.x + Layout.DOOR_Z.y) * 0.5)
		var sgn := model(info[3], pos, Vector3(0, 90 * inward, 0), 0.75)
		sgn.name = "DoorSign"
		var col: Color = info[2]
		if info[1] == "IN":
			col = Color(0.2, 0.2, 0.26)
		_label(info[1], pos + Vector3(inward * 0.05, 0, 0), 120, col, 0.0026, Vector3(0, 90 * inward, 0))


func _build_clock() -> void:
	var c := Node3D.new()
	c.position = Vector3(-5.6, 2.9, Layout.Z_BACK + 0.04)
	add_child(c)
	var face := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.28
	cm.bottom_radius = 0.28
	cm.height = 0.06
	face.mesh = cm
	face.rotation_degrees.x = 90
	face.material_override = std(Color(0.98, 0.96, 0.9), 0.4)
	c.add_child(face)
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.26
	tm.outer_radius = 0.33
	rim.mesh = tm
	rim.rotation_degrees.x = 90
	rim.material_override = std(Color(0.9, 0.26, 0.24), 0.35)
	c.add_child(rim)
	var dark := std(Color(0.15, 0.15, 0.2), 0.5)
	for i in 12:
		var tick := _box(Vector3(0.025, 0.06 if i % 3 == 0 else 0.035, 0.02), Vector3.ZERO, dark, c)
		var ang := TAU * i / 12.0
		tick.position = Vector3(sin(ang) * 0.22, cos(ang) * 0.22, 0.035)
		tick.rotation.z = -ang
	var hour := _box(Vector3(0.035, 0.14, 0.02), Vector3(0, 0, 0.05), dark, c)
	hour.name = "HourHand"
	var minute := _box(Vector3(0.025, 0.2, 0.02), Vector3(0, 0, 0.06), dark, c)
	minute.name = "MinuteHand"
	clock = c


func _hand(h: Node3D, ang: float, off: float) -> void:
	h.rotation.z = -ang
	h.position = Vector3(sin(ang) * off, cos(ang) * off, h.position.z)


func _build_fences() -> void:
	# mechanics stay inside: invisible walls in both doorways
	var dz := Layout.DOOR_Z.y - Layout.DOOR_Z.x
	var dzc := (Layout.DOOR_Z.x + Layout.DOOR_Z.y) * 0.5
	collider(Vector3(0.3, 2.0, dz), Vector3(Layout.X0 - 0.1, 1.0, dzc), Layout.L_MECH_FENCE)
	collider(Vector3(0.3, 2.0, dz), Vector3(Layout.X1 + 0.1, 1.0, dzc), Layout.L_MECH_FENCE)
	# a driven car may back out of the intake door a little, but not into the queue
	var px := (Layout.CAR_FENCE_X + Layout.X0) * 0.5
	var pw := Layout.X0 - Layout.CAR_FENCE_X
	collider(Vector3(0.4, 2.0, dz + 1.0), Vector3(Layout.CAR_FENCE_X - 0.2, 1.0, dzc), Layout.L_CAR_FENCE)
	collider(Vector3(pw, 2.0, 0.4), Vector3(px, 1.0, Layout.DOOR_Z.x - 0.2), Layout.L_CAR_FENCE)
	collider(Vector3(pw, 2.0, 0.4), Vector3(px, 1.0, Layout.DOOR_Z.y + 0.2), Layout.L_CAR_FENCE)
