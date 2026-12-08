class_name MapHud
extends Control
## Mission-map overlay: total stars and the next unlock, the chosen destination
## and vehicle class (with its manufacturers' badges), the best result for that
## job and the controls. Drawn with the same vector style as the round HUD.

var map: MissionMap
var class_pop := 0.0
var _t := 0.0


func setup(m: MissionMap) -> void:
	map = m
	name = "MapHud"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(dt: float) -> void:
	_t += dt
	class_pop = maxf(0.0, class_pop - dt * 4.0)
	queue_redraw()


func _panel(rect: Rect2, k: float, bg := Color(1, 0.98, 0.93, 0.96)) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Icons.INK
	sb.set_border_width_all(int(maxf(3.0, 4.0 * k)))
	sb.set_corner_radius_all(int(22 * k))
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = int(6 * k)
	sb.shadow_offset = Vector2(0, 4 * k)
	draw_style_box(sb, rect)


func _text_left(s: String, pos: Vector2, size: int, col: Color, outline := 0) -> void:
	var f := Icons.font()
	if outline > 0:
		draw_string_outline(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Icons.INK)
	draw_string(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


func _draw() -> void:
	if map == null or size.y < 50.0:
		return
	var k := size.y / 1080.0
	var p := map.progress
	var fade := 1.0 - clampf(map._leave_t * 2.0, 0.0, 1.0) if map.leaving else 1.0
	# title + total stars
	var title := Rect2(Vector2(24 * k, 20 * k), Vector2(430 * k, 104 * k))
	_panel(title, k)
	Icons.text(self, "LOOSE NUTS!", Vector2(title.position.x + 150 * k, title.position.y + 38 * k), int(40 * k), Color(0.89, 0.27, 0.24), int(6 * k), Color(1, 1, 1))
	Icons.text(self, "Mission map", Vector2(title.position.x + 150 * k, title.position.y + 78 * k), int(24 * k), Color(0.35, 0.33, 0.4))
	Icons.draw(self, "star", Vector2(title.position.x + 318 * k, title.position.y + 52 * k), 58 * k, Color(1.0, 0.82, 0.15))
	Icons.text(self, str(p.total_stars()), Vector2(title.position.x + 384 * k, title.position.y + 50 * k), int(48 * k), Icons.INK)
	# next unlock
	var next := _next_unlock()
	if next != "":
		var w := Icons.text_width(next, int(24 * k)) + 50 * k
		var r := Rect2(Vector2(size.x - w - 24 * k, 28 * k), Vector2(w, 52 * k))
		_panel(r, k, Color(0.16, 0.15, 0.2, 0.85))
		Icons.text(self, next, r.get_center(), int(24 * k), Color(1, 0.92, 0.6))
	if fade <= 0.0:
		return
	_job_panel(k, fade)
	if map.message_t > 0.0:
		var a := clampf(map.message_t * 3.0, 0.0, 1.0)
		var s := map.message
		var w := Icons.text_width(s, int(34 * k)) + 70 * k
		var r := Rect2(Vector2(size.x * 0.5 - w * 0.5, size.y * 0.18), Vector2(w, 70 * k))
		_panel(r, k, Color(1.0, 0.93, 0.55, 0.96 * a))
		Icons.text(self, s, r.get_center(), int(34 * k), Color(Icons.INK, a))


func _next_unlock() -> String:
	var p := map.progress
	var cfg := p.config
	var stars := p.total_stars()
	var best_need := 1 << 30
	var best_name := ""
	for d in cfg.destinations:
		var need := cfg.destination_requirement(d.id)
		if need > stars and need < best_need:
			best_need = need
			best_name = d.display_name
	for c in cfg.vehicle_classes:
		var need := cfg.class_requirement(c.id)
		if c.is_available() and need > stars and need < best_need:
			best_need = need
			best_name = c.display_name
	if best_name == "":
		return ""
	return "Next: %s at %d stars" % [best_name, best_need]


func _job_panel(k: float, fade: float) -> void:
	var p := map.progress
	var nav := map.nav
	var d := nav.destination()
	var c := nav.vehicle_class()
	var w := 1500.0 * k
	var h := 330.0 * k
	var rect := Rect2(Vector2(size.x * 0.5 - w * 0.5, size.y - h - 26 * k + (1.0 - fade) * 200 * k), Vector2(w, h))
	_panel(rect, k)
	var x0 := rect.position.x + 34 * k
	var y0 := rect.position.y
	# destination column
	_text_left(d.display_name, Vector2(x0, y0 + 62 * k), int(44 * k), Icons.INK)
	var f := Icons.font()
	draw_multiline_string(f, Vector2(x0, y0 + 104 * k), d.blurb, HORIZONTAL_ALIGNMENT_LEFT, 470 * k, int(22 * k), 3, Color(0.3, 0.28, 0.35))
	if d.interior_is_placeholder:
		var tag := "PLACEHOLDER WORKSHOP"
		var tw := Icons.text_width(tag, int(18 * k)) + 30 * k
		var tr := Rect2(Vector2(x0, y0 + 196 * k), Vector2(tw, 36 * k))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1.0, 0.6, 0.2)
		sb.set_corner_radius_all(int(10 * k))
		draw_style_box(sb, tr)
		Icons.text(self, tag, tr.get_center(), int(18 * k), Color(1, 1, 1))
		_text_left("Interior reuses the first workshop for now", Vector2(x0, y0 + 262 * k), int(18 * k), Color(0.45, 0.42, 0.5))
	# vehicle class column
	var cx := rect.position.x + 560 * k
	_text_left("VEHICLE CLASS", Vector2(cx, y0 + 46 * k), int(20 * k), Color(0.45, 0.42, 0.5))
	var classes := p.config.vehicle_classes
	for i in classes.size():
		var cc := classes[i]
		var chip := Rect2(Vector2(cx + i * 92 * k, y0 + 64 * k), Vector2(80 * k, 80 * k))
		var sel := i == nav.class_index
		if sel:
			chip = chip.grow(6 * k * (1.0 + class_pop * 0.6))
		var playable := p.is_class_unlocked(cc.id)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1.0, 0.86, 0.35) if playable else Color(0.82, 0.8, 0.84)
		if sel:
			sb.border_color = Icons.INK
			sb.set_border_width_all(int(5 * k))
		sb.set_corner_radius_all(int(16 * k))
		draw_style_box(sb, chip)
		Icons.text(self, str(cc.tier), chip.get_center() + Vector2(0, -6 * k), int(36 * k), Icons.INK if playable else Color(0.5, 0.5, 0.55))
		var st := p.best_stars(d.id, cc.id)
		for s in 3:
			Icons.draw(self, "star" if s < st else "star_empty", chip.get_center() + Vector2((s - 1) * 20 * k, 26 * k), 18 * k, Color(1.0, 0.7, 0.1) if s < st else Color(0.5, 0.5, 0.55))
	_text_left(c.display_name, Vector2(cx, y0 + 192 * k), int(34 * k), Icons.INK)
	var reason := p.class_lock_reason(c.id)
	if reason != "":
		var rw := Icons.text_width(reason, int(22 * k)) + 26 * k
		var rr := Rect2(Vector2(cx + Icons.text_width(c.display_name, int(34 * k)) + 16 * k, y0 + 166 * k), Vector2(rw, 34 * k))
		var sb2 := StyleBoxFlat.new()
		sb2.bg_color = Color(0.9, 0.3, 0.25)
		sb2.set_corner_radius_all(int(10 * k))
		draw_style_box(sb2, rr)
		Icons.text(self, reason, rr.get_center(), int(22 * k), Color(1, 1, 1))
	draw_multiline_string(f, Vector2(cx, y0 + 226 * k), c.blurb, HORIZONTAL_ALIGNMENT_LEFT, 600 * k, int(20 * k), 2, Color(0.3, 0.28, 0.35))
	# manufacturer badges for this class
	var brands := BrandCatalog.for_class(c.id, c.car_kinds)
	var bx := cx
	for b in brands:
		var tex := BrandCatalog.logo(b["id"])
		if tex:
			draw_texture_rect(tex, Rect2(Vector2(bx, y0 + 270 * k), Vector2(44 * k, 44 * k)), false)
			_text_left(b["name"], Vector2(bx + 50 * k, y0 + 300 * k), int(18 * k), Color(0.3, 0.28, 0.35))
			bx += 70 * k + Icons.text_width(b["name"], int(18 * k))
	# best result + start
	var rx := rect.end.x - 330 * k
	_text_left("BEST HERE", Vector2(rx, y0 + 46 * k), int(20 * k), Color(0.45, 0.42, 0.5))
	var best := p.best_stars(d.id, c.id)
	for s in 3:
		Icons.draw(self, "star" if s < best else "star_empty", Vector2(rx + 40 * k + s * 66 * k, y0 + 98 * k), 58 * k, Color(1.0, 0.82, 0.15) if s < best else Color(0.6, 0.6, 0.65))
	var score := p.best_score(d.id, c.id) if p.has_played(d.id, c.id) else 0
	_text_left("%d pts" % score if p.has_played(d.id, c.id) else "Not played yet", Vector2(rx, y0 + 164 * k), int(26 * k), Icons.INK)
	var style := map.inputs[0].glyph_style() if not map.inputs.is_empty() else "keyboard"
	var go := Rect2(Vector2(rx - 10 * k, y0 + 214 * k), Vector2(300 * k, 76 * k))
	var ok := nav.can_start() and map.arrived()
	_panel(go, k, Color(0.3, 0.78, 0.4) if ok else Color(0.75, 0.74, 0.78))
	Icons.button(self, style, "interact", go.position + Vector2(44 * k, 38 * k), 22 * k, map.inputs[0].interact_key_label() if not map.inputs.is_empty() else "E")
	Icons.text(self, "Start job" if ok else ("Driving..." if not map.arrived() else "Locked"), go.get_center() + Vector2(30 * k, -2 * k), int(32 * k), Color(1, 1, 1), int(5 * k))
	# controls strip
	var hint := "Left / Right: drive to a garage      Up / Down: choose vehicle class      Esc: settings"
	if map.keyboard_test:
		hint = "Left / Right: drive      Up / Down or Tab: vehicle class      E, F or Enter: start      Esc: settings"
	var hw := Icons.text_width(hint, int(22 * k)) + 50 * k
	var hr := Rect2(Vector2(size.x * 0.5 - hw * 0.5, rect.position.y - 60 * k), Vector2(hw, 44 * k))
	_panel(hr, k, Color(0.16, 0.15, 0.2, 0.8))
	Icons.text(self, hint, hr.get_center(), int(22 * k), Color(1, 1, 1))
