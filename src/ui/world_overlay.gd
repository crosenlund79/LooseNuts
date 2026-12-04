class_name WorldOverlay
extends Control
## Per-view 2D layer: car status bubbles (next service step + progress), the
## owning player's button prompts, player markers and pop-up texts.

var game: LooseNutsGame
var player := 0
var cam: Camera3D
var _popups: Array[Dictionary] = []
var _t := 0.0


func setup(g: LooseNutsGame, index: int, camera: Camera3D) -> void:
	game = g
	player = index
	cam = camera
	name = "Overlay%d" % (index + 1)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.fx.text_popup.connect(_on_popup)
	g.round_reset.connect(func() -> void: _popups.clear())


func _on_popup(text: String, pos: Vector3, color: Color) -> void:
	_popups.append({"text": text, "pos": pos, "color": color, "age": 0.0})


func _process(dt: float) -> void:
	_t += dt
	var i := 0
	while i < _popups.size():
		_popups[i]["age"] += dt
		if _popups[i]["age"] > 1.6:
			_popups.remove_at(i)
		else:
			i += 1
	queue_redraw()


func _k() -> float:
	return size.y / 1080.0


func _screen(p: Vector3) -> Variant:
	if cam == null or cam.is_position_behind(p):
		return null
	return cam.unproject_position(p)


func _draw() -> void:
	if game == null or size.y < 50.0:
		return
	var k := _k()
	for v in game.cars:
		_car_bubble(v, k)
	for m in game.mechanics:
		_marker(m, k)
	_prompts(game.mechanics[player], k)
	for pp in _popups:
		var sp = _screen(pp["pos"])
		if sp == null:
			continue
		var age: float = pp["age"]
		var a := clampf(1.6 - age, 0.0, 1.0) / 1.0
		var pop := 1.0 + 0.4 * maxf(0.0, 1.0 - age * 6.0)
		var col: Color = pp["color"]
		col.a = a
		Icons.text(self, pp["text"], (sp as Vector2) + Vector2(0, -age * 50.0 * k), int(34 * k * pop), col, int(8 * k), Color(Icons.INK, a))


# ------------------------------------------------------------------ cars

func _step_icon(v: Vehicle) -> String:
	if v.mode == Vehicle.Mode.LEAVING:
		return "check"
	if v.mode == Vehicle.Mode.AUTOPILOT and not v.job.collected:
		return "wait" if game.queue.intake_id != v.job.id else "steer"
	match v.job.next_step(v.raised()):
		ServiceJob.Step.COLLECT:
			return "steer"
		ServiceJob.Step.ANALYSIS:
			return "scan" if Layout.in_analysis_bay(v.global_position) and v.driver == null else "bay"
		ServiceJob.Step.LIFT_UP:
			return "lift_up"
		ServiceJob.Step.OIL_CHANGE:
			return "oil"
		ServiceJob.Step.LIFT_DOWN:
			return "lift_down"
		ServiceJob.Step.DELIVER:
			return "flag"
	return "check"


func _car_bubble(v: Vehicle, k: float) -> void:
	var sp = _screen(v.global_position + Vector3(0, 2.55 + (1.45 if v.raised() else 0.0), 0))
	if sp == null:
		return
	var c: Vector2 = sp
	if c.x < -60 or c.x > size.x + 60 or c.y < -60 or c.y > size.y + 60:
		return
	var icon := _step_icon(v)
	var waiting := icon == "wait"
	var r := (20.0 if waiting else 29.0) * k
	var reject := v.reject_time > 0.0
	if reject:
		c.x += sin(_t * 60.0) * 6.0 * k
	var bob := sin(_t * 3.0 + float(v.job.id)) * 3.0 * k
	c.y += bob
	var fill := Color(1, 1, 1) if not waiting else Color(0.9, 0.9, 0.92, 0.85)
	if icon == "check":
		fill = Color(0.55, 0.95, 0.55)
	var ring := Icons.INK if not reject else Color(0.9, 0.15, 0.1)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.35, r * 0.8), c + Vector2(r * 0.35, r * 0.8), c + Vector2(0, r * 1.35)]), ring)
	draw_circle(c, r + 3.0 * k, ring)
	draw_circle(c, r, fill)
	Icons.draw(self, icon, c, r * 1.35, Icons.INK if not waiting else Color(0.45, 0.45, 0.5))
	# task progress ring
	var prog := -1.0
	if v.job.diagnose_progress > 0.0 and not v.job.diagnosed:
		prog = v.job.diagnose_progress
	elif v.job.oil_progress > 0.0 and not v.job.oil_changed:
		prog = v.job.oil_progress
	if prog >= 0.0:
		draw_arc(c, r + 7.0 * k, -PI * 0.5, -PI * 0.5 + TAU * prog, 40, Color(0.3, 0.9, 0.45), 6.0 * k, true)
	# service steps: scan, oil, delivered
	if not waiting:
		var steps := [v.job.diagnosed, v.job.oil_changed, v.job.delivered]
		var names := ["scan", "oil", "flag"]
		for i in 3:
			var pc := c + Vector2((i - 1) * 17.0 * k, -r - 14.0 * k)
			var done: bool = steps[i]
			var pcol := Color(0.3, 0.85, 0.4) if done else Color(0.95, 0.95, 0.95)
			if reject and not done and i < 2:
				pcol = Color(1.0, 0.35, 0.3) if fmod(_t, 0.3) < 0.15 else Color(1, 1, 1)
			draw_circle(pc, 7.5 * k, Icons.INK)
			draw_circle(pc, 5.5 * k, pcol)
	if reject:
		var miss := v.job.missing_steps()
		var x0 := c.x + r + 14.0 * k
		for s in miss:
			var mc := Vector2(x0, c.y)
			draw_circle(mc, 17.0 * k, Color(0.9, 0.15, 0.1))
			draw_circle(mc, 14.0 * k, Color(1, 1, 1))
			Icons.draw(self, "scan" if s == ServiceJob.Step.ANALYSIS else "oil", mc, 22.0 * k)
			x0 += 38.0 * k


