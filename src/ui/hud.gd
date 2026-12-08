class_name Hud
extends Control
## Shared HUD across both halves of the split screen: round timer, score and
## star progress, the start banner, a short controls reminder and the
## end-of-round results with a controller-friendly restart.

const HELP_TIME := 14.0

var game: LooseNutsGame
var _t := 0.0
var _round_t := 0.0
var _score_pop := 0.0
var _last_score := 0


func setup(g: LooseNutsGame) -> void:
	game = g
	name = "Hud"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.round_reset.connect(func() -> void:
		_round_t = 0.0
		_last_score = 0)


func _process(dt: float) -> void:
	_t += dt
	_round_t += dt
	if game.round.score != _last_score:
		_last_score = game.round.score
		_score_pop = 1.0
	_score_pop = maxf(0.0, _score_pop - dt * 2.5)
	queue_redraw()


func _draw() -> void:
	if game == null or size.y < 50.0:
		return
	var k := size.y / 1080.0
	var cx := size.x * 0.5
	_top_panel(cx, k)
	if game.context:
		_job_chip(cx, k)
	for i in game.mechanics.size():
		_player_tag(i, k)
	if _round_t < 1.6 and game.phase == LooseNutsGame.Phase.PLAYING:
		var u := _round_t / 1.6
		var s := 1.0 + 0.6 * maxf(0.0, 1.0 - u * 5.0)
		Icons.text(self, "GO!", Vector2(cx, size.y * 0.4), int(150 * k * s), Color(1.0, 0.85, 0.2, 1.0 - maxf(0.0, u - 0.7) / 0.3), int(18 * k))
	if _round_t < HELP_TIME and game.phase == LooseNutsGame.Phase.PLAYING:
		var a := clampf((HELP_TIME - _round_t) / 1.5, 0.0, 1.0)
		for i in 2:
			_help(i, k, a)
	if game.phase == LooseNutsGame.Phase.ENDED:
		_results(k)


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


func _top_panel(cx: float, k: float) -> void:
	var r := game.round
	var w := 430.0 * k
	var rect := Rect2(Vector2(cx - w * 0.5, 14.0 * k), Vector2(w, 96.0 * k))
	_panel(rect, k)
	var secs := int(ceil(r.time_left))
	var tstr := "%d:%02d" % [secs / 60, secs % 60]
	var urgent := r.time_left <= 30.0 and r.running
	var tcol := Icons.INK if not urgent else Color(0.9, 0.15, 0.1)
	var tpulse := 1.0 + (0.12 * maxf(0.0, sin(_t * 8.0)) if urgent else 0.0)
	Icons.draw(self, "clock", Vector2(rect.position.x + 40.0 * k, rect.position.y + 40.0 * k), 40.0 * k, tcol)
	Icons.text(self, tstr, Vector2(rect.position.x + 130.0 * k, rect.position.y + 38.0 * k), int(52 * k * tpulse), tcol)
	# score
	var sp := 1.0 + 0.35 * _score_pop
	Icons.text(self, str(r.score), Vector2(rect.position.x + 315.0 * k, rect.position.y + 38.0 * k), int(52 * k * sp), Color(0.85, 0.45, 0.05), int(4 * k), Color(1, 1, 1))
	Icons.text(self, "PTS", Vector2(rect.position.x + 395.0 * k, rect.position.y + 44.0 * k), int(22 * k), Icons.INK)
	# star progress
	var th := game.config.star_thresholds
	for i in th.size():
		var on := r.score >= th[i]
		var sc := Vector2(rect.position.x + w * 0.5 + (i - 1) * 46.0 * k, rect.end.y - 14.0 * k)
		Icons.draw(self, "star" if on else "star_empty", sc, 36.0 * k, Color(1.0, 0.82, 0.15) if on else Color(0.55, 0.55, 0.6))


