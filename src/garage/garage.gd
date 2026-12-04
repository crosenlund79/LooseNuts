extends Node3D
## V001 "The Garage" — builds the staged diorama (static set dressing, lights,
## camera) and hands the moving actors to GarageVignette.  No gameplay.

const MODELS := "res://assets/models/"
const SHADERS := "res://assets/shaders/"

## Interior extents (metres).  The front (+Z) is the open cut-away side.
const X0 := -5.9
const X1 := 5.9
const Z_BACK := -4.2
const Z_FRONT := 3.4
const WALL_H := 3.4
const WALL_T := 0.32
const DOOR_X := Vector2(-4.9, -1.6)
const DOOR_H := 2.75
const WIN_X := Vector2(2.75, 4.45)
const WIN_Y := Vector2(1.3, 2.5)

var actors := {}  # name -> Node3D, consumed by the vignette

const CHAR_SCALE := 1.3
## Slapstick pose of the mechanic who slipped (joint -> euler degrees).
const MECH_B_POSE := {
	"hips": Vector3(0, 0, 0),
	"head": Vector3(-10, -38, 12),
	"leg_l": Vector3(-42, 0, 24),
	"foot_l": Vector3(-30, 0, 0),
	"leg_r": Vector3(-72, 0, -26),
	"foot_r": Vector3(15, 0, 0),
	"arm_upper_l": Vector3(-20, 0, 95),
	"arm_lower_l": Vector3(-40, 0, 25),
	"arm_upper_r": Vector3(-110, 0, -40),
	"arm_lower_r": Vector3(-30, 0, -10),
}


func _ready() -> void:
	_build_environment()
	_build_shell()
	_build_exterior()
	_build_props()
	_build_actors()
	_build_signs()
	_build_clock()
	GarageMaterials.dress(self)
	var vignette := GarageVignette.new()
	vignette.name = "Vignette"
	add_child(vignette)
	vignette.setup(actors)


# ------------------------------------------------------------------ helpers

func _model(file: String, pos: Vector3, rot_deg := Vector3.ZERO, scl := 1.0, parent: Node = self) -> Node3D:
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


func _std(col: Color, rough := 0.6, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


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
	env.ambient_light_energy = 0.55
	env.ambient_light_sky_contribution = 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.08
	env.ssao_enabled = true
	env.ssao_radius = 0.9
	env.ssao_intensity = 2.2
	env.ssao_power = 1.6
	env.ssao_detail = 0.6
	env.ssil_enabled = true
	env.ssil_radius = 4.0
	env.ssil_intensity = 0.8
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.35
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	env.adjustment_contrast = 1.1
	we.environment = env
	we.name = "WorldEnvironment"
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-56, -142, 0)
	sun.light_color = Color(1.0, 0.92, 0.8)
	sun.light_energy = 1.85
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.light_angular_distance = 2.2
	sun.directional_shadow_max_distance = 45.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_bias = 0.07
	sun.shadow_normal_bias = 2.2
	add_child(sun)

	# soft interior fill (warm work-lights) and a cool bounce from the open front
	for p in [Vector3(-3.2, 3.6, -0.8), Vector3(2.4, 3.6, -0.8), Vector3(-0.5, 3.4, 2.0), Vector3(4.4, 3.2, 1.8)]:
		var o := OmniLight3D.new()
		o.position = p
		o.omni_range = 7.5
		o.omni_attenuation = 1.2
		o.light_energy = 0.45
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
	probe.position = Vector3(0, 1.8, -0.3)
	probe.size = Vector3(12.6, 4.5, 8.4)
	probe.box_projection = true
	probe.interior = false
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.intensity = 1.0
	add_child(probe)

	var cam := Camera3D.new()
	cam.name = "GameplayCamera"
	cam.fov = 31.0
	cam.position = Vector3(0.0, 13.3, 8.1)
	cam.look_at_from_position(cam.position, Vector3(0.0, 0.3, -1.25))
	cam.current = true
	add_child(cam)


