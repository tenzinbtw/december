class_name IndustryIsland
extends RefCounted
## Industry Island at work (2026-11-30, Tenzin asked): the townsfolk at their
## jobs with props, the scrap robots doing the menial work round the yards, and
## the raccoon tinkerer in his workshop (now walk-in, see workshop_interior.gd).
##
## Coordinates are Godot x, z in rust_yards_1.tscn: the quay is x -6..12, the
## main boardwalk ("spine") runs west along z 0, the workshop pier is x -40..-14,
## z -26..-42, the market deck x -66..-56, z -7..7.

const NPC_SCRIPT := preload("res://scripts/npc.gd")
const ROBOT_SCRIPT := preload("res://scripts/robot_model.gd")
const ROBOT_GLB := "res://assets/characters/robot/robot.glb"

## Townsfolk (AreaNPCs format). Names are placeholders: Tenzin names them in
## dialogue/industry_island.txt and here.
const TOWNSFOLK := [
	# the dockhand ticks off the crates on her clipboard while the stacker bot shuffles them
	{"id": "bulldog", "name": "Dockhand", "x": 3.7, "z": 1.2, "look": [1.0, 1.2], "anim": "clipboard", "talk_anim": "idle", "y": 3.0},
	# the mechanic bent over a broken-down robot by the plane
	{"id": "opossum", "name": "Mechanic", "x": -21.9, "z": -28.6, "look": [-22.9, -28.6], "anim": "tinker", "y": 3.0},
	# the welder on the plane's wing, torch going
	{"id": "hippo", "name": "Welder", "x": -20.0, "z": -31.7, "look": [-18.6, -30.7], "anim": "weld", "y": 3.0},
	# the scrapper picking through a scrap pile by the market fire drum
	{"id": "rat", "name": "Scrapper", "x": -58.4, "z": -1.9, "look": [-58.4, -3.1], "anim": "rummage", "y": 3.0},
	# the pipe fitter turning a valve at the edge of the north walkway, just off the boardwalk
	{"id": "mole", "name": "Pipe Fitter", "x": -16.3, "z": -3.2, "look": [-14.0, -3.2], "anim": "crank", "y": 3.0},
	# the junk trader out in front of her market stall, hawking
	{"id": "crow", "name": "Junk Trader", "x": -63.05, "z": -4.25, "look": [-60.0, -4.25], "anim": "gesture", "y": 3.0},
]

## The robots: name (talk: in the dialogue file, lower case), paint job, where
## they start, and their job (see robot_task.gd and _jobs below).
const ROBOTS := [
	{"name": "Stacker Bot", "variant": 2, "x": 1.95, "z": 5.5, "job": "stack"},
	{"name": "Sweeper Bot", "variant": 1, "x": -7.0, "z": -0.45, "job": "sweep"},
	{"name": "Baler Bot", "variant": 3, "x": -36.2, "z": -31.0, "job": "bale"},
	{"name": "Hauler Bot", "variant": 4, "x": -35.0, "z": -28.0, "job": "haul"},
	{"name": "Fetch Bot", "variant": 1, "x": -21.4, "z": -35.9, "job": "fetch"},
	{"name": "Sleepy Bot", "variant": 2, "x": -31.0, "z": -35.2, "job": "charge"},
	{"name": "Broken Bot", "variant": 3, "x": -23.0, "z": -28.6, "job": "broken"},
]


static func spawn(game: Node3D) -> void:
	WorkshopInterior.build(game)
	var props := Node3D.new()
	props.name = "IndustryProps"
	game.add_child(props)
	var folk := AreaNPCs.spawn(game, TOWNSFOLK)
	var tinkerer := _tinkerer(game)
	folk.append(tinkerer)
	var piles := _piles(props)
	var bots := {}
	for r: Dictionary in ROBOTS:
		bots[r.job] = _robot(game, r)
	# their jobs, once everything's in the tree
	_jobs.call_deferred(game, bots, piles)
	_folk_props.call_deferred(game, folk, bots, props)
	_half_built_robot.call_deferred(game)


# ------------------------------------------------------------------ robots

