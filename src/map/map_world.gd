class_name MapWorld
extends Node3D
## The miniature mission-map island: terrain, sea, the winding road, the six
## destination buildings, houses, trees, lamps and drifting clouds. Built
## procedurally (deterministic seed) from the destination list. Exposes the
## road curve and where along it each destination's stop is.

const ROAD_POINTS: Array[Vector2] = [
	Vector2(-44, 6), Vector2(-34, 12), Vector2(-24, 10), Vector2(-16, 2), Vector2(-6, 4),
	Vector2(2, 12), Vector2(12, 14), Vector2(20, 6), Vector2(18, -4), Vector2(8, -10),
	Vector2(-4, -12), Vector2(-16, -14), Vector2(-26, -20), Vector2(-14, -27), Vector2(2, -24),
	Vector2(16, -20), Vector2(28, -14), Vector2(36, -4), Vector2(40, 8), Vector2(34, 18), Vector2(24, 24),
]
## Where along the road (0..1) each destination stops, in road order.
const STOP_FRACTIONS: Array[float] = [0.02, 0.215, 0.405, 0.595, 0.79, 0.985]
const ROAD_HALF := 2.8
const LANE := 1.3
const BUILDING_SETBACK := 8.6
const ISLAND_CENTER := Vector2(-2, -1)
const ISLAND_RADII := Vector2(60, 42)
const SEA_Y := -0.45
const SEED := 20261206

var road := Curve3D.new()
var stop_offsets: Array[float] = []
var building_xforms: Array[Transform3D] = []
var _road_samples: PackedVector2Array = []
var _hills: Array[Vector4] = []        # x, z, radius, height
var _rng := RandomNumberGenerator.new()


func build(destinations: Array[DestinationDef]) -> void:
	_rng.seed = SEED
	_build_road_curve()
	_place_destinations(destinations)
	_choose_hills()
	_build_environment()
	_build_terrain()
	_build_sea()
	_build_road_mesh()
	_build_buildings(destinations)
	_build_decor()
	_build_clouds()


# ------------------------------------------------------------------ road

func _build_road_curve() -> void:
	road.clear_points()
	road.bake_interval = 0.25
	var n := ROAD_POINTS.size()
	for i in n:
		var p := ROAD_POINTS[i]
		var prev := ROAD_POINTS[maxi(i - 1, 0)]
		var next := ROAD_POINTS[mini(i + 1, n - 1)]
		var t := (next - prev) / 6.0
		road.add_point(Vector3(p.x, 0, p.y), Vector3(-t.x, 0, -t.y), Vector3(t.x, 0, t.y))
	_road_samples.clear()
	var length := road.get_baked_length()
	var d := 0.0
	while d <= length:
		var q := road.sample_baked(d)
		_road_samples.append(Vector2(q.x, q.z))
		d += 1.0


func road_length() -> float:
	return road.get_baked_length()


## Position in the car's lane at `offset`, driving in direction `dir` (+1/-1).
func lane_point(offset: float, lane_side: float) -> Vector3:
	var o := clampf(offset, 0.0, road_length())
	var p := road.sample_baked(o)
	var t := road_tangent(o)
	var right := Vector3(-t.z, 0, t.x)
	return p + right * LANE * lane_side


func road_tangent(offset: float) -> Vector3:
	var a := road.sample_baked(clampf(offset - 0.5, 0.0, road_length()))
	var b := road.sample_baked(clampf(offset + 0.5, 0.0, road_length()))
	var t := b - a
	t.y = 0
	return t.normalized() if t.length() > 0.001 else Vector3.FORWARD


func distance_to_road(x: float, z: float) -> float:
	var best := INF
	var p := Vector2(x, z)
	for q in _road_samples:
		best = minf(best, p.distance_squared_to(q))
	return sqrt(best)


func _place_destinations(destinations: Array[DestinationDef]) -> void:
	stop_offsets.clear()
	building_xforms.clear()
	var length := road_length()
	for i in destinations.size():
		var f: float = STOP_FRACTIONS[mini(i, STOP_FRACTIONS.size() - 1)] if destinations.size() <= STOP_FRACTIONS.size() else float(i) / maxf(1.0, destinations.size() - 1.0)
		var off := clampf(f * length, 3.0, length - 3.0)
		stop_offsets.append(off)
		var p := road.sample_baked(off)
		var t := road_tangent(off)
		var right := Vector3(-t.z, 0, t.x)
		# put the building on whichever side has more room
		var best_side := 1.0
		var best_room := -INF
		for side in [1.0, -1.0]:
			var c: Vector3 = p + right * side * BUILDING_SETBACK
			var room := _room_from_road(c, off)
			# prefer the far side of the road, so the front faces the camera
			if c.z < p.z:
				room += 4.0
			if room > best_room:
				best_room = room
				best_side = side
		var c: Vector3 = p + right * best_side * BUILDING_SETBACK
		var face := (p - c).normalized()
		building_xforms.append(Transform3D(Basis(Vector3.UP, atan2(face.x, face.z)), Vector3(c.x, 0, c.z)))