func _build_shell() -> void:
	var floor_mi := _box(Vector3(X1 - X0 + WALL_T * 2, 0.3, Z_FRONT - Z_BACK + WALL_T), Vector3(0, -0.15, (Z_FRONT + Z_BACK - WALL_T) * 0.5), _shader_mat("floor.gdshader"))
	floor_mi.name = "Floor"
	var wall := _shader_mat("wall.gdshader")
	wall.set_shader_parameter("top_y", WALL_H)
	var zb := Z_BACK - WALL_T * 0.5
	# back wall: left of door / above door / right of door with a window hole
	_wall_box(Vector3(DOOR_X.x - (X0 - WALL_T), WALL_H, WALL_T), Vector3((DOOR_X.x + X0 - WALL_T) * 0.5, WALL_H * 0.5, zb), wall)
	_wall_box(Vector3(DOOR_X.y - DOOR_X.x, WALL_H - DOOR_H, WALL_T), Vector3((DOOR_X.x + DOOR_X.y) * 0.5, (WALL_H + DOOR_H) * 0.5, zb), wall)
	_wall_box(Vector3(WIN_X.x - DOOR_X.y, WALL_H, WALL_T), Vector3((WIN_X.x + DOOR_X.y) * 0.5, WALL_H * 0.5, zb), wall)
	_wall_box(Vector3(X1 + WALL_T - WIN_X.y, WALL_H, WALL_T), Vector3((X1 + WALL_T + WIN_X.y) * 0.5, WALL_H * 0.5, zb), wall)
	_wall_box(Vector3(WIN_X.y - WIN_X.x, WIN_Y.x, WALL_T), Vector3((WIN_X.x + WIN_X.y) * 0.5, WIN_Y.x * 0.5, zb), wall)
	_wall_box(Vector3(WIN_X.y - WIN_X.x, WALL_H - WIN_Y.y, WALL_T), Vector3((WIN_X.x + WIN_X.y) * 0.5, (WALL_H + WIN_Y.y) * 0.5, zb), wall)
	# side walls
	var side_len := Z_FRONT - Z_BACK + WALL_T
	_wall_box(Vector3(WALL_T, WALL_H, side_len), Vector3(X0 - WALL_T * 0.5, WALL_H * 0.5, (Z_FRONT + Z_BACK - WALL_T) * 0.5), wall)
	_wall_box(Vector3(WALL_T, WALL_H, side_len), Vector3(X1 + WALL_T * 0.5, WALL_H * 0.5, (Z_FRONT + Z_BACK - WALL_T) * 0.5), wall)
	# door jambs with hazard stripes + roller shutter drum
	var haz := _shader_mat("hazard.gdshader")
	for x in [DOOR_X.x - 0.09, DOOR_X.y + 0.09]:
		_box(Vector3(0.18, DOOR_H, WALL_T + 0.12), Vector3(x, DOOR_H * 0.5, zb), haz)
	_box(Vector3(DOOR_X.y - DOOR_X.x + 0.36, 0.16, WALL_T + 0.12), Vector3((DOOR_X.x + DOOR_X.y) * 0.5, DOOR_H + 0.08, zb), _std(Color(0.35, 0.38, 0.42), 0.4, 0.6))
	var drum := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.26
	cm.bottom_radius = 0.26
	cm.height = DOOR_X.y - DOOR_X.x + 0.2
	drum.mesh = cm
	drum.rotation_degrees = Vector3(0, 0, 90)
	drum.position = Vector3((DOOR_X.x + DOOR_X.y) * 0.5, DOOR_H + 0.3, Z_BACK - WALL_T - 0.25)
	drum.material_override = _std(Color(0.62, 0.66, 0.7), 0.35, 0.5)
	add_child(drum)
	# window frame + muntins + glass
	var frame := _std(Color(0.97, 0.95, 0.9), 0.5)
	var wc := Vector3((WIN_X.x + WIN_X.y) * 0.5, (WIN_Y.x + WIN_Y.y) * 0.5, zb)
	var ww := WIN_X.y - WIN_X.x
	var wh := WIN_Y.y - WIN_Y.x
	_box(Vector3(ww + 0.16, 0.1, WALL_T + 0.1), wc + Vector3(0, -wh * 0.5, 0.0), frame)
	_box(Vector3(ww + 0.16, 0.1, WALL_T + 0.1), wc + Vector3(0, wh * 0.5, 0.0), frame)
	_box(Vector3(0.1, wh, WALL_T + 0.1), wc + Vector3(-ww * 0.5, 0, 0), frame)
	_box(Vector3(0.1, wh, WALL_T + 0.1), wc + Vector3(ww * 0.5, 0, 0), frame)
	_box(Vector3(0.05, wh, 0.06), wc, frame)
	_box(Vector3(ww, 0.05, 0.06), wc, frame)
	var glass := _std(Color(0.75, 0.9, 1.0, 0.28), 0.03, 0.0)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.emission_enabled = true
	glass.emission = Color(0.6, 0.8, 1.0)
	glass.emission_energy_multiplier = 0.25
	var g := _box(Vector3(ww, wh, 0.02), wc, glass)
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# window sill flower box
	_box(Vector3(ww + 0.1, 0.18, 0.26), wc + Vector3(0, -wh * 0.5 - 0.05, -0.3), _std(Color(0.84, 0.3, 0.26), 0.7))