static func _robot(game: Node3D, r: Dictionary) -> NPC:
	var n := Node3D.new()
	n.set_script(NPC_SCRIPT)
	n.name = String(r.name).replace(" ", "")
	n.npc_id = String(r.name).to_lower()
	n.display_name = r.name
	n.rest_anim = "idle"
	n.talk_anim = "beep"
	var m := Node3D.new()
	m.set_script(ROBOT_SCRIPT)
	m.name = "Model"
	m.variant = r.variant
	m.faces_dir = "res://assets/characters/robot/faces"
	m.add_child((load(ROBOT_GLB) as PackedScene).instantiate())
	n.add_child(m)
	var body := StaticBody3D.new()
	body.collision_layer = 2
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.8, 1.0, 0.7)
	cs.shape = sh
	cs.position.y = 0.5
	body.add_child(cs)
	n.add_child(body)
	game.add_child(n)
	n.position = Vector3(r.x, AreaNPCs._ground_y(game, r.x, r.z, 3.0), r.z)
	return n


static func _piles(parent: Node3D) -> Dictionary:
	var P := {}
	# the quay: two crate stacks the stacker bot moves back and forth
	P.crates_a = RobotPile.make(parent, "crate", Vector3(1.0, 0, 5.5), Vector3(1.95, 0, 5.5), 6, 8, "grid")
	P.crates_b = RobotPile.make(parent, "crate", Vector3(1.0, 0, -3.0), Vector3(1.95, 0, -3.0), 0, 8, "grid")
	# the yard: scrap heap (endless) -> baler -> bale stack -> hauler -> skip
	P.heap = RobotPile.make(parent, "scrap", Vector3(-38.4, 0, -31.6), Vector3(-37.4, 0, -31.0), 0)
	P.heap.endless = true
	P.bales = RobotPile.make(parent, "bale", Vector3(-35.2, 0, -27.0), Vector3(-35.2, 0, -27.9), 2, 8, "grid")
	P.skip = RobotPile.make(parent, "bale", Vector3(-29.2, 0.5, -27.0), Vector3(-29.2, 0, -27.95), 0)
	P.skip.sink = true
	_skip(parent, Vector3(-29.2, 0, -27.0))
	# in the workshop: the parts bin -> the tinkerer's bench
	P.parts = RobotPile.make(parent, "part", WorkshopInterior.PARTS_BIN + Vector3(0, 0.35, 0), WorkshopInterior.PARTS_BIN + Vector3(-0.95, 0, 0), 0)
	P.parts.endless = true
	P.bench = RobotPile.make(parent, "part", WorkshopInterior.BENCH_DROP, WorkshopInterior.BENCH_DROP + Vector3(0, -WorkshopInterior.BENCH_TOP, 1.15), 0)
	P.bench.sink = true
	return P


static func _jobs(game: Node3D, bots: Dictionary, P: Dictionary) -> void:
	RobotTask.attach(bots.stack, game, [
		{"go": "src"}, {"face": "src"}, {"pick": "src"},
		{"go": "dst"}, {"face": "dst"}, {"drop": "dst"},
	], {"src": P.crates_a, "dst": P.crates_b}, 0.8)
	RobotTask.attach(bots.sweep, game, [
		{"go": [-14.2, -0.45], "mode": "sweep"}, {"wait": 2.0}, {"face": [-14.2, 0.5]}, {"wait": 1.5},
		{"go": [-7.0, -0.45], "mode": "sweep"}, {"wait": 2.0},
	], {}, 0.45)
	RobotTask.attach(bots.bale, game, [
		{"go": "heap"}, {"face": "heap"}, {"pick": "heap"},
		{"go": [-36.4, -29.0]}, {"face": [-36.4, -27.0]}, {"compact": 3.0}, {"make": "bales"}, {"wait": 1.0},
	], {"heap": P.heap, "bales": P.bales}, 0.7)
	RobotTask.attach(bots.haul, game, [
		{"wait": 1.5}, {"go": "bales"}, {"face": "bales"}, {"pick": "bales"},
		{"go": "skip"}, {"face": "skip"}, {"drop": "skip"},
	], {"bales": P.bales, "skip": P.skip}, 0.9)
	RobotTask.attach(bots.fetch, game, [
		{"go": "parts"}, {"face": "parts"}, {"pick": "parts"},
		{"go": [-22.6, -38.0]}, {"go": "bench"}, {"face": "bench"}, {"drop": "bench"}, {"wait": 2.0, "mode": "beep"},
		{"go": [-22.6, -38.0]},
	], {"parts": P.parts, "bench": P.bench}, 0.8)
	# the sleepy one charges in its dock, facing out into the room
	var ch: NPC = bots.charge
	ch.model.rotation.y = PI / 2
	ch.rest_anim = "sleep"
	(ch.model as RobotModel).set_sleeping(true)
	# the broken one: lid up, eyes shut, waiting for the mechanic
	var br: NPC = bots.broken
	br.model.rotation.y = -PI / 2
	br.rest_anim = "sleep"
	(br.model as RobotModel).set_sleeping(true)


