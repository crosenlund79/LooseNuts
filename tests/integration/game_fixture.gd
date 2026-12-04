class_name GameFixture
extends RefCounted
## Builds a headless game (no split-screen views) with a test config.

static func make(tree: SceneTree, tweak := Callable()) -> LooseNutsGame:
	var cfg := (load("res://config/round_config.tres") as RoundConfig).duplicate() as RoundConfig
	cfg.rng_seed = 11
	cfg.first_arrival_delay = 0.2
	cfg.arrival_interval = 9999.0
	cfg.spill_chance = 0.0
	cfg.diagnose_time = 1.0
	cfg.oil_change_time = 1.0
	cfg.lift_travel_time = 0.8
	if tweak.is_valid():
		tweak.call(cfg)
	var g := (load("res://scenes/game.tscn") as PackedScene).instantiate() as LooseNutsGame
	g.config = cfg
	g.build_views = false
	tree.root.add_child(g)
	return g


static func free_game(g: LooseNutsGame) -> void:
	if is_instance_valid(g):
		g.get_parent().remove_child(g)
		g.free()
