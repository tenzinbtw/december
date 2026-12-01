class_name LoneCoveFolk
extends RefCounted
## Props that give the Lone Cove townsfolk something to do, built in code
## (pixel textures made here, PS1 materials): the fisherman's rod and lantern and
## the snack vendor's stand.


static func _mat(c: Color, tex: Texture2D = null) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if tex:
		m.albedo_texture = tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return m


static func _box(parent: Node3D, size: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _cyl(parent: Node3D, r: float, h: float, m: Material, segs := 6) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = m
	parent.add_child(mi)
	return mi


## A fishing rod in the NPC's right hand, held as in the "fish" pose: rod out
## over the water, the line cast out to a float bobbing on the sea (found by
## feeling along the ground in front of them until it drops under sea_y).
static func give_rod(npc: NPC, sea_y: float) -> void:
	var tip := attach_rod(npc.model, "fish")
	if tip == null:
		return
	# where the line goes in: the first spot in front of them that's sea, a bit further out
	var fwd := npc.model.global_basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	var space := npc.get_world_3d().direct_space_state
	var from := npc.global_position
	var water := from + fwd * 4.0
	for i in 40:
		var p := from + fwd * (2.0 + i * 0.4)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 5, 0), p + Vector3(0, -5, 0), 1))
		if hit.is_empty() or hit.position.y < sea_y - 0.1:
			water = p + fwd * 2.2
			break
	water.y = sea_y
	var line := FishingLine.new()
	line.name = "FishingLine"
	npc.add_child(line)
	line.setup(tip, water)


## A rod in a rigged model's right hand, held the way pose `clip` (npc_poses.gd)
## holds its arm. Returns the rod tip (null if the model has no rig).
## Also used for Joshpyn's rod in the fishing minigame (beach_day_area.gd).
static func attach_rod(model: Node3D, clip: String, dir := Vector3(0.1, 0.55, 1.0)) -> Marker3D:
	var skel := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null:
		return null
	var arm := skel.find_bone("arm_R")
	var hips := skel.find_bone("hips")
	var arm_len := (skel.get_bone_global_rest(arm).origin.y - skel.get_bone_global_rest(hips).origin.y) * 1.05
	var k := 1.0 / maxf(skel.global_basis.get_scale().y / model.global_basis.get_scale().y, 0.001)
	var att := BoneAttachment3D.new()
	att.name = "RodHand"
	att.bone_name = "arm_R"
	skel.add_child(att)
	var held := Node3D.new()   # at the hand, in model space orientation
	att.add_child(held)
	held.position = Vector3(0, -arm_len, 0)
	var q_arm := NpcPoses.bone_rot(clip, NpcPoses.CLIPS[clip][2][0], "arm_R")
	held.quaternion = q_arm.inverse()
	held.scale = Vector3.ONE * k
	# the rod: up and out in front (model +Z is forward)
	dir = dir.normalized()
	var rod := Node3D.new()
	held.add_child(rod)
	rod.basis = Basis(Quaternion(Vector3.UP, dir))
	var length := 1.9
	var pole := _cyl(rod, 0.014, length, _mat(Color(0.36, 0.24, 0.14)))
	pole.position.y = length * 0.5 - 0.15
	var reel := _cyl(rod, 0.035, 0.05, _mat(Color(0.2, 0.22, 0.25)))
	reel.position.y = 0.08
	reel.rotation.z = PI / 2
	var tip := Marker3D.new()
	tip.position = Vector3(0, length - 0.15, 0)
	rod.add_child(tip)
	PS1Materials.apply(held)
	return tip


## A little camping lantern beside someone at night.
static func lantern(parent: Node3D, at: Vector3) -> void:
	var n := Node3D.new()
	parent.add_child(n)
	n.global_position = at
	_box(n, Vector3(0.12, 0.03, 0.12), Vector3(0, 0.015, 0), _mat(Color(0.18, 0.2, 0.22)))
	var glass := _box(n, Vector3(0.09, 0.14, 0.09), Vector3(0, 0.1, 0), _mat(Color(1.0, 0.85, 0.45)))
	(glass.material_override as StandardMaterial3D).emission_enabled = true
	(glass.material_override as StandardMaterial3D).emission = Color(1.0, 0.75, 0.35)
	(glass.material_override as StandardMaterial3D).emission_energy_multiplier = 2.0
	_box(n, Vector3(0.12, 0.03, 0.12), Vector3(0, 0.185, 0), _mat(Color(0.18, 0.2, 0.22)))
	PS1Materials.apply(n)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.72, 0.4)
	l.light_energy = 1.4
	l.omni_range = 3.5
	l.position = Vector3(0, 0.3, 0)
	n.add_child(l)