func _build_clock() -> void:
	var c := Node3D.new()
	c.position = Vector3(-0.35, 2.78, Z_BACK + 0.04)
	add_child(c)
	var face := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.28
	cm.bottom_radius = 0.28
	cm.height = 0.06
	face.mesh = cm
	face.rotation_degrees.x = 90
	face.material_override = _std(Color(0.98, 0.96, 0.9), 0.4)
	c.add_child(face)
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.26
	tm.outer_radius = 0.33
	rim.mesh = tm
	rim.rotation_degrees.x = 90
	rim.material_override = _std(Color(0.9, 0.26, 0.24), 0.35)
	c.add_child(rim)
	var dark := _std(Color(0.15, 0.15, 0.2), 0.5)
	for i in 12:
		var tick := _box(Vector3(0.025, 0.06 if i % 3 == 0 else 0.035, 0.02), Vector3.ZERO, dark, c)
		var ang := TAU * i / 12.0
		tick.position = Vector3(sin(ang) * 0.22, cos(ang) * 0.22, 0.035)
		tick.rotation.z = -ang
	var hour := _box(Vector3(0.035, 0.14, 0.02), Vector3(0, 0, 0.05), dark, c)
	hour.name = "HourHand"
	var minute := _box(Vector3(0.025, 0.2, 0.02), Vector3(0, 0, 0.06), dark, c)
	minute.name = "MinuteHand"
	actors["clock"] = c


func _wall_box(size: Vector3, pos: Vector3, mat: Material) -> void:
	var b := _box(size, pos, mat)
	b.name = "Wall"