## An open steel skip the hauler tips bales into.
static func _skip(parent: Node3D, at: Vector3) -> void:
	var root := Node3D.new()
	root.name = "Skip"
	parent.add_child(root)
	root.global_position = at
	var m := WorkshopInterior._tex("container_green")
	WorkshopInterior._box(root, Vector3(1.6, 0.08, 1.1), Vector3(0, 0.04, 0), m)
	WorkshopInterior._box(root, Vector3(1.6, 0.7, 0.08), Vector3(0, 0.35, -0.51), m)
	WorkshopInterior._box(root, Vector3(1.6, 0.55, 0.08), Vector3(0, 0.275, 0.51), m)
	for x in [-0.76, 0.76]:
		WorkshopInterior._box(root, Vector3(0.08, 0.7, 1.1), Vector3(x, 0.35, 0), m)
	WorkshopInterior._box(root, Vector3(1.6, 0.6, 1.1), Vector3(0, 0.3, 0), null, true)
	# junk already in it
	WorkshopInterior._box(root, Vector3(1.4, 0.05, 0.9), Vector3(0, 0.45, 0), RobotPile._img_mat("bale", RobotPile._bale_img()))
	PS1Materials.apply(root)


# ------------------------------------------------------------------ the tinkerer

## The raccoon tinkerer at his workbench, back to the door, tinkering.
static func _tinkerer(game: Node3D) -> NPC:
	var list := AreaNPCs.spawn(game, [{"id": "raccoon", "name": "Tinkerer", "x": WorkshopInterior.TINKERER_AT.x,
			"z": WorkshopInterior.TINKERER_AT.z, "look": [-25.5, -41.0], "anim": "tinker", "y": 3.0}])
	return list[0]


## A robot being built on the assembly table: no head yet (it's lying beside it), one arm off.
static func _half_built_robot(game: Node3D) -> void:
	var m := Node3D.new()
	m.set_script(ROBOT_SCRIPT)
	m.name = "HalfBuiltRobot"
	m.variant = 4
	m.faces_dir = "res://assets/characters/robot/faces"
	m.add_child((load(ROBOT_GLB) as PackedScene).instantiate())
	game.add_child(m)
	var t := WorkshopInterior.TABLE_AT
	m.global_position = t + Vector3(-0.3, 0.62, -0.1)
	m.rotation.y = 0.5
	var rm := m as RobotModel
	rm.set_process(false)
	rm.play_anim("compact")   # lid open
	rm.body.rotation.z = 0.0
	rm.set_sleeping(true)
	rm.arm_r.hide()
	var head := rm.head
	head.reparent(game)
	head.global_position = t + Vector3(0.55, 0.63, 0.1)
	head.rotation = Vector3(0, -0.6, 0.25)


# ------------------------------------------------------------------ folk props

