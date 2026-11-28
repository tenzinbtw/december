class_name AreaUtil
## Shared setup for the areas built from the environments/source/*_1.py kit
## (Kart Park, Bangboo City, Mount Muji): PS1 materials, collision from col_* / inv_* meshes,
## footstep surfaces, decals, swaying cards, invisible edge walls and the falling-particle cloud.


## PS1 materials + collision + surfaces for an area model.
## steps: material -> surface (Surfaces.lookup), decals: material -> depth_pull,
## sway: material -> [amount, anchor]. Returns every MeshInstance3D.
static func setup_model(model: Node3D, steps: Dictionary, decals := {}, sway := {}) -> Array[MeshInstance3D]:
	PS1Materials.apply(model)
	var out: Array[MeshInstance3D] = []
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		out.append(mi)
		var n := String(mi.name)
		var hidden := n.begins_with("inv_")
		if n.begins_with("col_") or hidden:
			mi.create_trimesh_collision()
			Surfaces.tag(mi, steps)
		if hidden:
			# ramps and railings: walked on / bumped into, never seen, on the wall layer
			# so the camera doesn't bump into them
			mi.visible = false
			for b: StaticBody3D in mi.find_children("*", "StaticBody3D", false, false):
				b.collision_layer = Game.WALL_LAYER
				for c: CollisionShape3D in b.find_children("*", "CollisionShape3D", false, false):
					(c.shape as ConcavePolygonShape3D).backface_collision = true
		if n.begins_with("far_"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			if m == null:
				continue
			var mn := m.resource_name
			if decals.has(mn):
				m.set_shader_parameter("depth_pull", decals[mn])
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if sway.has(mn):
				m.set_shader_parameter("sway", sway[mn][0])
				m.set_shader_parameter("sway_anchor", sway[mn][1])
	return out


## Invisible walls round the walkable ground. play = Blender (x0, y0, w, h); Godot = (x, -y).
static func edge_walls(parent: Node, play: Rect2, height := 30.0, base := 10.0) -> void:
	var walls := StaticBody3D.new()
	walls.name = "EdgeWalls"
	walls.collision_layer = Game.WALL_LAYER
	walls.collision_mask = 0
	parent.add_child(walls)
	var r := play.grow(-0.6)
	var edges := [[Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.position.y)],
			[Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.end.y)],
			[Vector2(r.end.x, r.end.y), Vector2(r.position.x, r.end.y)],
			[Vector2(r.position.x, r.end.y), Vector2(r.position.x, r.position.y)]]
	for e: Array in edges:
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		var c := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3((b - a).length() + 2.0, height, 1.0)
		c.shape = box
		var mid := (a + b) * 0.5
		c.position = Vector3(mid.x, base, -mid.y)
		var d := (b - a).normalized()
		c.rotation.y = atan2(d.y, d.x)
		walls.add_child(c)


## Lights from the model's empties: lamp_* = warm lantern light (no shadows, fades with distance).
static func add_lamps(parent: Node3D, model: Node3D, color: Color, energy := 1.6, range_ := 7.0) -> int:
	var count := 0
	for n: Node3D in model.find_children("lamp_*", "Node3D", true, false):
		var l := OmniLight3D.new()
		l.light_color = color
		l.light_energy = energy
		l.omni_range = range_
		l.omni_attenuation = 1.4
		l.shadow_enabled = false
		l.distance_fade_enabled = true
		l.distance_fade_begin = 36.0
		l.distance_fade_length = 8.0
		parent.add_child(l)
		l.global_position = n.global_position
		count += 1
	return count