func _build_exterior() -> void:
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(90, 70)
	pm.subdivide_width = 1
	ground.mesh = pm
	ground.position = Vector3(0, -0.012, -6)
	ground.material_override = _shader_mat("ground.gdshader")
	ground.name = "Ground"
	add_child(ground)
	# kerb stone along the pavement edge
	_box(Vector3(60, 0.1, 0.22), Vector3(0, 0.03, -9.4), _std(Color(0.86, 0.84, 0.8), 0.8))
	# hedges, trees, lamp, hydrant behind the garage
	_model("prop_bush2", Vector3(-8.6, 0, -6.2), Vector3(0, 20, 0))
	_model("prop_bush", Vector3(-7.4, 0, -7.3), Vector3(0, 70, 0))
	_model("prop_bush", Vector3(-0.6, 0, -5.6), Vector3(0, 10, 0), 0.9)
	_model("prop_bush2", Vector3(1.4, 0, -5.8), Vector3(0, 40, 0), 0.9)
	_model("prop_bush", Vector3(6.4, 0, -6.0), Vector3(0, 0, 0), 1.1)
	_model("prop_tree", Vector3(4.2, 0, -7.4), Vector3(0, 30, 0), 1.15)
	_model("prop_tree", Vector3(-10.5, 0, -3.5), Vector3(0, 100, 0), 1.0)
	_model("prop_tree", Vector3(10.2, 0, -2.0), Vector3(0, 200, 0), 1.2)
	_model("prop_bush2", Vector3(8.4, 0, 3.0), Vector3(0, 0, 0), 1.0)
	_model("prop_bush", Vector3(-8.2, 0, 3.4), Vector3(0, 0, 0), 1.1)
	_model("prop_street_lamp", Vector3(-0.6, 0, -8.7), Vector3(0, 180, 0))
	_model("prop_hydrant", Vector3(0.8, 0, -8.5))
	_model("prop_cone", Vector3(-5.35, 0, -5.0))
	_model("prop_cone", Vector3(-1.15, 0, -5.1), Vector3(0, 30, 0))


func _build_props() -> void:
	# lift bay (right)
	_model("prop_lift", Vector3(2.5, 0, -1.3))
	_model("prop_floor_jack", Vector3(4.75, 0, 0.75), Vector3(0, -35, 0))
	_model("prop_tire_loose", Vector3(4.3, 0.0, -0.55), Vector3(0, 90, -14))
	_model("prop_creeper", Vector3(0.25, 0, -0.45), Vector3(0, 70, 0))
	_model("prop_wet_floor_sign", Vector3(3.3, 0, 1.75), Vector3(0, -50, 0))
	_model("prop_hubcap", Vector3(-1.9, 0.0, 2.5))
	# right wall: tyres, drums, compressor
	_model("prop_tire_rack", Vector3(5.55, 0, 0.1), Vector3(0, -90, 0))
	_model("prop_tire_stack", Vector3(5.25, 0, 2.55), Vector3(0, 20, 0))
	_model("prop_drum_blue", Vector3(5.45, 0, -2.35))
	_model("prop_drum_red", Vector3(5.3, 0, -3.3), Vector3(0, 40, 0))
	_model("prop_drum_blue", Vector3(4.55, 0, -3.65), Vector3(0, 80, 0))
	_model("prop_jerry_can", Vector3(3.95, 0, -3.85), Vector3(0, -10, 0))
	_model("prop_oil_can", Vector3(5.45, 0.88, -2.35), Vector3(0, 200, 0))
	_model("prop_compressor", Vector3(4.05, 0, 2.75), Vector3(0, -70, 0))
	# back wall shelf
	_model("prop_shelf", Vector3(-0.35, 0, -3.92))
	_model("prop_oil_can", Vector3(0.9, 0, -3.8), Vector3(0, 60, 0))
	# left wall: workbench, pegboard, tool chest
	_model("prop_workbench", Vector3(-5.45, 0, -2.0), Vector3(0, 90, 0))
	_model("prop_pegboard", Vector3(-5.89, 1.25, -2.0), Vector3(0, 90, 0))
	_model("prop_tool_chest", Vector3(-5.5, 0, 0.55), Vector3(0, 90, 0))
	_model("prop_drum_red", Vector3(-5.4, 0, 2.55), Vector3(0, 10, 0))
	_model("prop_jerry_can", Vector3(-4.75, 0, 2.85), Vector3(0, 30, 0))
	_model("prop_oil_can", Vector3(-5.45, 0.88, 2.55), Vector3(0, -30, 0))
	_model("prop_tire_stack", Vector3(-5.35, 0, -3.65))
	# the oil puddle the second mechanic slipped in
	var puddle := _model("prop_puddle", Vector3(2.25, 0.004, 0.55), Vector3(0, -8, 0))
	puddle.name = "OilPuddle"
	var oil := _shader_mat("oil.gdshader")
	for mi in puddle.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = oil
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var splash := _model("prop_splash", Vector3(1.45, 0.0, 1.35), Vector3(0, 30, 0), 0.9)
	for mi in splash.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = oil