# ------------------------------------------------------------------ players

func _marker(m: Mechanic, k: float) -> void:
	var p := m.global_position + Vector3(0, 2.05, 0)
	if m.car:
		p = m.car.global_position + Vector3(0, 1.9, 0)
	var sp = _screen(p)
	if sp == null:
		return
	var c: Vector2 = sp
	var own := m.player == player
	var s := (13.0 if own else 11.0) * k
	draw_colored_polygon(PackedVector2Array([c + Vector2(-s, -s * 1.2), c + Vector2(s, -s * 1.2), c + Vector2(0, 0)]), Icons.INK)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-s + 3 * k, -s * 1.2 + 2 * k), c + Vector2(s - 3 * k, -s * 1.2 + 2 * k), c + Vector2(0, -3.5 * k)]), m.color)
	Icons.text(self, "P%d" % (m.player + 1), c + Vector2(0, -s * 2.3), int(20 * k), m.color, int(6 * k))


func _prompts(m: Mechanic, k: float) -> void:
	if m.frozen or m.actions.is_empty() or m.is_down():
		return
	var anchor := m.global_position + Vector3(0, 2.75, 0)
	if m.state == Mechanic.State.DRIVING and m.car:
		anchor = m.car.global_position + Vector3(0, 0.0, m.car.length * 0.5 + 0.9)
	# prompts only while the player is in control (not mid-hop, cheering or fallen)
	if m.state not in [Mechanic.State.FREE, Mechanic.State.WORKING, Mechanic.State.DRIVING]:
		return
	var sp = _screen(anchor)
	if sp == null:
		return
	var c: Vector2 = sp
	var shake := 0.0
	if game.refused.get(m, 0.0) > 0.0:
		shake = sin(_t * 70.0) * 6.0 * k
	var rows := []
	for b in ["interact", "pickup"]:
		if m.actions.has(b):
			rows.append([b, m.actions[b]])
	var y := c.y - (rows.size() - 1) * 46.0 * k
	for row in rows:
		var a: Dictionary = row[1]
		var en: bool = a.get("enabled", false)
		var label: String = a.get("label", "")
		var fs := int(26 * k)
		var tw := Icons.text_width(label, fs)
		var w := tw + 92.0 * k
		var rect := Rect2(Vector2(c.x - w * 0.5 + shake, y - 21.0 * k), Vector2(w, 42.0 * k))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 1, 1, 0.95) if en else Color(0.75, 0.75, 0.78, 0.9)
		sb.border_color = Icons.INK if en else Color(0.45, 0.45, 0.5)
		sb.set_border_width_all(int(maxf(2.0, 3.0 * k)))
		sb.set_corner_radius_all(int(21 * k))
		draw_style_box(sb, rect)
		var gc := Vector2(rect.position.x + 22.0 * k, y)
		if a.get("kind", "") == "stop":
			Icons.draw(self, "oil" if a.get("icon", "") == "oil" else "scan", gc, 30.0 * k)
		else:
			var style := m.input.glyph_style()
			var key := m.input.interact_key_label() if row[0] == "interact" else m.input.pickup_key_label()
			Icons.button(self, style, row[0], gc, 15.0 * k, key)
		Icons.draw(self, a.get("icon", ""), Vector2(rect.end.x - 24.0 * k, y), 28.0 * k, Icons.INK if en else Color(0.4, 0.4, 0.45))
		Icons.text(self, label, Vector2(rect.position.x + 42.0 * k + tw * 0.5, y - 2.0 * k), fs, Icons.INK if en else Color(0.35, 0.35, 0.4))
		y += 46.0 * k