## Distance from c to road parts that are not the building's own stretch.
func _room_from_road(c: Vector3, own_offset: float) -> float:
	var best := INF
	var length := road_length()
	var d := 0.0
	while d <= length:
		if absf(d - own_offset) > 14.0:
			var q := road.sample_baked(d)
			best = minf(best, Vector2(c.x, c.z).distance_to(Vector2(q.x, q.z)))
		d += 1.0
	# keep away from the island's edge too
	best = minf(best, (1.0 - _island_e(c.x, c.z)) * 40.0)
	return best


# ------------------------------------------------------------------ terrain

func _island_e(x: float, z: float) -> float:
	var dx := (x - ISLAND_CENTER.x) / ISLAND_RADII.x
	var dz := (z - ISLAND_CENTER.y) / ISLAND_RADII.y
	var wobble := 0.06 * sin(x * 0.11 + 1.3) * cos(z * 0.13 - 0.4) + 0.04 * sin(x * 0.27 + z * 0.19)
	return pow(dx * dx * dx * dx + dz * dz * dz * dz, 0.25) + wobble


func height_at(x: float, z: float) -> float:
	var e := _island_e(x, z)
	var m := smoothstep(1.0, 0.84, e)          # 1 inland, 0 out at sea
	var h := lerpf(-3.2, 0.0, m)
	for hill in _hills:
		var d := Vector2(x - hill.x, z - hill.y).length() / hill.z
		if d < 1.0:
			var k := 1.0 - d * d
			h += hill.w * k * k * m
	return h


func _choose_hills() -> void:
	_hills.clear()
	var tries := 0
	while _hills.size() < 16 and tries < 600:
		tries += 1
		var x := _rng.randf_range(-58.0, 54.0)
		var z := _rng.randf_range(-40.0, 38.0)
		var r := _rng.randf_range(5.0, 10.0)
		if _island_e(x, z) > 0.8:
			continue
		if distance_to_road(x, z) < r + 4.0:
			continue
		var clash := false
		for b in building_xforms:
			if Vector2(x, z).distance_to(Vector2(b.origin.x, b.origin.z)) < r + 7.0:
				clash = true
		for o in _hills:
			if Vector2(x, z).distance_to(Vector2(o.x, o.y)) < (r + o.z) * 0.7:
				clash = true
		if not clash:
			_hills.append(Vector4(x, z, r, _rng.randf_range(1.2, 3.6)))


func _build_terrain() -> void:
	var x0 := -84.0
	var x1 := 80.0
	var z0 := -62.0
	var z1 := 60.0
	var step := 0.8
	var nx := int((x1 - x0) / step) + 1
	var nz := int((z1 - z0) / step) + 1
	var hs := PackedFloat32Array()
	hs.resize(nx * nz)
	for j in nz:
		for i in nx:
			hs[j * nx + i] = height_at(x0 + i * step, z0 + j * step)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grass_a := Color("74c255")
	var grass_b := Color("94d461")
	var hill_c := Color("a6dc6c")
	var sand := Color("f2d99c")
	var wet := Color("c9b07c")
	for j in nz:
		for i in nx:
			var x := x0 + i * step
			var z := z0 + j * step
			var h := hs[j * nx + i]
			var hl := hs[j * nx + maxi(i - 1, 0)]
			var hr := hs[j * nx + mini(i + 1, nx - 1)]
			var hd := hs[maxi(j - 1, 0) * nx + i]
			var hu := hs[mini(j + 1, nz - 1) * nx + i]
			var n := Vector3(hl - hr, 2.0 * step, hd - hu).normalized()
			var noise := 0.5 + 0.5 * sin(x * 0.21 + cos(z * 0.17) * 2.0) * cos(z * 0.23 - sin(x * 0.13))
			var col := grass_a.lerp(grass_b, noise * 0.8)
			if h > 0.15:
				col = col.lerp(hill_c, clampf(h / 3.0, 0.0, 0.6))
			var e := _island_e(x, z)
			var beach := smoothstep(0.86, 0.93, e)
			col = col.lerp(sand, beach)
			if h < SEA_Y + 0.05:
				col = sand.lerp(wet, clampf((SEA_Y - h) / 1.5, 0.0, 1.0))
			st.set_color(col)
			st.set_normal(n)
			st.add_vertex(Vector3(x, h, z))
	for j in nz - 1:
		for i in nx - 1:
			var a := j * nx + i
			st.add_index(a)
			st.add_index(a + 1)
			st.add_index(a + nx)
			st.add_index(a + 1)
			st.add_index(a + nx + 1)
			st.add_index(a + nx)
	var mi := MeshInstance3D.new()
	mi.name = "Terrain"
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.92
	mat.rim_enabled = true
	mat.rim = 0.15
	mi.material_override = mat
	add_child(mi)