static func _folk_props(game: Node3D, folk: Array, bots: Dictionary, parent: Node3D) -> void:
	var by := {}
	for n: NPC in folk:
		by[n.npc_id] = n
	# dockhand: clipboard
	if by.has("dockhand"):
		var board := Node3D.new()
		WorkshopInterior._box(board, Vector3(0.24, 0.02, 0.32), Vector3.ZERO, WorkshopInterior._col(Color(0.55, 0.38, 0.22)))
		WorkshopInterior._box(board, Vector3(0.2, 0.025, 0.24), Vector3(0, 0.005, -0.02), WorkshopInterior._col(Color(0.92, 0.9, 0.82)))
		WorkshopInterior._box(board, Vector3(0.08, 0.03, 0.03), Vector3(0, 0.01, 0.15), WorkshopInterior._col(Color(0.6, 0.62, 0.64)))
		_hold(by.dockhand, "clipboard", "arm_L", board, Vector3(-0.05, 0.25, 0.15), Vector3(-0.9, 0, 0))
	# mechanic: a wrench; sparks off the broken robot now and then
	if by.has("mechanic"):
		_hold(by.mechanic, "tinker", "arm_R", _wrench(), Vector3(0, 0, 0.1), Vector3(0, 0, 0))
		var br: NPC = bots.get("broken")
		if br:
			_sparks(parent, br.global_position + Vector3(0.25, 0.75, 0), 0.6, false)
	# welder: torch, sparks and a flickering blue-white light at the wing
	if by.has("welder"):
		var torch := Node3D.new()
		var c := WorkshopInterior._cyl(torch, 0.03, 0.03, 0.22, WorkshopInterior._col(Color(0.25, 0.26, 0.28)), 6)
		c.rotation.x = PI / 2
		c.position.z = 0.08
		var tip := WorkshopInterior._cyl(torch, 0.015, 0.02, 0.08, WorkshopInterior._col(Color(0.8, 0.62, 0.25)), 6)
		tip.rotation.x = PI / 2
		tip.position.z = 0.22
		_hold(by.welder, "weld", "arm_R", torch, Vector3.ZERO, Vector3.ZERO)
		var w: NPC = by.welder
		var spot := w.global_position + w.model.global_basis.z.normalized() * 0.62 + Vector3(0, 0.62, 0)
		_sparks(parent, spot, 1.0, true)
	# scrapper: a scrap pile to dig through, his sack beside him
	if by.has("scrapper"):
		var s: NPC = by.scrapper
		var heap := RobotPile.make(parent, "scrap", s.global_position + Vector3(0, 0, -1.05), Vector3.ZERO, 0)
		for k in 5:
			var it := heap.new_item()
			heap.add_child(it)
			it.position = Vector3(randf_range(-0.35, 0.35), randf_range(0.0, 0.15), randf_range(-0.3, 0.3))
			it.rotation.y = randf() * TAU
		var sack := WorkshopInterior._cyl(parent, 0.14, 0.22, 0.5, WorkshopInterior._col(Color(0.62, 0.52, 0.34)), 6)
		sack.global_position = s.global_position + Vector3(0.55, 0.25, -0.2)
	# pipe fitter: a standpipe with a valve wheel that turns
	if by.has("pipe fitter"):
		var pf: NPC = by["pipe fitter"]
		# a standpipe coming up out of the water by the walkway edge, a stub towards him with the wheel on
		var fwd := pf.model.global_basis.z
		fwd.y = 0.0
		fwd = fwd.normalized()
		var at := pf.global_position + fwd * 0.62
		var pipe := WorkshopInterior._cyl(parent, 0.1, 0.1, 2.6, WorkshopInterior._tex("pipe_rust"), 8)
		pipe.global_position = at + fwd * 0.3 + Vector3(0, -0.4, 0)
		var elbow := WorkshopInterior._cyl(parent, 0.1, 0.1, 0.3, WorkshopInterior._tex("pipe_rust"), 8)
		elbow.global_position = at + fwd * 0.15 + Vector3(0, 0.7, 0)
		elbow.basis = Basis(Quaternion(Vector3.UP, fwd))
		var wheel := Node3D.new()
		parent.add_child(wheel)
		wheel.global_position = at + Vector3(0, 0.7, 0)
		wheel.basis = Basis.looking_at(-fwd)
		var red := WorkshopInterior._col(Color(0.72, 0.18, 0.14))
		WorkshopInterior._cyl(wheel, 0.04, 0.04, 0.06, red, 6).rotation.x = PI / 2
		for k in 4:
			var spoke := WorkshopInterior._box(wheel, Vector3(0.36, 0.03, 0.03), Vector3.ZERO, red)
			spoke.rotation.z = k * PI / 4
		var rim := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.16
		tm.outer_radius = 0.2
		tm.rings = 8
		tm.ring_segments = 4
		rim.mesh = tm
		rim.material_override = red
		rim.rotation.x = PI / 2
		wheel.add_child(rim)
		var tw := wheel.create_tween().set_loops()
		tw.tween_property(wheel, "rotation:z", TAU, 4.0).as_relative()
		var solid := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.3, 2.6, 0.3)
		cs.shape = bs
		solid.add_child(cs)
		pipe.add_child(solid)
	PS1Materials.apply(parent)


