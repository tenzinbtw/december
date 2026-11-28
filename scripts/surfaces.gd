class_name Surfaces
## What Joshpyn's feet are on, so footsteps and landings sound right.
##
## Every area builds its collision from the meshes in its .glb, and those meshes are
## merged per material, so the material name says what the ground is made of. After
## an area creates its collision it calls Surfaces.tag(mesh): that writes a "surface"
## meta on the StaticBody3D. Footsteps read it back from whatever the foot ray hit.
##
## Flat decals with no collision (rugs, the casino carpet, manholes, grass patches)
## get a thin "patch" body on PATCH_LAYER: Joshpyn never bumps into it, but the foot
## ray sees it first because it lies on top of the ground (Surfaces.add_patch).
##
## Neon puddles: the wet road's puddle mask (the same picture the reflections use)
## is sampled where the foot lands (Surfaces.add_puddles).
##
## Sounds are tools/make_step_sfx.py (step_<surface>_1..3, land_<surface>).

## Physics layer for patches. Not in the player's collision mask; the foot ray only.
const PATCH_LAYER := 32
const META := &"surface"
## Fallback when nothing says otherwise.
const DEFAULT := "concrete"

## Material name (from the .glb) -> surface. Areas can override with their own table.
const MATERIALS := {
	# beach
	"sand": "sand", "wet_sand": "sand", "sandcastle": "sand", "top_path": "sand",
	"rock": "rock", "rock_moss": "rock", "cliff": "rock", "cliff_grass": "grass",
	"ramp": "stairs_wood", "stairwood": "wood", "chairwood": "wood", "driftwood": "wood",
	"lifeguard_paint": "wood", "torchwood": "wood", "boatpaint": "wood", "palm_trunk": "wood",
	"deckchair": "rug", "towel": "rug", "cooler": "metal", "coolerlid": "metal", "pole": "metal",
	# overgrown city
	"road": "asphalt", "pavement": "concrete", "plaza": "concrete", "curb": "concrete",
	"floor_slab": "concrete", "fountain": "concrete", "grass_ground": "grass", "grass_patch": "grass",
	"metal_dark": "metal", "bus": "metal", "bark": "wood", "facade": "concrete",
	"car": "metal",
	# rust yards
	"deck": "wood", "deck_dark": "wood", "post_wood": "wood", "crate": "wood", "wall_planks": "wood",
	"grating": "grate", "steel_dark": "metal", "rust": "metal", "container": "metal",
	"barrel": "metal", "boat": "metal", "roof_tin": "tin", "wall_tin": "tin",
	"concrete": "concrete", "quay_wall": "concrete", "brick": "concrete", "tar_roof": "asphalt",
	"mud": "mud", "tyre": "rug",
	# dune bazaar
	"paving": "sandstone", "rim_stone": "sandstone", "souk_floor": "sandstone", "column": "sandstone",
	"statue_stone": "sandstone", "town_wall": "sandstone", "glyph_wall": "sandstone",
	"wall": "sandstone", "souk_wall": "sandstone", "ramp_hidden": "sandstone",
	"wood": "wood", "wood_dark": "wood", "door": "wood", "pot": "rock",
	"counter_cloth": "rug", "rug": "rug",
	# neon district (the wet ground is set up by neon_area.gd, see WET there)
	"alley": "wet", "square": "wet", "casino_base": "concrete", "casino_wall": "concrete",
	"shopwall": "concrete", "pylon": "metal", "van": "metal", "scooter": "metal", "bin": "metal",
	"cart_wood": "wood", "gold": "metal", "carpet": "rug", "manhole": "metal",
	# kart park, bangboo city, mount muji (each area also passes its own table)
	"snow": "snow", "snow_path": "snow", "snow_cap": "snow", "kerb": "concrete", "bleacher": "metal",
	"stone_step": "rock", "street": "rock", "planks": "wood",
}

## The step sounds that exist (sand and wading come from make_sfx.py; sand has no
## land_sand, the old "land" is a sand landing).
const VARIANTS := 3


## Name a material by its family: "facade_3" -> "facade", "wall_tin_red" -> "wall_tin",
## "rock.001" -> "rock". Tries the full name first, then shorter and shorter prefixes.
static func lookup(material: String, table: Dictionary) -> String:
	var name := material.get_slice(".", 0)
	while name != "":
		if table.has(name):
			return table[name]
		if MATERIALS.has(name):
			return MATERIALS[name]
		var cut := name.rfind("_")
		if cut < 0:
			break
		name = name.substr(0, cut)
	return ""


## The material name of a mesh's first surface (as it came from the .glb).
static func material_of(mi: MeshInstance3D) -> String:
	if mi.mesh == null or mi.mesh.get_surface_count() == 0:
		return ""
	var m := mi.mesh.surface_get_material(0)
	return m.resource_name if m else ""


