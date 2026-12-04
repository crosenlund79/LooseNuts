class_name Fx
extends Node3D
## Small pooled visual effects: smoke puffs, star bursts, confetti and oil
## splashes.  Text pop-ups are forwarded to the split-screen overlays.

signal text_popup(text: String, world_pos: Vector3, color: Color)

var _puff_scene: PackedScene
var _star_scene: PackedScene
var _splash_scene: PackedScene
var _items: Array[Dictionary] = []
var _confetti_mesh: BoxMesh
var _confetti_mats: Array[StandardMaterial3D] = []


func _ready() -> void:
	_puff_scene = load("res://assets/models/prop_puff.glb")
	_star_scene = load("res://assets/models/prop_star.glb")
	_splash_scene = load("res://assets/models/prop_splash.glb")
	_confetti_mesh = BoxMesh.new()
	_confetti_mesh.size = Vector3(0.09, 0.015, 0.06)
	for c in [Color("ff4d6d"), Color("ffd23f"), Color("3bceac"), Color("4d96ff"), Color("ff8a1f")]:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 0.3
		_confetti_mats.append(m)


func clear() -> void:
	for it in _items:
		(it["node"] as Node).queue_free()
	_items.clear()


func _add(node: Node3D, kind: String, life: float, extra := {}) -> void:
	add_child(node)
	var it := {"node": node, "kind": kind, "age": 0.0, "life": life}
	it.merge(extra)
	_items.append(it)


func puff(pos: Vector3, size: float, color: Color) -> void:
	var p: Node3D = _puff_scene.instantiate()
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 1.0
	m.rim_enabled = true
	m.rim = 0.4
	for mi in p.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = m
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = pos
	p.rotation.y = randf() * TAU
	p.scale = Vector3.ONE * 0.01
	_add(p, "puff", 1.3, {"from": pos, "size": size, "drift": Vector3(randf_range(-0.3, 0.3), 1.1, randf_range(-0.2, 0.3))})


func stars(pos: Vector3, count := 6) -> void:
	for i in count:
		var s: Node3D = _star_scene.instantiate()
		GarageMaterials.dress(s)
		s.position = pos
		var a := TAU * float(i) / count + randf() * 0.4
		_add(s, "star", 0.8, {"from": pos, "vel": Vector3(cos(a) * 2.2, 2.5 + randf(), sin(a) * 2.2)})


func confetti(pos: Vector3, count := 40) -> void:
	for i in count:
		var mi := MeshInstance3D.new()
		mi.mesh = _confetti_mesh
		mi.material_override = _confetti_mats[i % _confetti_mats.size()]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = pos
		var a := randf() * TAU
		var sp := randf_range(1.0, 3.2)
		_add(mi, "confetti", randf_range(1.4, 2.0), {"vel": Vector3(cos(a) * sp, randf_range(4.0, 7.0), sin(a) * sp), "spin": Vector3(randf() * 12, randf() * 12, randf() * 12)})


func splash(pos: Vector3) -> void:
	var s: Node3D = _splash_scene.instantiate()
	var oil := ShaderMaterial.new()
	oil.shader = load("res://assets/shaders/oil.gdshader")
	for mi in s.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = oil
	s.position = pos
	s.rotation.y = randf() * TAU
	_add(s, "splash", 0.55, {})


func popup(text: String, pos: Vector3, color := Color.WHITE) -> void:
	text_popup.emit(text, pos, color)


func _process(delta: float) -> void:
	var i := 0
	while i < _items.size():
		var it := _items[i]
		it["age"] += delta
		var u: float = it["age"] / it["life"]
		var n: Node3D = it["node"]
		if u >= 1.0:
			n.queue_free()
			_items.remove_at(i)
			continue
		match it["kind"]:
			"puff":
				n.position = it["from"] + (it["drift"] as Vector3) * u * 1.2
				n.scale = Vector3.ONE * (it["size"] * sin(minf(u * 1.3, 1.0) * PI * 0.5 + 0.0) * (1.0 - u * u) + 0.01)
			"star":
				var v: Vector3 = it["vel"]
				var t: float = it["age"]
				n.position = it["from"] + v * t + Vector3(0, -6.0 * t * t, 0)
				n.rotation = Vector3(0, t * 6.0, t * 8.0)
				n.scale = Vector3.ONE * 1.6 * (1.0 - u)
			"confetti":
				var v2: Vector3 = it["vel"]
				v2.y -= 9.0 * delta
				v2 *= 1.0 - 1.8 * delta
				it["vel"] = v2
				n.position += v2 * delta
				n.position.y = maxf(n.position.y, 0.02)
				n.rotation += (it["spin"] as Vector3) * delta
			"splash":
				var k := 0.4 + u * 0.9
				n.scale = Vector3(k, 1.0 - u * 0.6, k)
		i += 1
