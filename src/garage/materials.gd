class_name GarageMaterials
extends RefCounted
## Material dressing for the generated models.
##
## The asset generator (tools/asset_gen) names every glTF material after the
## palette entry it uses and bakes ambient occlusion into vertex colours.  This
## script upgrades those imported StandardMaterial3D resources by name prefix:
## AO vertex colour, rim light, clearcoat paint, emissive lamps, etc.

static var _done := {}


static func dress(root: Node) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i) as StandardMaterial3D
			if m != null:
				_style(m)


static func _style(m: StandardMaterial3D) -> void:
	var id := m.get_instance_id()
	if _done.has(id):
		return
	_done[id] = true
	var n := m.resource_name
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = false
	m.rim_enabled = true
	m.rim = 0.12
	m.rim_tint = 0.6
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	if n.begins_with("skin"):
		m.rim = 0.35
		m.rim_tint = 0.3
		m.subsurf_scatter_enabled = true
		m.subsurf_scatter_strength = 0.35
		m.subsurf_scatter_skin_mode = true
	elif n.begins_with("overall") or n.begins_with("shirt") or n.begins_with("rag") or n.begins_with("cap") or n.begins_with("glove"):
		m.rim = 0.45
		m.rim_tint = 0.25
		m.roughness = maxf(m.roughness, 0.75)
	elif n.begins_with("paint") or n.begins_with("tool_red") or n.begins_with("drum") or n.begins_with("lift"):
		m.clearcoat_enabled = true
		m.clearcoat = 0.9
		m.clearcoat_roughness = 0.12
		m.rim = 0.2
	elif n == "glass":
		m.metallic = 0.25
		m.roughness = 0.04
		m.clearcoat_enabled = true
		m.clearcoat = 1.0
		m.clearcoat_roughness = 0.02
		m.rim = 0.4
		m.rim_tint = 0.0
	elif n == "eye":
		m.roughness = 0.08
		m.rim = 0.0
		m.clearcoat_enabled = true
		m.clearcoat = 1.0
		m.clearcoat_roughness = 0.02
	elif n == "eye_glint" or n == "headlight":
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = 0.6 if n == "eye_glint" else 1.6
	elif n == "taillight" or n == "indicator":
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = 0.8
	elif n == "oil":
		m.roughness = 0.02
		m.metallic = 0.2
		m.clearcoat_enabled = true
		m.clearcoat = 1.0
		m.clearcoat_roughness = 0.0
	elif n == "star":
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = 0.9
	elif n == "smoke":
		m.rim = 0.25
		m.rim_tint = 0.5
		m.roughness = 1.0
		m.albedo_color = Color(0.86, 0.86, 0.88)
	elif n in ["chrome", "hubcap", "brass", "steel"]:
		m.rim = 0.0
