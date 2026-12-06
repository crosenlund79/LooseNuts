class_name BrandCatalog
extends RefCounted
## The fictional automotive universe (provisional names, see docs/DIRECTION.md).
## Pure data plus small lookups. Badges are replaceable graphics:
## `brands/logo_<id>` (template: res://assets/graphics/brands/template_logo_<id>.png).
##
## `models` maps a car model (Vehicle.MODELS key) to that brand's model name;
## a brand only builds the models it lists. `engine` is a description for future
## engine-audio generation (docs/audio/ENGINE_AUDIO.md), not a sound yet.

const BRANDS := [
	{
		"id": "fiasco", "name": "Fiasco", "origin": "Italy-ish",
		"tagline": "Mostly Italian. Mostly working.",
		"personality": "Cheerful little city cars with more enthusiasm than reliability. Also built the team's company car, the Fiasco Bambino.",
		"colors": ["#e8453c", "#ffd8b8"], "classes": ["junkers", "everyday"],
		"models": {"bubble": "Pandemonio"},
		"engine": "tiny air-cooled twin, rattly and eager",
	},
	{
		"id": "wobbelwerk", "name": "Wobbelwerk", "origin": "Germany-ish",
		"tagline": "Built to wobble.",
		"personality": "Sensible people's cars engineered to last forever, wobbling slightly the whole time.",
		"colors": ["#3fb8a4", "#fff4dc"], "classes": ["junkers", "everyday"],
		"models": {"bubble": "Puddel"},
		"engine": "clattery flat-four, sewing-machine chatter",
	},
	{
		"id": "renoodle", "name": "Renoodle", "origin": "France-ish",
		"tagline": "Joie de vroom.",
		"personality": "Quirky hatchbacks with noodle-soft suspension and seats like sofas.",
		"colors": ["#ffc83a", "#2c2a30"], "classes": ["junkers", "everyday"],
		"models": {"bubble": "Le Wiggle"},
		"engine": "breathy small four, sighs when idling",
	},
	{
		"id": "bayerbolt", "name": "Bayerbolt", "origin": "Bavaria-ish",
		"tagline": "Precisely too fast.",
		"personality": "Precise sports saloons for drivers who indicate only in emergencies.",
		"colors": ["#1f3c88", "#c6d0dc"], "classes": ["everyday", "classics", "sports"],
		"models": {},
		"engine": "smooth straight-six with a sharp bark",
	},
	{
		"id": "baronstahl", "name": "Baronstahl", "origin": "Germany-ish",
		"tagline": "Engineered for monocles.",
		"personality": "Stately limousines with doors that close like bank vaults.",
		"colors": ["#c9ced6", "#2a2a33"], "classes": ["classics", "sports"],
		"models": {},
		"engine": "deep, refined V8 murmur",
	},
	{
		"id": "schnellwerk", "name": "Schnellwerk", "origin": "Germany-ish",
		"tagline": "Rear-engined. Forward-thinking.",
		"personality": "Low sports cars that have looked the same for sixty years, on purpose.",
		"colors": ["#d8a63a", "#2b2b2f"], "classes": ["sports"],
		"models": {},
		"engine": "howling air-cooled flat-six",
	},
	{
		"id": "furore", "name": "Furore", "origin": "Italy-ish",
		"tagline": "Passion. Volume. Paperwork.",
		"personality": "Dramatic red supercars that arrive on a trailer more often than under their own power.",
		"colors": ["#d62828", "#ffd23f"], "classes": ["sports", "hypercars"],
		"models": {},
		"engine": "screaming high-revving V12",
	},
	{
		"id": "lamborweenie", "name": "Lamborweenie", "origin": "Italy-ish",
		"tagline": "Low. Loud. Long.",
		"personality": "Absurdly long, absurdly low wedges with a sausage-dog mascot.",
		"colors": ["#2a2a2e", "#ffcf4a"], "classes": ["hypercars"],
		"models": {},
		"engine": "shrieking V12 with crackling overrun",
	},
	{
		"id": "bellavelo", "name": "Bellavelo", "origin": "Italy-ish",
		"tagline": "Beautiful when running.",
		"personality": "Gorgeous classic roadsters that need a mechanic on speed dial.",
		"colors": ["#2e9e5b", "#fff3dc"], "classes": ["classics"],
		"models": {},
		"engine": "rorty twin-cam four",
	},
	{
		"id": "fumble", "name": "Fumble", "origin": "USA-ish",
		"tagline": "Built Fumble-tough.",
		"personality": "Big-hearted American workhorses and muscle, assembled with oven gloves.",
		"colors": ["#2b5aa0", "#fff3dc"], "classes": ["junkers", "everyday", "muscle"],
		"models": {"bubble": "Rustbucket", "coupe": "Stampede"},
		"engine": "lazy V8 burble, occasional backfire",
	},
	{
		"id": "chevroloco", "name": "Chevroloco", "origin": "USA-ish",
		"tagline": "Loco motion.",
		"personality": "Wild muscle cars with more horsepower than common sense.",
		"colors": ["#ff7a1a", "#2a2026"], "classes": ["muscle"],
		"models": {"coupe": "Thunderhog"},
		"engine": "big-block V8, lumpy cam, ground-shaking idle",
	},
	{
		"id": "brikk", "name": "Brikk", "origin": "Sweden-ish",
		"tagline": "Safely square.",
		"personality": "Boxy, indestructible estates. The safest place to be during an oil spill.",
		"colors": ["#4a6f8a", "#e9eef2"], "classes": ["everyday", "classics"],
		"models": {},
		"engine": "honest five-cylinder warble",
	},
]


static func all() -> Array:
	return BRANDS


static func get_brand(id: String) -> Dictionary:
	for b in BRANDS:
		if b["id"] == id:
			return b
	return {}


## Brands that build car model `kind` (optionally only those in a class).
static func for_kind(kind: String, class_id := "") -> Array:
	var out := []
	for b in BRANDS:
		if (b["models"] as Dictionary).has(kind) and (class_id == "" or class_id in b["classes"]):
			out.append(b)
	return out


## Brands with representative cars in a vehicle class.
static func for_class(class_id: String, kinds: PackedStringArray) -> Array:
	var out := []
	for b in BRANDS:
		if not class_id in b["classes"]:
			continue
		for k in kinds:
			if (b["models"] as Dictionary).has(k):
				out.append(b)
				break
	return out


static func pick_for_kind(kind: String, rng: RandomNumberGenerator, class_id := "") -> Dictionary:
	var list := for_kind(kind, class_id)
	if list.is_empty():
		list = for_kind(kind)
	if list.is_empty():
		return {}
	return list[rng.randi() % list.size()]


static func model_name(brand: Dictionary, kind: String) -> String:
	if brand.is_empty():
		return ""
	return "%s %s" % [brand["name"], (brand["models"] as Dictionary).get(kind, "")]


static func logo(id: String) -> Texture2D:
	return AssetResolver.shared().get_texture("brands/logo_" + id)