## Writes the surface on the collision bodies Godot just made for this mesh.
## `surface` forces one; otherwise it comes from the material (with `table` first).
static func tag(mi: MeshInstance3D, table := {}, surface := "") -> void:
	if surface == "":
		surface = lookup(material_of(mi), table)
	if surface == "":
		return
	for b in mi.find_children("*", "StaticBody3D", false, false):
		b.set_meta(META, surface)


## A walk-through patch over the ground for a flat decal with no collision of its own.
## Only the mesh's upward-facing triangles lower than `max_height` (local Y) are used,
## so a merged mesh of rugs lying down and rugs hanging on lines gives only the ones
## on the floor.
static func add_patch(mi: MeshInstance3D, surface: String, max_height := 0.3) -> void:
	var faces := mi.mesh.get_faces()
	var keep := PackedVector3Array()
	for i in range(0, faces.size(), 3):
		var a := faces[i]; var b := faces[i + 1]; var c := faces[i + 2]
		var up := (b - a).cross(c - a).normalized()
		if absf(up.y) < 0.9 or maxf(a.y, maxf(b.y, c.y)) > max_height:
			continue
		# lift a little so the foot ray finds it before the ground it lies on
		keep.append_array([a + Vector3.UP * 0.02, b + Vector3.UP * 0.02, c + Vector3.UP * 0.02])
	if keep.is_empty():
		return
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(keep)
	var body := StaticBody3D.new()
	body.name = "SurfacePatch"
	body.collision_layer = PATCH_LAYER
	body.collision_mask = 0
	body.set_meta(META, surface)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	mi.add_child(body)


## Puddles: remember each triangle's UVs and the wet mask so a step can look up
## whether it landed in a puddle (mask brighter than `threshold`).
static func add_puddles(mi: MeshInstance3D, mask: Texture2D, threshold: float) -> void:
	var img := mask.get_image()
	if img == null:
		return
	if img.is_compressed():
		img.decompress()
	var uvs := PackedVector2Array()
	for s in mi.mesh.get_surface_count():
		var arr := mi.mesh.surface_get_arrays(s)
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var idx = arr[Mesh.ARRAY_INDEX]
		if idx == null or (idx as PackedInt32Array).is_empty():
			uvs.append_array(uv)
		else:
			for i: int in idx:
				uvs.append(uv[i])
	for b in mi.find_children("*", "StaticBody3D", false, false):
		b.set_meta(&"puddle_uvs", uvs)
		b.set_meta(&"puddle_faces", mi.mesh.get_faces())
		b.set_meta(&"puddle_img", img)
		b.set_meta(&"puddle_threshold", threshold)


## Which surface is under `pos` (a foot position). `collider` is what the foot ray hit.
static func at(world: World3D, pos: Vector3, collider: Object, exclude: Array[RID]) -> String:
	var surface := DEFAULT
	if collider and not collider.has_meta(META):
		# an untagged invisible wall (a railing the foot brushed): look again for real ground
		var q := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.3, pos + Vector3.DOWN * 0.3,
				1 | PATCH_LAYER, exclude)
		var hit := world.direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			collider = hit.collider
	if collider and collider.has_meta(META):
		surface = collider.get_meta(META)
	if collider and collider.has_meta(&"puddle_img") and _in_puddle(world, pos, collider, exclude):
		surface = "puddle"
	return surface


static func _in_puddle(world: World3D, pos: Vector3, body: Object, exclude: Array[RID]) -> bool:
	var q := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 0.3, pos + Vector3.DOWN * 0.3,
			(body as CollisionObject3D).collision_layer, exclude)
	var hit := world.direct_space_state.intersect_ray(q)
	if hit.is_empty() or hit.collider != body or not hit.has("face_index") or hit.face_index < 0:
		return false
	var f: int = hit.face_index
	var faces: PackedVector3Array = body.get_meta(&"puddle_faces")
	var uvs: PackedVector2Array = body.get_meta(&"puddle_uvs")
	if f * 3 + 2 >= faces.size() or f * 3 + 2 >= uvs.size():
		return false
	var local: Vector3 = (body as Node3D).global_transform.affine_inverse() * hit.position
	var bc := Geometry3D.get_triangle_barycentric_coords(local, faces[f * 3], faces[f * 3 + 1], faces[f * 3 + 2])
	var uv := uvs[f * 3] * bc.x + uvs[f * 3 + 1] * bc.y + uvs[f * 3 + 2] * bc.z
	var img: Image = body.get_meta(&"puddle_img")
	var px := Vector2i(int(fposmod(uv.x, 1.0) * img.get_width()), int(fposmod(uv.y, 1.0) * img.get_height()))
	return img.get_pixelv(px).r > float(body.get_meta(&"puddle_threshold"))