func _build_actors() -> void:
	# Car 2 — on the lift, bonnet open, front-left wheel off
	var coupe := _model("car_coupe", Vector3(2.5, 0.5, -1.3))
	coupe.name = "CoupeOnLift"
	var bonnet: Node3D = coupe.find_child("bonnet", true, false)
	bonnet.rotation_degrees.x = -68.0
	var wfl: Node3D = coupe.find_child("wheel_fl", true, false)
	wfl.visible = false
	actors["coupe"] = coupe

	# Car 1 — the arriving customer
	var bubble := _model("car_bubble", Vector3(-3.25, 0, -4.4))
	bubble.name = "ArrivingCar"
	actors["bubble"] = bubble

	# Mechanic A — hurrying to the tool chest
	var ma := _model("mechanic_a", Vector3(-2.4, 0, 0.6), Vector3(0, -90, 0), CHAR_SCALE)
	ma.name = "MechanicFetching"
	actors["mech_a"] = ma
	var held := _model("prop_big_wrench", Vector3.ZERO, Vector3.ZERO, 0.55)
	held.name = "HeldWrench"
	held.visible = false
	actors["held_wrench"] = held

	# Mechanic B — slipped, flat on his back, legs in the air
	var mb := _model("mechanic_b", Vector3(1.4, 0.3, 1.45), Vector3(-90, 84, 0), CHAR_SCALE)
	mb.name = "MechanicSlipped"
	_pose(mb, MECH_B_POSE)
	actors["mech_b"] = mb
	# his cap has flown off
	var cap: Node3D = mb.find_child("cap", true, false)
	cap.get_parent().remove_child(cap)
	add_child(cap)
	cap.scale = Vector3.ONE * CHAR_SCALE
	actors["flying_cap"] = cap
	# ... and so has his spanner
	var fw := _model("prop_big_wrench", Vector3(0.8, 1.9, 1.1), Vector3(20, 30, 60), 1.15)
	fw.name = "FlyingWrench"
	actors["flying_wrench"] = fw
	# dizzy stars
	var stars: Array[Node3D] = []
	for i in 3:
		stars.append(_model("prop_star", Vector3.ZERO, Vector3.ZERO, 1.7))
	actors["stars"] = stars
	actors["star_center"] = Vector3(0.2, 1.1, 1.05)


func _pose(root: Node3D, pose: Dictionary) -> void:
	for k in pose:
		var n: Node3D = root.find_child(k, true, false)
		if n:
			n.rotation_degrees = pose[k]


func _build_signs() -> void:
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 1.1
	var dz := Z_BACK + 0.06
	# garage name above the door (inside face)
	var cx := (DOOR_X.x + DOOR_X.y) * 0.5
	var s1 := _model("prop_sign_green", Vector3(cx, 3.05, dz))
	s1.scale = Vector3(1.75, 0.85, 1.0)
	_label("LOOSE NUTS GARAGE", Vector3(cx, 3.05, dz + 0.05), 118, Color(1, 0.97, 0.88), font, 0.0027)
	# accident counter
	_model("prop_sign_white", Vector3(1.55, 2.35, dz))
	_label("DAYS WITHOUT\nAN ACCIDENT", Vector3(1.55, 2.52, dz + 0.05), 52, Color(0.2, 0.2, 0.26), font, 0.0026)
	_label("0", Vector3(1.55, 2.17, dz + 0.05), 190, Color(0.88, 0.16, 0.16), font, 0.0026)


func _label(text: String, pos: Vector3, size: int, col: Color, font: Font, px: float, rot := Vector3.ZERO) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = font
	l.font_size = size
	l.pixel_size = px
	l.modulate = col
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.position = pos
	l.rotation_degrees = rot
	l.line_spacing = -8
	add_child(l)
	return l
