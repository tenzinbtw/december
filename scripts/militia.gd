class_name Militia
extends RefCounted
## The Green District militia out and about (2026-11-30): gas-mask soldiers at
## their posts in the army camp, little stands built for them (a mess table,
## a plaza checkpoint), patrols walking the streets, and J. Otter at the camp
## gate trying to enrol with the fox sentry.
##
## Posts use the same table format as AreaNPCs (see area_npcs.gd); patrols add
## "route": [[x, z], ...] and optionally "loop": true / "speed". Coordinates are
## Godot x, z in the Green District (the camp is x 46..92, z -28..-76).

const POSTS := [
	# the gate: a second guard across the track from the fox sentry
	{"id": "gasmask-trooper", "name": "Trooper", "x": 53.6, "z": -55.6, "look": [40.0, -52.0], "anim": "watch"},
	# J. Otter at the gate, trying to talk his way into the army
	{"id": "otter", "name": "J. Otter", "x": 51.7, "z": -49.95, "look": [53.6, -48.6], "anim": "gesture", "talk_anim": "gesture"},
	# the sergeant at the map table with the general
	{"id": "gasmask-sergeant", "name": "Sergeant", "x": 61.9, "z": -58.95, "look": [62.0, -60.5], "anim": "chat"},
	# saluting at the flag
	{"id": "gasmask-trooper", "name": "Trooper", "x": 57.4, "z": -61.7, "look": [58.5, -64.0], "anim": "salute"},
	{"id": "gasmask-scout", "name": "Scout", "x": 58.7, "z": -61.5, "look": [58.5, -64.0], "anim": "salute"},
	# up the lookout tower with binoculars
	{"id": "gasmask-scout", "name": "Scout", "x": 55.0, "z": -71.1, "look": [62.0, -56.0], "anim": "binoculars", "at_y": 5.3},
	# loading the west mortar, guarding the east one
	{"id": "gasmask-trooper", "name": "Trooper", "x": 63.5, "z": -68.85, "look": [63.5, -70.4], "anim": "load"},
	{"id": "gasmask-trooper", "name": "Trooper", "x": 77.5, "z": -67.7, "look": [77.5, -60.0], "anim": "watch"},
	# sitting on the tank's front fender
	{"id": "gasmask-scout", "name": "Scout", "x": 78.0, "z": -50.35, "look": [72.0, -50.35], "anim": "ledge", "talk_anim": "ledge", "turn": false, "at_y": 1.13},
	# washing the truck
	{"id": "gasmask-trooper", "name": "Trooper", "x": 72.0, "z": -43.15, "look": [72.0, -41.5], "anim": "sweep"},
	# guarding the gun stockpile
	{"id": "gasmask-sergeant", "name": "Sergeant", "x": 80.8, "z": -42.6, "look": [76.0, -48.0], "anim": "watch"},
	# lunch at the mess table by the camp cook
	{"id": "gasmask-trooper", "name": "Trooper", "x": 59.9, "z": -42.75, "look": [59.9, -44.0], "anim": "sit", "turn": false, "talk_anim": "sit", "at_y": 0.45},
	{"id": "gasmask-scout", "name": "Scout", "x": 61.3, "z": -44.25, "look": [61.3, -43.0], "anim": "sit", "turn": false, "talk_anim": "sit", "at_y": 0.45},
	# the checkpoint where the main street meets the plaza
	{"id": "gasmask-trooper", "name": "Trooper", "x": 6.4, "z": -38.4, "look": [2.0, -28.0], "anim": "watch", "at_y": 0.08},
]

const PATROLS := [
	# two round the camp, one behind the other
	{"id": "gasmask-trooper", "name": "Trooper", "route": [[55.5, -47.0], [72.0, -47.0], [72.0, -57.0], [57.0, -57.0]], "loop": true},
	{"id": "gasmask-scout", "name": "Scout", "route": [[72.0, -57.0], [57.0, -57.0], [55.5, -47.0], [72.0, -47.0]], "loop": true},
	# up and down the main street, south of the plaza and north of it
	{"id": "gasmask-trooper", "name": "Trooper", "route": [[-0.4, -5.0], [-0.4, -37.0]]},
	{"id": "gasmask-sergeant", "name": "Sergeant", "route": [[0.4, -67.0], [0.4, -97.0]]},
	# along the cross street between the plaza and the camp
	{"id": "gasmask-trooper", "name": "Trooper", "route": [[14.0, -45.6], [37.0, -45.6]], "speed": 1.0},
	{"id": "gasmask-scout", "name": "Scout", "route": [[14.8, -45.0], [37.8, -45.0]], "speed": 1.0},
	# west half of the cross street, towards Industry Island
	{"id": "gasmask-trooper", "name": "Trooper", "route": [[-14.0, -57.5], [-38.0, -57.5]]},
]


