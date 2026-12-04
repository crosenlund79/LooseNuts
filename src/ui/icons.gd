class_name Icons
extends RefCounted
## Procedural vector icons and controller button glyphs (no image files).

const INK := Color(0.16, 0.15, 0.2)

static var _font: Font


static func font() -> Font:
	if _font == null:
		var f := FontVariation.new()
		f.base_font = ThemeDB.fallback_font
		f.variation_embolden = 0.9
		_font = f
	return _font


static func text(ci: CanvasItem, s: String, center: Vector2, size: int, col: Color, outline := 0, outline_col := INK) -> void:
	size = maxi(size, 1)
	var f := font()
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	var pos := center + Vector2(-w.x * 0.5, size * 0.35)
	if outline > 0:
		ci.draw_string_outline(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, outline_col)
	ci.draw_string(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


static func text_width(s: String, size: int) -> float:
	return 0.0 if s.is_empty() else font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, maxi(size, 1)).x


static func _thick_poly(ci: CanvasItem, pts: PackedVector2Array, col: Color, w: float) -> void:
	ci.draw_polyline(pts, col, w, true)


## Draws icon `name` centred at c, roughly `s` pixels across.
static func draw(ci: CanvasItem, name: String, c: Vector2, s: float, col := INK) -> void:
	var w := maxf(2.0, s * 0.11)
	match name:
		"steer":
			ci.draw_arc(c, s * 0.38, 0, TAU, 32, col, w, true)
			ci.draw_circle(c, s * 0.09, col)
			for a in [PI * 0.5, PI * 1.15, PI * 1.85]:
				ci.draw_line(c, c + Vector2(cos(a), sin(a)) * s * 0.36, col, w, true)
		"scan":
			var o := c + Vector2(-s * 0.08, -s * 0.08)
			ci.draw_arc(o, s * 0.26, 0, TAU, 28, col, w, true)
			ci.draw_line(o + Vector2(s * 0.19, s * 0.19), c + Vector2(s * 0.4, s * 0.4), col, w * 1.6, true)
		"bay":
			ci.draw_rect(Rect2(c - Vector2(s * 0.36, s * 0.28), Vector2(s * 0.72, s * 0.56)), col, false, w)
			draw(ci, "scan", c, s * 0.55, col)
		"lift_up", "lift_down":
			var up := name == "lift_up"
			ci.draw_line(c + Vector2(-s * 0.38, s * 0.36), c + Vector2(s * 0.38, s * 0.36), col, w, true)
			var tip := c + Vector2(0, -s * 0.38 if up else s * 0.2)
			var base := c + Vector2(0, s * 0.2 if up else -s * 0.38)
			ci.draw_line(base, tip, col, w * 1.3, true)
			var d := 1.0 if up else -1.0
			ci.draw_colored_polygon(PackedVector2Array([tip + Vector2(0, -d * s * 0.06), tip + Vector2(-s * 0.2, d * s * 0.18), tip + Vector2(s * 0.2, d * s * 0.18)]), col)
		"oil":
			var pts := PackedVector2Array()
			for i in 25:
				var a := PI * 0.5 + (float(i) / 24.0 - 0.5) * PI * 1.6
				pts.append(c + Vector2(0, s * 0.1) + Vector2(cos(a), sin(a)) * s * 0.26)
			pts.append(c + Vector2(0, -s * 0.42))
			ci.draw_colored_polygon(pts, col)
			ci.draw_circle(c + Vector2(-s * 0.08, s * 0.12), s * 0.06, Color(1, 1, 1, 0.7))
		"flag":
			ci.draw_line(c + Vector2(-s * 0.3, s * 0.42), c + Vector2(-s * 0.3, -s * 0.42), col, w, true)
			for ix in 3:
				for iy in 2:
					var r := Rect2(c + Vector2(-s * 0.28 + ix * s * 0.2, -s * 0.4 + iy * s * 0.2), Vector2(s * 0.2, s * 0.2))
					ci.draw_rect(r, col if (ix + iy) % 2 == 0 else Color(1, 1, 1), true)
			ci.draw_rect(Rect2(c + Vector2(-s * 0.28, -s * 0.4), Vector2(s * 0.6, s * 0.4)), col, false, maxf(1.0, w * 0.4))
		"dock":
			ci.draw_rect(Rect2(c + Vector2(-s * 0.3, -s * 0.12), Vector2(s * 0.6, s * 0.3)), col, false, w)
			ci.draw_line(c + Vector2(0, -s * 0.42), c + Vector2(0, s * 0.02), col, w, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, s * 0.1), c + Vector2(-s * 0.15, -s * 0.08), c + Vector2(s * 0.15, -s * 0.08)]), col)
		"drop":
			ci.draw_line(c + Vector2(0, -s * 0.4), c + Vector2(0, s * 0.15), col, w, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, s * 0.3), c + Vector2(-s * 0.18, s * 0.08), c + Vector2(s * 0.18, s * 0.08)]), col)
			ci.draw_line(c + Vector2(-s * 0.35, s * 0.4), c + Vector2(s * 0.35, s * 0.4), col, w, true)
		"exit":
			ci.draw_rect(Rect2(c + Vector2(-s * 0.38, -s * 0.36), Vector2(s * 0.4, s * 0.72)), col, false, w)
			ci.draw_line(c + Vector2(-s * 0.06, 0), c + Vector2(s * 0.38, 0), col, w, true)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(s * 0.44, 0), c + Vector2(s * 0.24, -s * 0.16), c + Vector2(s * 0.24, s * 0.16)]), col)
		"warn":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.42), c + Vector2(s * 0.42, s * 0.34), c + Vector2(-s * 0.42, s * 0.34)]), Color(1.0, 0.75, 0.1))
			ci.draw_line(c + Vector2(0, -s * 0.16), c + Vector2(0, s * 0.1), INK, w, true)
			ci.draw_circle(c + Vector2(0, s * 0.22), w * 0.6, INK)
		"check":
			ci.draw_polyline(PackedVector2Array([c + Vector2(-s * 0.32, 0), c + Vector2(-s * 0.08, s * 0.25), c + Vector2(s * 0.34, -s * 0.25)]), col, w * 1.4, true)
		"wait":
			for i in 3:
				ci.draw_circle(c + Vector2((i - 1) * s * 0.26, 0), s * 0.08, col)
		"star", "star_empty":
			var pts := PackedVector2Array()
			for i in 10:
				var a := -PI * 0.5 + TAU * float(i) / 10.0
				var r := s * (0.48 if i % 2 == 0 else 0.21)
				pts.append(c + Vector2(cos(a), sin(a)) * r)
			if name == "star":
				ci.draw_colored_polygon(pts, col)
			pts.append(pts[0])
			ci.draw_polyline(pts, INK if name == "star" else col, maxf(1.5, s * 0.05), true)
		"clock":
			ci.draw_arc(c, s * 0.4, 0, TAU, 32, col, w, true)
			ci.draw_line(c, c + Vector2(0, -s * 0.26), col, w, true)
			ci.draw_line(c, c + Vector2(s * 0.2, 0), col, w, true)
		_:
			ci.draw_circle(c, s * 0.2, col)


