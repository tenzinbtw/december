class_name PS1Materials
extends RefCounted
## Swaps the StandardMaterial3Ds that Godot makes when it imports a .glb for
## PS1-style shader materials (nearest texels + vertex snapping).
## Call PS1Materials.apply(node) on any imported model.

const OPAQUE := preload("res://shaders/ps1_opaque.gdshader")
const CUTOUT := preload("res://shaders/ps1_cutout.gdshader")
const WATER := preload("res://shaders/ps1_water.gdshader")
const BLEND := preload("res://shaders/ps1_blend.gdshader")
## materials that get the mipmapped shader: big surfaces seen far away or at a glancing
## angle (sea, sand, roads, walls). Up close they look the same; in the distance their
## texels no longer sparkle and crawl as the camera moves.
const WATER_MATERIALS := ["sea", "wet_sand",
		"road", "pavement", "plaza", "grass_ground", "roof", "floor_slab", "curb",
		"facade_0", "facade_1", "facade_2", "facade_3", "facade_4", "facade_5"]

static var _cache: Dictionary = {}


## see_through: alpha-blended materials stay see-through (ps1_blend) instead of
## becoming hard-edged cutouts. Only the goldfish's bowl uses this so far.
static func apply(root: Node, see_through := false) -> void:
	for mi in _mesh_instances(root):
		var mesh: Mesh = mi.mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var src: Material = mi.get_surface_override_material(i)
			if src == null:
				src = mesh.surface_get_material(i)
			if src is StandardMaterial3D:
				mi.set_surface_override_material(i, to_ps1(src, see_through))


static func to_ps1(m: StandardMaterial3D, see_through := false) -> ShaderMaterial:
	var key := [m, see_through]
	if _cache.has(key):
		return _cache[key]
	var cutout := m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
	var blend := see_through and m.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA
	var s := ShaderMaterial.new()
	s.shader = BLEND if blend else (CUTOUT if cutout else (WATER if m.resource_name in WATER_MATERIALS else OPAQUE))
	s.resource_name = m.resource_name
	s.set_shader_parameter("albedo_color", m.albedo_color)
	if m.albedo_texture:
		s.set_shader_parameter("albedo_tex", m.albedo_texture)
		s.set_shader_parameter("has_albedo_tex", true)
	if m.emission_enabled:
		s.set_shader_parameter("emission_color", m.emission)
		s.set_shader_parameter("emission_energy", min(m.emission_energy_multiplier, 2.0))
		if m.emission_texture:
			s.set_shader_parameter("emission_tex", m.emission_texture)
			s.set_shader_parameter("has_emission_tex", true)
	s.set_shader_parameter("uv_scale", m.uv1_scale)
	s.set_shader_parameter("uv_offset", m.uv1_offset)
	_cache[key] = s
	return s


static func _mesh_instances(n: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if n is MeshInstance3D:
		out.append(n)
	for c in n.get_children():
		out.append_array(_mesh_instances(c))
	return out