static func _wrench() -> Node3D:
	var n := Node3D.new()
	var g := WorkshopInterior._col(Color(0.62, 0.64, 0.66))
	WorkshopInterior._box(n, Vector3(0.03, 0.02, 0.22), Vector3(0, 0, 0.08), g)
	WorkshopInterior._box(n, Vector3(0.08, 0.02, 0.05), Vector3(0, 0, 0.2), g)
	return n


## Puts a prop in a townsperson's paw. `offset` / `rot` are in the model's space
## as it stands in frame 0 of `clip` (forward = +Z, up = +Y).
static func _hold(npc: NPC, clip: String, bone: String, prop: Node3D, offset: Vector3, rot: Vector3) -> void:
	var skel := npc.model.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null or skel.find_bone(bone) < 0:
		return
	var arm := skel.find_bone(bone)
	var hips := skel.find_bone("hips")
	var arm_len := (skel.get_bone_global_rest(arm).origin.y - skel.get_bone_global_rest(hips).origin.y) * 1.05
	var k := 1.0 / maxf(skel.global_basis.get_scale().y / npc.model.global_basis.get_scale().y, 0.001)
	var att := BoneAttachment3D.new()
	att.bone_name = bone
	skel.add_child(att)
	var held := Node3D.new()
	att.add_child(held)
	held.position = Vector3(0, -arm_len, 0)
	held.quaternion = NpcPoses.bone_rot(clip, NpcPoses.CLIPS[clip][2][0], bone).inverse()
	held.scale = Vector3.ONE * k
	held.add_child(prop)
	prop.position = offset
	prop.rotation = rot
	PS1Materials.apply(held)


## Sparks: bright bits bursting out and falling. `steady` = a welding torch (all
## the time, with a flickering light), else a few bursts now and then.
static func _sparks(parent: Node3D, at: Vector3, size: float, steady: bool) -> void:
	var p := CPUParticles3D.new()
	p.amount = 14 if steady else 10
	p.lifetime = 0.55
	p.explosiveness = 0.1 if steady else 0.9
	p.local_coords = false
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.035) * size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	p.mesh = q
	p.direction = Vector3.UP
	p.spread = 70.0
	p.gravity = Vector3(0, -6.0, 0)
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.2
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 0.85), Color(1, 0.75, 0.3), Color(0.9, 0.35, 0.1)])
	g.offsets = PackedFloat32Array([0, 0.4, 1])
	p.color_ramp = g
	p.position = at
	parent.add_child(p)
	var l := OmniLight3D.new()
	l.light_color = Color(0.75, 0.85, 1.0) if steady else Color(1.0, 0.8, 0.5)
	l.omni_range = 3.0
	l.light_energy = 0.0
	p.add_child(l)
	if steady:
		var tw := l.create_tween().set_loops()
		tw.tween_property(l, "light_energy", 1.6, 0.06)
		tw.tween_property(l, "light_energy", 0.7, 0.09)
		tw.tween_property(l, "light_energy", 1.9, 0.05)
		tw.tween_property(l, "light_energy", 0.9, 0.1)
	else:
		p.emitting = false
		p.one_shot = true
		var tw := p.create_tween().set_loops()
		tw.tween_interval(2.6)
		tw.tween_callback(func():
			p.restart()
			l.light_energy = 1.2)
		tw.tween_property(l, "light_energy", 0.0, 0.3)