## A controller (or keyboard) button glyph.  button: "interact" or "pickup".
static func button(ci: CanvasItem, style: String, which: String, c: Vector2, r: float, key_label := "") -> void:
	if style == "keyboard":
		var lbl := key_label
		var fs := int(r * (1.0 if lbl.length() <= 1 else 0.62))
		var w := maxf(r * 2.0, text_width(lbl, fs) + r * 0.9)
		var rect := Rect2(c - Vector2(w * 0.5, r), Vector2(w, r * 2.0))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.97, 0.96, 0.93)
		sb.border_color = INK
		sb.set_border_width_all(maxi(2, int(r * 0.14)))
		sb.border_width_bottom = maxi(3, int(r * 0.3))
		sb.set_corner_radius_all(int(r * 0.4))
		ci.draw_style_box(sb, rect)
		text(ci, lbl, c + Vector2(0, -r * 0.08), fs, INK)
		return
	var bg := Color(0.13, 0.13, 0.16)
	ci.draw_circle(c, r * 1.08, INK)
	ci.draw_circle(c, r, bg)
	var interact := which == "interact"
	match style:
		"ps":
			var col := Color(0.45, 0.65, 1.0) if interact else Color(1.0, 0.5, 0.85)
			var k := r * 0.42
			if interact:
				ci.draw_line(c + Vector2(-k, -k), c + Vector2(k, k), col, r * 0.2, true)
				ci.draw_line(c + Vector2(-k, k), c + Vector2(k, -k), col, r * 0.2, true)
			else:
				ci.draw_rect(Rect2(c - Vector2(k, k), Vector2(k * 2, k * 2)), col, false, r * 0.18)
		"nintendo":
			text(ci, "B" if interact else "Y", c + Vector2(0, -r * 0.05), int(r * 1.15), Color(0.95, 0.95, 0.95))
		_:
			var col2 := Color(0.35, 0.85, 0.3) if interact else Color(0.3, 0.6, 1.0)
			text(ci, "A" if interact else "X", c + Vector2(0, -r * 0.05), int(r * 1.15), col2)