## The snack stand: a counter with drinks and snacks on it, a striped awning and
## a SNACKS sign. `at` = the middle of the counter's back edge (where the vendor
## stands is 0.45 m behind it), `facing` = the way customers come from.
static func snack_stand(game: Node3D, at: Vector3, facing: Vector3) -> Node3D:
	var root := Node3D.new()
	root.name = "SnackStand"
	game.add_child(root)
	facing.y = 0
	root.global_position = at
	root.basis = Basis.looking_at(-facing.normalized())   # local +Z = towards customers
	# counter: planks with a white top
	var wood := Image.create(16, 16, false, Image.FORMAT_RGB8)
	for x in 16:
		for y in 16:
			var c := Color(0.55, 0.36, 0.2) if (y / 4) % 2 == 0 else Color(0.48, 0.3, 0.16)
			if y % 4 == 3:
				c = Color(0.3, 0.18, 0.1)
			wood.set_pixel(x, y, c)
	var wood_m := _mat(Color.WHITE, ImageTexture.create_from_image(wood))
	wood_m.uv1_scale = Vector3(3, 2, 1)
	_box(root, Vector3(1.6, 0.76, 0.55), Vector3(0, 0.38, 0.3), wood_m)
	_box(root, Vector3(1.7, 0.06, 0.65), Vector3(0, 0.79, 0.3), _mat(Color(0.95, 0.93, 0.86)))
	# awning on four poles, red and white stripes
	var pole_m := _mat(Color(0.92, 0.9, 0.84))
	for px in [-0.78, 0.78]:
		for pz in [-0.35, 0.55]:
			var p := _cyl(root, 0.03, 2.25, pole_m)
			p.position = Vector3(px, 1.125, pz)
	var stripes := Image.create(16, 4, false, Image.FORMAT_RGB8)
	for x in 16:
		for y in 4:
			stripes.set_pixel(x, y, Color(0.86, 0.18, 0.16) if (x / 2) % 2 == 0 else Color(0.97, 0.95, 0.9))
	var aw_m := _mat(Color.WHITE, ImageTexture.create_from_image(stripes))
	var aw := _box(root, Vector3(1.9, 0.06, 1.2), Vector3(0, 2.25, 0.12), aw_m)
	aw.rotation.x = -0.12
	var valance := _box(root, Vector3(1.9, 0.18, 0.03), Vector3(0, 2.12, 0.74), aw_m)
	valance.rotation.x = 0.0
	# stuff on the counter: drink cans, a jar of sweets, a stack of cones
	var cols := [Color(0.2, 0.55, 0.85), Color(0.95, 0.7, 0.15), Color(0.3, 0.7, 0.35), Color(0.85, 0.25, 0.3)]
	for i in 4:
		var can := _cyl(root, 0.04, 0.12, _mat(cols[i]))
		can.position = Vector3(-0.65 + i * 0.11, 0.88, 0.45)
	var jar := _cyl(root, 0.09, 0.2, _mat(Color(0.85, 0.92, 0.95)))
	jar.position = Vector3(0.45, 0.92, 0.35)
	var sweets := _cyl(root, 0.075, 0.12, _mat(Color(0.95, 0.5, 0.7)))
	sweets.position = Vector3(0.45, 0.89, 0.35)
	for i in 3:
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.045
		cm.bottom_radius = 0.0
		cm.height = 0.13
		cm.radial_segments = 6
		cone.mesh = cm
		cone.material_override = _mat(Color(0.85, 0.65, 0.35))
		cone.position = Vector3(0.05 + i * 0.1, 0.89, 0.5)
		root.add_child(cone)
	# a cooler on the ground beside it
	_box(root, Vector3(0.5, 0.38, 0.35), Vector3(1.15, 0.19, 0.1), _mat(Color(0.2, 0.45, 0.8)))
	_box(root, Vector3(0.52, 0.06, 0.37), Vector3(1.15, 0.41, 0.1), _mat(Color(0.95, 0.95, 0.95)))
	# sign on the front
	var sign := Label3D.new()
	sign.text = "SNACKS"
	sign.font = load("res://assets/fonts/PressStart2P-Regular.ttf")
	sign.font_size = 40
	sign.pixel_size = 0.004
	sign.modulate = Color(0.98, 0.93, 0.35)
	sign.outline_modulate = Color(0.35, 0.12, 0.08)
	sign.outline_size = 10
	sign.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sign.position = Vector3(0, 0.5, 0.59)
	root.add_child(sign)
	PS1Materials.apply(root)
	# you can't walk through the counter or the cooler
	var body := StaticBody3D.new()
	root.add_child(body)
	for b in [[Vector3(1.7, 0.85, 0.65), Vector3(0, 0.42, 0.3)], [Vector3(0.5, 0.45, 0.35), Vector3(1.15, 0.22, 0.1)]]:
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = b[0]
		cs.shape = bx
		cs.position = b[1]
		body.add_child(cs)
	return root