func _build_sea() -> void:
	var sea := MeshInstance3D.new()
	sea.name = "Sea"
	var pm := PlaneMesh.new()
	pm.size = Vector2(420, 420)
	pm.subdivide_width = 0
	sea.mesh = pm
	sea.position = Vector3(0, SEA_Y, 0)
	var sm := ShaderMaterial.new()
	sm.shader = load("res://assets/shaders/map_sea.gdshader")
	sea.material_override = sm
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)


func _build_road_mesh() -> void:
	var length := road_length()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var curb := SurfaceTool.new()
	curb.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dash := SurfaceTool.new()
	dash.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := 0.5
	var d := 0.0
	var prev := {}
	while d <= length + 0.01:
		var o := minf(d, length)
		var p := road.sample_baked(o)
		var t := road_tangent(o)
		var r := Vector3(-t.z, 0, t.x)
		var cur := {
			"l": p - r * ROAD_HALF + Vector3(0, 0.05, 0), "r": p + r * ROAD_HALF + Vector3(0, 0.05, 0),
			"lo": p - r * (ROAD_HALF + 0.45) + Vector3(0, 0.11, 0), "ro": p + r * (ROAD_HALF + 0.45) + Vector3(0, 0.11, 0),
			"li": p - r * ROAD_HALF + Vector3(0, 0.11, 0), "ri": p + r * ROAD_HALF + Vector3(0, 0.11, 0),
			"c": p, "r_vec": r,
		}
		if not prev.is_empty():
			_quad(st, prev["l"], cur["l"], cur["r"], prev["r"], Vector3.UP)
			_quad(curb, prev["lo"], cur["lo"], cur["li"], prev["li"], Vector3.UP)
			_quad(curb, prev["ri"], cur["ri"], cur["ro"], prev["ro"], Vector3.UP)
			if int(d / step) % 6 < 3:
				var w := 0.11
				var y := Vector3(0, 0.065, 0)
				_quad(dash, prev["c"] - prev["r_vec"] * w + y, cur["c"] - cur["r_vec"] * w + y, cur["c"] + cur["r_vec"] * w + y, prev["c"] + prev["r_vec"] * w + y, Vector3.UP)
		prev = cur
		d += step
	_add_mesh("Road", st, _mat(Color("5a5665"), 0.85))
	_add_mesh("Curbs", curb, _mat(Color("f4efe4"), 0.7))
	_add_mesh("RoadLines", dash, _mat(Color("ffe17a"), 0.6))
	# turning circles at both ends of the road
	for o in [0.0, length]:
		var e := road.sample_baked(o)
		var disc := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = ROAD_HALF + 1.6
		cm.bottom_radius = ROAD_HALF + 1.6
		cm.height = 0.1
		cm.radial_segments = 40
		disc.mesh = cm
		disc.material_override = _mat(Color("5a5665"), 0.85)
		disc.position = Vector3(e.x, 0.0, e.z)
		add_child(disc)
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = ROAD_HALF + 1.5
		tm.outer_radius = ROAD_HALF + 2.0
		tm.rings = 48
		ring.mesh = tm
		ring.scale = Vector3(1, 0.3, 1)
		ring.material_override = _mat(Color("f4efe4"), 0.7)
		ring.position = Vector3(e.x, 0.05, e.z)
		add_child(ring)
	# driveways to each destination
	for i in stop_offsets.size():
		var p := road.sample_baked(stop_offsets[i])
		var b := building_xforms[i].origin
		var mid := (p + b) * 0.5
		var dir := (b - p)
		dir.y = 0
		var pad := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(4.0, 0.1, dir.length())
		pad.mesh = bm
		pad.material_override = _mat(Color("d9d2c6"), 0.85)
		pad.transform = Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.z)), Vector3(mid.x, 0.04, mid.z))
		add_child(pad)


static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	for v in [a, b, c, a, c, d]:
		st.set_normal(n)
		st.add_vertex(v)


