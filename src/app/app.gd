class_name LooseNutsApp
extends Node
## Composition root of the full game: loads progression and the save, shows
## the mission map, runs a round for the chosen job, records the result
## (best score and stars per destination + vehicle class), then returns to
## the map. Not an autoload: this is the main scene's root node.

const CONFIG_PATH := "res://config/progression.tres"
const GAME_SCENE := "res://scenes/game.tscn"
const FADE_TIME := 0.35

@export var save_path := ProgressStore.DEFAULT_PATH
@export var settings_path := GameSettings.DEFAULT_PATH
## When false (headless tests), the map and round build no views.
@export var build_views := true

var config: ProgressionConfig
var progress: Progress
var store: ProgressStore
var map: MissionMap
var game: LooseNutsGame
var context: RoundContext
var settings := GameSettings.new()
var menu: SettingsMenu
var _fade: ColorRect
var _last_dest := ""
var _last_class := ""


func _ready() -> void:
	config = load(CONFIG_PATH) as ProgressionConfig
	for problem in config.blocking_problems():
		push_warning("Progression: " + problem)
	progress = Progress.new(config)
	store = ProgressStore.new(save_path)
	store.load_into(progress)
	settings.load_from(settings_path)
	var menu_layer := CanvasLayer.new()
	menu_layer.layer = 60
	menu_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(menu_layer)
	menu = SettingsMenu.new()
	menu.setup(settings)
	menu_layer.add_child(menu)
	menu.opened.connect(_on_menu_opened)
	menu.closed.connect(_on_menu_closed)
	menu.settings_changed.connect(_on_settings_changed)
	menu.back_to_map_requested.connect(_on_menu_back_to_map)
	menu.quit_requested.connect(func() -> void: get_tree().quit())
	if build_views:
		var layer := CanvasLayer.new()
		layer.layer = 50
		add_child(layer)
		_fade = ColorRect.new()
		_fade.color = Color(0.1, 0.08, 0.13, 1.0)
		_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
		_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(_fade)
	show_map(null)


func show_map(came_from: RoundContext) -> void:
	if game:
		game.queue_free()
		game = null
	map = MissionMap.new()
	map.name = "MissionMap"
	map.build_views = build_views
	map.setup(progress, _last_dest, _last_class, came_from)
	map.start_job.connect(_on_start_job)
	add_child(map)
	_apply_settings()
	_fade_in()


func _on_start_job(dest: DestinationDef, cls: VehicleClassDef) -> void:
	await _fade_out()
	start_round(dest, cls)


func start_round(dest: DestinationDef, cls: VehicleClassDef) -> void:
	_last_dest = dest.id
	_last_class = cls.id
	if map:
		map.queue_free()
		map = null
	context = RoundContext.from_defs(dest, cls)
	context.previous_best = progress.best_score(dest.id, cls.id)
	context.previous_stars = progress.best_stars(dest.id, cls.id)
	game = (load(GAME_SCENE) as PackedScene).instantiate() as LooseNutsGame
	game.context = context
	game.build_views = build_views
	game.round_ended.connect(_on_round_ended)
	game.exit_requested.connect(_on_exit_requested)
	game.round_reset.connect(func() -> void:
		if context:
			context.result = {})
	add_child(game)
	_apply_settings()
	_fade_in()


## Recorded the moment time runs out, so quitting at the results screen
## can't lose a new best.
func _on_round_ended() -> void:
	if game == null or context == null:
		return
	context.previous_best = progress.best_score(context.destination_id, context.class_id)
	context.previous_stars = progress.best_stars(context.destination_id, context.class_id)
	context.result = progress.record(context.destination_id, context.class_id, game.round.score, game.round.stars())
	context.result["score"] = game.round.score
	context.result["stars"] = game.round.stars()
	store.save(progress)


func _on_exit_requested() -> void:
	await _fade_out()
	show_map(context)


func _fade_out() -> void:
	if _fade == null:
		return
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, FADE_TIME)
	await tw.finished


func _fade_in() -> void:
	if _fade == null:
		return
	_fade.color.a = 1.0
	var tw := create_tween()
	tw.tween_interval(0.1)
	tw.tween_property(_fade, "color:a", 0.0, FADE_TIME)


# ------------------------------------------------- settings / pause menu

func _on_menu_opened() -> void:
	menu.can_leave_round = game != null and context != null and not game.is_leaving()
	get_tree().paused = true


func _on_menu_closed() -> void:
	get_tree().paused = false
	for inp in _active_inputs():
		inp.resync()


func _on_settings_changed() -> void:
	settings.save_to(settings_path)
	_apply_settings()


func _on_menu_back_to_map() -> void:
	get_tree().paused = false
	if game:
		game.leave_to_map()


## Pushes the Keyboard-only Test Mode settings into whatever is on screen.
func _apply_settings() -> void:
	for inp in _active_inputs():
		inp.apply_settings(settings)
	if map:
		map.keyboard_test = settings.keyboard_test_mode
	if game:
		game.keyboard_test = settings.keyboard_test_mode


func _active_inputs() -> Array[PlayerInput]:
	if game:
		return game.inputs
	if map:
		return map.inputs
	return []