## Which job this is, and an honest note that the interior is a stand-in.
func _job_chip(cx: float, k: float) -> void:
	var c := game.context
	var s := "%s  -  %s" % [c.destination_name, c.class_name_text]
	var fs := int(22 * k)
	var tag := "placeholder workshop" if c.placeholder_interior else ""
	var w := Icons.text_width(s, fs) + 40 * k + (Icons.text_width(tag, int(16 * k)) + 30 * k if tag != "" else 0.0)
	var r := Rect2(Vector2(cx - w * 0.5, 118 * k), Vector2(w, 40 * k))
	_panel(r, k, Color(0.16, 0.15, 0.2, 0.85))
	var tx := r.position.x + 20 * k + Icons.text_width(s, fs) * 0.5
	Icons.text(self, s, Vector2(tx, r.get_center().y), fs, Color(1, 1, 1))
	if tag != "":
		var tw := Icons.text_width(tag, int(16 * k)) + 20 * k
		var tr := Rect2(Vector2(r.end.x - tw - 12 * k, r.position.y + 7 * k), Vector2(tw, 26 * k))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1.0, 0.6, 0.2)
		sb.set_corner_radius_all(int(8 * k))
		draw_style_box(sb, tr)
		Icons.text(self, tag, tr.get_center(), int(16 * k), Color(1, 1, 1))


func _player_tag(i: int, k: float) -> void:
	var m := game.mechanics[i]
	var half := size.x * 0.5
	var x := 18.0 * k + half * i
	var style := m.input.glyph_style()
	var dev := "Keyboard (WASD + E / Q)" if i == 0 else "Keyboard (Arrows + Enter / %s)" % m.input.pickup_key_label()
	if style != "keyboard":
		dev = "Controller %d" % (m.input.joy_device + 1)
	var label := "P%d  %s" % [i + 1, dev]
	var w := Icons.text_width(label, int(24 * k)) + 40.0 * k
	var rect := Rect2(Vector2(x, size.y - 58.0 * k), Vector2(w, 42.0 * k))
	_panel(rect, k, Color(m.color, 0.92))
	Icons.text(self, label, rect.get_center() + Vector2(0, -2 * k), int(24 * k), Color(1, 1, 1), int(5 * k))


func _help(i: int, k: float, a: float) -> void:
	var m := game.mechanics[i]
	var half := size.x * 0.5
	var style := m.input.glyph_style()
	var cx := half * i + half * 0.5
	var y := size.y - 120.0 * k
	var w := 640.0 * k
	var rect := Rect2(Vector2(cx - w * 0.5, y - 30.0 * k), Vector2(w, 60.0 * k))
	_panel(rect, k, Color(1, 0.98, 0.93, 0.9 * a))
	var x := rect.position.x + 34.0 * k
	var fs := int(22 * k)
	var col := Color(Icons.INK, a)
	Icons.button(self, style, "interact", Vector2(x, y), 15.0 * k, m.input.interact_key_label())
	x += 30.0 * k
	Icons.text(self, "Use / drive", Vector2(x + 55.0 * k, y), fs, col)
	x += 150.0 * k
	Icons.button(self, style, "pickup", Vector2(x, y), 15.0 * k, m.input.pickup_key_label())
	x += 30.0 * k
	Icons.text(self, "Grab / drop", Vector2(x + 55.0 * k, y), fs, col)
	x += 160.0 * k
	var drive := "RT gas  LT brake" if style != "keyboard" else ("W gas  S brake" if i == 0 else "Up gas  Down brake")
	if style == "ps":
		drive = "R2 gas  L2 brake"
	elif style == "nintendo":
		drive = "ZR gas  ZL brake"
	Icons.text(self, drive, Vector2(x + 100.0 * k, y), fs, col)


