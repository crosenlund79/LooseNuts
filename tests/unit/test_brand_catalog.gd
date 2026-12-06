extends GutTest
## The fictional manufacturers: names, badges and which cars they build.


func test_provisional_brand_names() -> void:
	var names := BrandCatalog.all().map(func(b: Dictionary) -> String: return b["name"])
	assert_eq(names, ["Fiasco", "Wobbelwerk", "Renoodle", "Bayerbolt", "Baronstahl", "Schnellwerk", "Furore", "Lamborweenie", "Bellavelo", "Fumble", "Chevroloco", "Brikk"])


func test_each_brand_is_complete_and_has_a_badge() -> void:
	var cfg := load("res://config/progression.tres") as ProgressionConfig
	var ids := {}
	for b in BrandCatalog.all():
		assert_false(ids.has(b["id"]), "unique id")
		ids[b["id"]] = true
		for key in ["name", "tagline", "personality", "colors", "classes", "models", "engine"]:
			assert_true(b.has(key), "%s has %s" % [b["id"], key])
		for c in b["classes"]:
			assert_not_null(cfg.vehicle_class(c), "%s: class %s exists" % [b["id"], c])
		for kind in b["models"]:
			assert_true(Vehicle.MODELS.has(kind))
		var tex := BrandCatalog.logo(b["id"])
		assert_not_null(tex, "%s badge" % b["id"])
		assert_eq(AssetResolver.shared().source_of_texture("brands/logo_" + b["id"]), "template")


func test_every_available_class_has_brands_for_its_cars() -> void:
	var cfg := load("res://config/progression.tres") as ProgressionConfig
	for c in cfg.vehicle_classes:
		for kind in c.car_kinds:
			assert_gt(BrandCatalog.for_kind(kind, c.id).size(), 0, "%s / %s" % [c.id, kind])


func test_pick_respects_class() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 30:
		var b := BrandCatalog.pick_for_kind("coupe", rng, "muscle")
		assert_true(b["id"] in ["fumble", "chevroloco"])
		assert_true(BrandCatalog.model_name(b, "coupe") in ["Fumble Stampede", "Chevroloco Thunderhog"])
	assert_eq(BrandCatalog.pick_for_kind("spaceship", rng), {})