func _add_mesh(n: String, st: SurfaceTool, m: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = n
	mi.mesh = st.commit()
	mi.material_override = m
	add_child(mi)


static func _mat(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


# ------------------------------------------------------------------ buildings and decor

func model(file: String, xf: Transform3D, scl := 1.0) -> Node3D:
	var path := "res://assets/models/%s.glb" % file
	if not ResourceLoader.exists(path):
		return null
	var n: Node3D = (load(path) as PackedScene).instantiate()
	GarageMaterials.dress(n)
	n.transform = xf.scaled_local(Vector3.ONE * scl)
	add_child(n)
	return n


func _build_buildings(destinations: Array[DestinationDef]) -> void:
	for i in destinations.size():
		var b := model("map_" + destinations[i].building, building_xforms[i])
		if b:
			b.name = "Building_" + destinations[i].id


func _free_spot(x: float, z: float, clearance: float, others: Array) -> bool:
	if _island_e(x, z) > 0.84:
		return false
	if distance_to_road(x, z) < ROAD_HALF + 1.2 + clearance:
		return false
	for b in building_xforms:
		if Vector2(x, z).distance_to(Vector2(b.origin.x, b.origin.z)) < 6.2 + clearance:
			return false
	for o in others:
		if Vector2(x, z).distance_to(o) < clearance + 1.2:
			return false
	return true


func _build_decor() -> void:
	var placed: Array = []
	# a little neighbourhood of houses near the first stretch of road
	var houses := 0
	var tries := 0
	while houses < 10 and tries < 800:
		tries += 1
		var off := _rng.randf_range(0.05, 0.5) * road_length()
		var p := road.sample_baked(off)
		var t := road_tangent(off)
		var r := Vector3(-t.z, 0, t.x) * (1.0 if _rng.randf() < 0.5 else -1.0)
		var c := p + r * _rng.randf_range(6.5, 9.0)
		if not _free_spot(c.x, c.z, 2.6, placed) or absf(height_at(c.x, c.z)) > 0.05:
			continue
		var face := (p - c).normalized()
		model("map_house_a" if houses % 2 == 0 else "map_house_b", Transform3D(Basis(Vector3.UP, atan2(face.x, face.z)), Vector3(c.x, 0, c.z)), _rng.randf_range(0.95, 1.15))
		placed.append(Vector2(c.x, c.z))
		houses += 1
	# trees and bushes everywhere else (some on hills)
	var trees := 0
	tries = 0
	while trees < 70 and tries < 3000:
		tries += 1
		var x := _rng.randf_range(-62.0, 58.0)
		var z := _rng.randf_range(-44.0, 42.0)
		if not _free_spot(x, z, 0.8, placed):
			continue
		var y := height_at(x, z)
		if y < 0.0 and y < -0.02:
			continue
		var kind: String = ["prop_tree", "map_tree_round", "map_tree_round", "prop_bush", "prop_bush2"][_rng.randi() % 5]
		var s := _rng.randf_range(0.8, 1.3) * (1.5 if kind.begins_with("prop_bush") else 1.0)
		model(kind, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), Vector3(x, y - 0.05, z)), s)
		placed.append(Vector2(x, z))
		trees += 1
	# street lamps along the road
	var d := 10.0
	var side := 1.0
	while d < road_length() - 5.0:
		var p := road.sample_baked(d)
		var t := road_tangent(d)
		var r := Vector3(-t.z, 0, t.x) * side
		var c := p + r * (ROAD_HALF + 1.0)
		if _free_spot(c.x, c.z, -ROAD_HALF, []):
			model("prop_street_lamp", Transform3D(Basis(Vector3.UP, atan2(-r.x, -r.z)), c), 0.9)
		d += 17.0
		side = -side


func _build_clouds() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 1, 1)
	mat.roughness = 1.0
	mat.rim_enabled = true
	mat.rim = 0.6
	mat.emission_enabled = true
	mat.emission = Color(0.85, 0.9, 1.0)
	mat.emission_energy_multiplier = 0.25
	for i in 6:
		var c := MapCloud.new()
		c.name = "Cloud%d" % i
		c.build(_rng, mat)
		c.position = Vector3(_rng.randf_range(-90, 90), _rng.randf_range(20, 26), _rng.randf_range(-60, 50))
		add_child(c)


func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.35, 0.62, 0.95)
	sm.sky_horizon_color = Color(0.82, 0.92, 1.0)
	sm.ground_bottom_color = Color(0.2, 0.5, 0.7)
	sm.ground_horizon_color = Color(0.75, 0.9, 1.0)
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 0.98
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.3
	env.glow_bloom = 0.03
	env.fog_enabled = true
	env.fog_light_color = Color(0.8, 0.9, 1.0)
	env.fog_density = 0.0016
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.2
	env.adjustment_contrast = 1.06
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_color = Color(1.0, 0.94, 0.82)
	sun.light_energy = 1.7
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.directional_shadow_max_distance = 90.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_bias = 0.08
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-30, 150, 0)
	fill.light_color = Color(0.7, 0.8, 1.0)
	fill.light_energy = 0.3
	fill.light_specular = 0.1
	add_child(fill)