func _results(k: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.04, 0.08, minf(0.55, game.end_time * 1.2)))
	var cx := size.x * 0.5
	var cy := size.y * 0.5
	var pop := minf(1.0, game.end_time * 3.0)
	var w := 760.0 * k * (0.7 + 0.3 * pop)
	var h := 560.0 * k * (0.7 + 0.3 * pop)
	var rect := Rect2(Vector2(cx - w * 0.5, cy - h * 0.5), Vector2(w, h))
	_panel(rect, k)
	var r := game.round
	Icons.text(self, "TIME'S UP!", Vector2(cx, rect.position.y + 70.0 * k), int(76 * k), Color(0.9, 0.3, 0.15), int(6 * k), Color(1, 1, 1))
	Icons.text(self, "Cars delivered:  %d" % r.delivered, Vector2(cx, rect.position.y + 165.0 * k), int(40 * k), Icons.INK)
	Icons.text(self, "Points:  %d" % r.score, Vector2(cx, rect.position.y + 225.0 * k), int(40 * k), Icons.INK)
	var stars := r.stars()
	for i in 3:
		var appear := clampf((game.end_time - 0.5 - i * 0.35) * 4.0, 0.0, 1.0)
		var on := i < stars and appear > 0.0
		var s := 96.0 * k * (1.0 + (0.5 * sin(appear * PI) if on else 0.0))
		Icons.draw(self, "star" if on else "star_empty", Vector2(cx + (i - 1) * 120.0 * k, rect.position.y + 340.0 * k), s, Color(1.0, 0.82, 0.15) if on else Color(0.7, 0.7, 0.74))
	var verdict: String = ["Customers are... concerned.", "Not bad, grease monkeys!", "Smooth operators!", "Legendary garage!"][stars]
	Icons.text(self, verdict, Vector2(cx, rect.position.y + 430.0 * k), int(30 * k), Color(0.35, 0.33, 0.4))
	if game.context:
		_map_results(rect, cx, k)
		return
	if game.end_time > 1.2:
		var y := rect.end.y - 55.0 * k
		var a := 0.6 + 0.4 * sin(_t * 5.0)
		var x := cx - 210.0 * k
		Icons.text(self, "Press", Vector2(x, y), int(32 * k), Color(Icons.INK, a))
		x += 70.0 * k
		for m in game.mechanics:
			Icons.button(self, m.input.glyph_style(), "interact", Vector2(x, y), 20.0 * k, m.input.interact_key_label())
			x += 60.0 * k
		Icons.text(self, "to play again", Vector2(x + 110.0 * k, y), int(32 * k), Color(Icons.INK, a))


## Results when the round came from the mission map: progress and two choices.
func _map_results(rect: Rect2, cx: float, k: float) -> void:
	var res := game.context.result
	var line := ""
	if int(res.get("stars_gained", 0)) > 0:
		line = "New best!  +%d progression star%s" % [int(res["stars_gained"]), "" if int(res["stars_gained"]) == 1 else "s"]
	elif res.get("new_best", false):
		line = "New best score!  (no new stars)"
	elif not res.is_empty():
		line = "Best here: %d pts. Only improvements earn stars." % game.context.previous_best
	if line != "":
		Icons.text(self, line, Vector2(cx, rect.position.y + 478.0 * k), int(26 * k), Color(0.2, 0.55, 0.25) if res.get("new_best", false) else Color(0.4, 0.38, 0.45))
	if game.end_time <= 1.2:
		return
	var y := rect.end.y - 40.0 * k
	var a := 0.6 + 0.4 * sin(_t * 5.0)
	var col := Color(Icons.INK, a)
	if game.keyboard_test:
		# Keyboard-only Test Mode: show which choice Enter activates (Tab moves it)
		var fr := Rect2(Vector2(cx - 320.0 * k, y - 26.0 * k), Vector2(300.0 * k, 52.0 * k)) if game.result_focus == 0 else Rect2(Vector2(cx + 50.0 * k, y - 26.0 * k), Vector2(270.0 * k, 52.0 * k))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1.0, 0.86, 0.35, 0.9)
		sb.set_corner_radius_all(int(12 * k))
		draw_style_box(sb, fr)
		Icons.text(self, "Tab: switch   Enter: select", Vector2(cx, rect.end.y + 26.0 * k), int(20 * k), Color(1, 1, 1), int(4 * k))
	var x := cx - 300.0 * k
	for m in game.mechanics:
		Icons.button(self, m.input.glyph_style(), "interact", Vector2(x, y), 18.0 * k, m.input.interact_key_label())
		x += 48.0 * k
	Icons.text(self, "Back to map", Vector2(x + 70.0 * k, y), int(28 * k), col)
	x = cx + 70.0 * k
	for m in game.mechanics:
		Icons.button(self, m.input.glyph_style(), "pickup", Vector2(x, y), 18.0 * k, m.input.pickup_key_label())
		x += 48.0 * k
	Icons.text(self, "Play again", Vector2(x + 64.0 * k, y), int(28 * k), col)
