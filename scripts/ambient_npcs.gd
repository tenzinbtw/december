class_name AmbientNPCs
## The townsfolk of an area: puts each one on the ground at their spot, facing the way they
## face when nobody is talking to them, with a body to bump into and a dialogue id.
## Models live in assets/characters/npcs/<model>/<model>.glb (+ faces/), built by the NPC kit
## (/mnt/project-files/characters/npc-kit/source, one spec per character).
##
## Each entry: {id, name, model, at: Vector3 (y = roughly the ground height there), face: degrees
## (0 = looking north/-Z, 90 = west), anim: "idle" (optional)}.
## The dialogue file picks blocks with `talk: <id>`; a speaker's name in the file is their `name`
## lowercased, so `id` must equal `name` lowercased (e.g. id "vendor", name "Vendor").

const SHAPE_RADIUS := 0.35


static func spawn(game: Game, list: Array) -> Array[NPC]:
	var out: Array[NPC] = []
	var shape := CylinderShape3D.new()
	shape.radius = SHAPE_RADIUS
	shape.height = 1.4
	for e: Dictionary in list:
		var n := NPC.new()
		n.name = String(e.name).replace(" ", "")
		n.npc_id = e.id
		n.display_name = e.name
		n.rest_anim = e.get("anim", "idle")
		var m := CharacterModel.new()
		m.name = "Model"
		m.faces_dir = "res://assets/characters/npcs/%s/faces" % e.model
		m.rotation.y = PI
		var glb: PackedScene = load("res://assets/characters/npcs/%s/%s.glb" % [e.model, e.model])
		m.add_child(glb.instantiate())
		n.add_child(m)
		var body := StaticBody3D.new()
		body.collision_layer = 2
		var c := CollisionShape3D.new()
		c.shape = shape
		c.position.y = 0.7
		body.add_child(c)
		n.add_child(body)
		# what they look at when idle: a marker a couple of metres ahead
		var look := Marker3D.new()
		look.name = "Look"
		var a := deg_to_rad(float(e.get("face", 0.0)))
		look.position = Vector3(-sin(a), 0, -cos(a)) * 2.0
		n.add_child(look)
		n.rest_facing = NodePath("Look")
		var at: Vector3 = e.at
		n.position = at
		game.add_child(n)
		_drop(game, n, at)
		n.model.rotation.y = a + PI   # face the way they face at rest straight away
		n.model.play_anim(n.rest_anim)
		out.append(n)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--npc-shots="):
			game.add_child(load("res://scripts/npc_shots.gd").new())
	return out


## Onto the ground under the spot: a ray from a little above their rough height (so awnings,
## arches and roofs overhead don't catch it).
static func _drop(game: Game, n: Node3D, at: Vector3) -> void:
	var from := Vector3(at.x, at.y + 2.5, at.z)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 8.0)
	q.collision_mask = 1
	var ex: Array[RID] = [game.player.get_rid()]
	for b in n.find_children("*", "CollisionObject3D", true, false):
		ex.append(b.get_rid())
	q.exclude = ex
	var hit := game.get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		n.global_position.y = hit.position.y
	else:
		push_warning("%s: no ground under %s" % [n.name, at])
