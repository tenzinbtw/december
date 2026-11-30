class_name AreaNPCs
extends RefCounted
## Ambient townsfolk for an area, spawned from a plain table in the area script
## (no hand-placed scene nodes, so moving someone is one line).
## Each entry:  {id, name, x, z, look: [x, z], anim, y?}
##   id    = the character folder under res://assets/characters/ (id/id.glb + id/faces/)
##   name  = name plate + speaker name in the dialogue file; talk: uses it in lower case
##   x, z  = where they stand (dropped onto the ground below y, default 40)
##   look  = the point they face when nobody is talking to them
##   anim  = what they do meanwhile: idle, chat, sweep, cheer, bow (see characters/npcs/source/rig_npc.py)
##           or a pose built in code (sit, fish, dig, lookout, ledge: see npc_poses.gd)
##   talk_anim = what they do while Joshpyn talks to them (default idle)
##   turn  = false: they don't turn round to talk (sitting on a ledge, fishing)
##   at_y  = exact height for their feet / seat instead of dropping onto the ground
##   seat  = height of the stool / bench top they sit on (with a sitting anim): their hips land on it
##   dir   = model folder under res://assets/characters/ when it isn't id/ (e.g. "npcs/cat_vendor")
## All NPC models are rigged, one atlas material + a face = 2 draw calls each.

const NPC_SCRIPT := preload("res://scripts/npc.gd")
const CHAR_MODEL := preload("res://scripts/character_model.gd")
## world + the hidden ramps (bleachers, stairs) on the wall layer
const GROUND_MASK := 1 | 8


static func spawn(game: Node3D, list: Array) -> Array[NPC]:
	var out: Array[NPC] = []
	var holder := Node3D.new()
	holder.name = "Townsfolk"
	game.add_child(holder)
	var shape := CapsuleShape3D.new()
	shape.radius = 0.35
	shape.height = 1.4
	for e: Dictionary in list:
		var id: String = e.id
		var dir: String = e.get("dir", id)
		var file := dir.get_file()
		var n := Node3D.new()
		n.set_script(NPC_SCRIPT)
		n.name = String(e.name).replace(" ", "")
		n.npc_id = String(e.name).to_lower()
		n.display_name = e.name
		n.rest_anim = e.get("anim", "idle")
		n.talk_anim = e.get("talk_anim", "idle")
		n.turn_to_talk = e.get("turn", true)
		var m := Node3D.new()
		m.set_script(CHAR_MODEL)
		m.name = "Model"
		m.faces_dir = "res://assets/characters/%s/faces" % dir
		m.add_child((load("res://assets/characters/%s/%s.glb" % [dir, file]) as PackedScene).instantiate())
		n.add_child(m)
		var body := StaticBody3D.new()
		body.collision_layer = 2
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.position.y = 0.7
		body.add_child(cs)
		n.add_child(body)
		var look := Marker3D.new()
		look.name = "Look"
		holder.add_child(n)
		holder.add_child(look)
		var y: float = e.at_y if e.has("at_y") else _ground_y(game, e.x, e.z, e.get("y", 40.0))
		n.position = Vector3(e.x, y, e.z)
		NpcPoses.add_to(m)
		if e.has("seat"):
			n.position.y = e.seat - NpcPoses.seated_hips(m)
		var lk: Array = e.get("look", [e.x, e.z + 1.0])
		look.position = Vector3(lk[0], n.position.y, lk[1])
		n.rest_facing = n.get_path_to(look)
		var d := look.position - n.position
		m.rotation.y = atan2(d.x, d.z)
		out.append(n)
	# start their own business once the models are ready
	for n in out:
		n.rest.call_deferred()
	return out


static func _ground_y(game: Node3D, x: float, z: float, from_y: float) -> float:
	var space := game.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, from_y, z), Vector3(x, -50, z), GROUND_MASK)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		push_warning("NPC at (%.1f, %.1f): no ground below" % [x, z])
		return 0.0
	return hit.position.y