static func spawn(game: Node3D) -> void:
	_stands(game)
	var posted := AreaNPCs.spawn(game, POSTS)
	var walkers := []
	for p: Dictionary in PATROLS:
		var e := p.duplicate()
		e.x = p.route[0][0]
		e.z = p.route[0][1]
		e.anim = "march"
		var nxt: Array = p.route[1]
		e.look = [nxt[0], nxt[1]]
		walkers.append(e)
	var npcs := AreaNPCs.spawn(game, walkers)
	for i in npcs.size():
		var p: Dictionary = PATROLS[i]
		# marching (Tenzin, 2026-12-02): stiff kicked-out steps, arms swinging high
		Patrol.attach(npcs[i], game, p.route, p.get("loop", false), p.get("speed", 1.1), "march")
	# the fox sentry listens to J. Otter, hands going
	var sentry := game.get_node_or_null("Sentry") as NPC
	if sentry:
		NpcPoses.add_to(sentry.model)
		sentry.rest_anim = "gesture"
		for n in posted:
			if n.npc_id == "j. otter":
				sentry.rest_facing = sentry.get_path_to(n)
		sentry.rest.call_deferred()


# --------------------------------------------------------------- stands

static func _mat(hex: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	return m


static func _box(parent: Node3D, size: Vector3, pos: Vector3, m: Material, solid := false) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = m
	mi.mesh = bm
	mi.position = pos
	parent.add_child(mi)
	if solid:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		sb.add_child(cs)
		mi.add_child(sb)
		sb.set_meta(Surfaces.META, "wood")


## A plank mess table with crate stools by the camp cook, bowls on it; and a
## sandbag checkpoint where the main street meets the plaza.
static func _stands(game: Node3D) -> void:
	var root := Node3D.new()
	root.name = "MilitiaStands"
	game.add_child(root)
	var wood := _mat("#6b4e33")
	var dark := _mat("#4f3a26")
	var crate := _mat("#66663a")
	var bowl := _mat("#8a8a7a")
	var stew := _mat("#9a6a38")
	var bag := _mat("#b5a374")
	# mess table: long side along x at z -43.5
	var t := Vector3(60.6, 0, -43.5)
	_box(root, Vector3(2.4, 0.07, 0.8), t + Vector3(0, 0.72, 0), wood, true)
	for dx in [-1.05, 1.05]:
		for dz in [-0.3, 0.3]:
			_box(root, Vector3(0.08, 0.72, 0.08), t + Vector3(dx, 0.36, dz), dark)
	for s in [[59.9, -42.75], [61.3, -44.25], [61.1, -42.75], [60.0, -44.25]]:
		_box(root, Vector3(0.5, 0.45, 0.45), Vector3(s[0], 0.225, s[1]), crate, true)
	for b in [[59.9, -43.25], [61.3, -43.75], [60.6, -43.4]]:
		_box(root, Vector3(0.2, 0.07, 0.2), Vector3(b[0], 0.79, b[1]), bowl)
		_box(root, Vector3(0.14, 0.02, 0.14), Vector3(b[0], 0.83, b[1]), stew)
	# an ammo crate on the tower for the scout to stand on (to see over the sandbags)
	_box(root, Vector3(0.6, 0.3, 0.5), Vector3(55.0, 5.15, -71.1), crate, true)
	# plaza checkpoint: a low sandbag U in front of the guard, opening behind him
	var c := Vector3(6.4, 0.08, -37.6)
	_box(root, Vector3(1.8, 0.7, 0.5), c + Vector3(0, 0.35, 0.55), bag, true)
	_box(root, Vector3(0.5, 0.7, 1.2), c + Vector3(-0.65, 0.35, -0.05), bag, true)
	_box(root, Vector3(0.5, 0.7, 1.2), c + Vector3(0.65, 0.35, -0.05), bag, true)
	PS1Materials.apply(root)
