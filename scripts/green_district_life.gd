class_name GreenDistrictLife
extends RefCounted
## The Green District townsfolk at their jobs, and the rebels on the roof
## (Tenzin, 2026-12-02). Everything here is built in code (pixel textures made
## here, PS1 materials), like the militia's stands in militia.gd:
##
##   * the Gardener (hen) tending two raised vegetable beds in the plaza's south-west corner,
##     a little picket fence and her watering can
##   * the Plant Collector (koala) going round the plaza picking wild herbs; each one he
##     picks is gone for a while, then grows back
##   * the Painter (poodle) at her easel at the top of the plaza, painting the big tree
##   * the Librarian (sloth) sitting on the fountain rim under the tree, reading
##   * the Veteran (porcupine) sitting against the fountain, begging for food: a tin cup
##     and a cardboard sign. Joshpyn can give him a snack from the walrus's stand
##     ("@ give_snack", see city_area.gd and dialogue/green_district.txt)
##   * the rebels: three masked animals in ordinary clothes with rifles (skunk, badger,
##     magpie) and their leader (a maned wolf, mask pulled down), camped on the flat roof
##     on the plaza's south-west corner (up the ladders from the cross street and the main
##     street). They never come down: their lookout only walks the roof.
##
## Coordinates are Godot x, z in the Green District: the plaza is x -12..12, z -64..-40,
## the fountain + big tree at (0, -52), fountain rim radius 3.2.

const FOUNTAIN := Vector2(0.0, -52.0)
const GARDEN := Vector2(-9.5, -47.5)
const PAINTER := Vector2(6.3, -67.6)
## the librarian on the rim, the veteran on the ground against it (directions out from the tree)
const LIBRARIAN_DIR := Vector2(-0.55, 0.83)
const VETERAN_DIR := Vector2(0.62, 0.78)
## How far out from the middle the librarian sits: on top of the wall, near its outer edge
## (the wall's outer face is ~3.04 out), legs hanging over the plaza.
const LIBRARIAN_R := 2.82

## The plant collector's round (a loop) and where he stops to pick (route index -> plant).
const COLLECTOR_ROUTE := [[-6.5, -42.5], [11.0, -47.0], [10.8, -55.0], [10.8, -62.8], [4.5, -62.8],
	[-4.5, -62.8], [-11.0, -53.5], [-6.5, -50.5]]
const COLLECTOR_PICKS := [0, 1, 2, 4, 5, 6]
const PICK_TIME := 2.4
const REGROW_TIME := 30.0

## The rebel camp: the flat roofs on the plaza's south-west corner (two buildings at the
## same height: x -23..-12, z -44..-35 and x -17..-8, z -40..-33).
const ROOF_PROBE := Vector2(-16.0, -39.0)
const REBEL_PATROL := [[-22.0, -42.6], [-14.5, -42.6]]


static func spawn(game: Node3D) -> void:
	var root := Node3D.new()
	root.name = "GreenDistrictLife"
	game.add_child(root)
	var plaza_y := _ground_y(game, FOUNTAIN.x + 6.0, FOUNTAIN.y + 6.0)
	# the rim is a solid 10-sided wall (flat sides ~3.04 from the middle, top at 0.85):
	# probe well inside it, a probe near the edge can miss and land on the plaza
	var rim_y := _ground_y(game, FOUNTAIN.x + 2.6, FOUNTAIN.y)
	var roof_y := _ground_y(game, ROOF_PROBE.x, ROOF_PROBE.y)

	_fix_rebel_roof(game)
	_garden(root, game)
	var easel_at := _easel(root, game)
	var lib := _on_rim(LIBRARIAN_DIR, LIBRARIAN_R)
	var vet := _on_rim(VETERAN_DIR, 3.62)
	_books(root, lib, LIBRARIAN_DIR, rim_y)
	_beggar_things(root, vet, VETERAN_DIR, plaza_y)

	var g_stand := GARDEN + Vector2(-0.3, 1.45)
	var folk := [
		{"id": "hen", "name": "Gardener", "x": g_stand.x, "z": g_stand.y, "look": [g_stand.x, GARDEN.y], "anim": "tend", "y": 3.0},
		{"id": "poodle", "name": "Painter", "x": PAINTER.x, "z": PAINTER.y, "look": [easel_at.x, easel_at.y], "anim": "paint", "y": 3.0},
		{"id": "sloth", "name": "Librarian", "x": lib.x, "z": lib.y, "look": [lib.x + LIBRARIAN_DIR.x, lib.y + LIBRARIAN_DIR.y],
			"anim": "read", "talk_anim": "read_look", "turn": false, "seat": rim_y + 0.01},
		{"id": "porcupine", "name": "Veteran", "x": vet.x, "z": vet.y, "look": [vet.x + VETERAN_DIR.x, vet.y + VETERAN_DIR.y],
			"anim": "beg", "talk_anim": "beg", "turn": false, "at_y": plaza_y},
	]
	for n in AreaNPCs.spawn(game, folk):
		if n.display_name == "Librarian":
			give_book(n)
	_plant_collector(root, game)
	_rebel_camp(root, game, roof_y)
	_graffiti(root, game)
	_tagger(root, game)
	_cleanup_crew(root, game)
	PS1Materials.apply(root)


static func _on_rim(dir: Vector2, r: float) -> Vector2:
	return FOUNTAIN + dir.normalized() * r


static func _ground_y(game: Node3D, x: float, z: float, from_y := 40.0) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, from_y, z), Vector3(x, -50, z), AreaNPCs.GROUND_MASK)
	var hit := game.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position.y if hit else 0.0


# ------------------------------------------------------------ building bits

## A dithered two-colour pixel texture (the house style: chunky pixels, dither for shade).
static func _dither_tex(c1: String, c2: String, w := 16, h := 16, density := 0.3, seed := 1) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var a := Color(c1)
	var b := Color(c2)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for y in h:
		for x in w:
			var on := (x + y) % 2 == 0 and rng.randf() < density * 2.0
			img.set_pixel(x, y, b if on else a)
	return ImageTexture.create_from_image(img)


## Planks: horizontal boards with dark seams.
static func _plank_tex(c1: String, seam: String) -> ImageTexture:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(c1))
	var dark := Color(seam)
	for y in [0, 5, 10, 15]:
		for x in 16:
			img.set_pixel(x, y, dark)
	for p in [[3, 2], [11, 7], [6, 12], [13, 3], [1, 8]]:
		img.set_pixel(p[0], p[1], Color(c1).darkened(0.18))
	return ImageTexture.create_from_image(img)


static func _mat(col: String, tex: Texture2D = null) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color.WHITE if tex else Color(col)
	if tex:
		m.albedo_texture = tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return m


static func _box(parent: Node3D, size: Vector3, pos: Vector3, m: Material, yaw := 0.0, solid := false, surface := "wood") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = m
	mi.mesh = bm
	mi.position = pos
	mi.rotation.y = yaw
	parent.add_child(mi)
	if solid:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		sb.add_child(cs)
		mi.add_child(sb)
		sb.set_meta(Surfaces.META, surface)
	return mi


static func _cyl(parent: Node3D, r: float, h: float, pos: Vector3, m: Material, segs := 6, solid := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	cm.material = m
	mi.mesh = cm
	mi.position = pos
	parent.add_child(mi)
	if solid:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = r
		sh.height = h
		cs.shape = sh
		sb.add_child(cs)
		mi.add_child(sb)
		sb.set_meta(Surfaces.META, "metal")
	return mi


static func _ball(parent: Node3D, r: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 6
	sm.rings = 3
	sm.material = m
	mi.mesh = sm
	mi.scale = r * 2.0
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _quad(parent: Node3D, size: Vector2, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	q.material = m
	mi.mesh = q
	mi.position = pos
	parent.add_child(mi)
	return mi


## A Node3D at ground point (x, y, z) facing `toward` (its +Z points there).
static func _spot(parent: Node3D, at: Vector3, toward: Vector2) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = at
	var d := toward - Vector2(at.x, at.z)
	n.rotation.y = atan2(d.x, d.y)
	return n


# ------------------------------------------------------------ the gardener's beds

static func _garden(root: Node3D, game: Node3D) -> void:
	var y := _ground_y(game, GARDEN.x, GARDEN.y)
	var g := Node3D.new()
	g.name = "Garden"
	root.add_child(g)
	g.position = Vector3(GARDEN.x, y, GARDEN.y)
	var wood := _mat("", _plank_tex("#7a5a3a", "#4a3422"))
	var soil := _mat("", _dither_tex("#4a3424", "#33241a", 16, 16, 0.35, 3))
	var leaf := _mat("", _dither_tex("#5a8a34", "#3e6a26", 8, 8, 0.3, 4))
	var leaf_light := _mat("", _dither_tex("#8ab84a", "#6a9a3a", 8, 8, 0.3, 5))
	var cabbage := _mat("", _dither_tex("#9ac46a", "#7aa44e", 8, 8, 0.3, 6))
	var tomato := _mat("#c8362a")
	var carrot := _mat("#e07a2a")
	var stake := _mat("#8a6a44")
	var fence := _mat("#d8ccb0")
	for side in [-1, 1]:
		var bz: float = side * 0.65
		# raised bed: plank sides, soil heaped inside
		_box(g, Vector3(2.6, 0.3, 0.08), Vector3(0, 0.15, bz - 0.36), wood, 0.0, true)
		_box(g, Vector3(2.6, 0.3, 0.08), Vector3(0, 0.15, bz + 0.36), wood, 0.0, true)
		_box(g, Vector3(0.08, 0.3, 0.64), Vector3(-1.26, 0.15, bz), wood, 0.0, true)
		_box(g, Vector3(0.08, 0.3, 0.64), Vector3(1.26, 0.15, bz), wood, 0.0, true)
		_box(g, Vector3(2.44, 0.26, 0.64), Vector3(0, 0.13, bz), soil, 0.0, true, "mud")
		for k in 5:
			var px := -0.96 + k * 0.48
			var p := Vector3(px, 0.26, bz)
			match (k + (1 if side > 0 else 0)) % 3:
				0:   # cabbage
					_ball(g, Vector3(0.15, 0.11, 0.15), p + Vector3(0, 0.07, 0), cabbage)
					_ball(g, Vector3(0.1, 0.08, 0.1), p + Vector3(0, 0.15, 0), leaf_light)
				1:   # tomatoes on a stake
					_box(g, Vector3(0.03, 0.62, 0.03), p + Vector3(0, 0.31, 0), stake)
					_ball(g, Vector3(0.14, 0.18, 0.14), p + Vector3(0, 0.36, 0), leaf)
					for t in [Vector3(0.09, 0.3, 0.07), Vector3(-0.08, 0.42, -0.06), Vector3(0.05, 0.5, -0.09)]:
						_ball(g, Vector3(0.04, 0.04, 0.04), p + t, tomato)
				2:   # a row of carrot tops
					for c in 3:
						var cp := p + Vector3(-0.12 + c * 0.12, 0, 0)
						_box(g, Vector3(0.05, 0.03, 0.05), cp + Vector3(0, 0.015, 0), carrot)
						_box(g, Vector3(0.03, 0.14, 0.08), cp + Vector3(0, 0.08, 0), leaf_light, 0.6 * c)
	# low picket fence round three sides (open towards the plaza's middle)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var picket := BoxMesh.new()
	picket.size = Vector3(0.06, 0.45, 0.025)
	mm.mesh = picket
	var xf: Array[Transform3D] = []
	for i in 13:   # west and east ends
		for sx in [-1.55, 1.55]:
			if i % 2 == 0:
				xf.append(Transform3D(Basis(Vector3.UP, PI / 2), Vector3(sx, 0.225, -1.3 + i * 0.2167)))
	for i in 15:   # the far (north) side
		if i % 2 == 0:
			xf.append(Transform3D(Basis(), Vector3(-1.5 + i * 0.2143, 0.225, -1.3)))
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = PS1Materials.to_ps1(fence)
	g.add_child(mmi)
	for sx in [-1.55, 1.55]:
		_box(g, Vector3(0.03, 0.05, 2.6), Vector3(sx, 0.32, 0), fence, 0.0, true)
	_box(g, Vector3(3.1, 0.05, 0.03), Vector3(0, 0.32, -1.3), fence, 0.0, true)
	# the watering can, set down by the bed
	var can := _mat("", _dither_tex("#3a7a8a", "#2a5a6a", 8, 8, 0.25, 9))
	var c := Node3D.new()
	g.add_child(c)
	c.position = Vector3(1.0, 0, 1.25)
	c.rotation.y = 0.5
	_cyl(c, 0.1, 0.2, Vector3(0, 0.1, 0), can, 8)
	_box(c, Vector3(0.03, 0.03, 0.26), Vector3(0, 0.17, 0.17), can).rotation.x = 0.8
	_box(c, Vector3(0.025, 0.1, 0.12), Vector3(0, 0.25, -0.02), can)
	_box(c, Vector3(0.07, 0.03, 0.07), Vector3(0, 0.25, 0.27), can)
	# a sack of compost leaning on the fence
	_ball(g, Vector3(0.2, 0.22, 0.15), Vector3(-1.25, 0.2, -1.05), _mat("", _dither_tex("#a08a5a", "#806a40", 8, 8, 0.3, 10)))


# ------------------------------------------------------------ the painter's easel

## The easel between the painter and the tree, the painting on it: the tree.
## Returns where the canvas is (x, z), for her to face.
static func _easel(root: Node3D, game: Node3D) -> Vector2:
	var d := (FOUNTAIN - PAINTER).normalized()
	var at := PAINTER + d * 0.72
	var y := _ground_y(game, at.x, at.y)
	var e := _spot(root, Vector3(at.x, y, at.y), FOUNTAIN)
	e.name = "Easel"
	var wood := _mat("#8a6440")
	# three legs: two in front, one behind
	for s in [-1, 1]:
		var leg := _box(e, Vector3(0.04, 1.5, 0.04), Vector3(s * 0.24, 0.72, -0.05), wood)
		leg.rotation.z = s * 0.12
		leg.rotation.x = 0.1
	var back := _box(e, Vector3(0.04, 1.5, 0.04), Vector3(0, 0.7, 0.28), wood)
	back.rotation.x = -0.32
	_box(e, Vector3(0.62, 0.04, 0.08), Vector3(0, 0.66, -0.06), wood)          # the ledge
	var board := Node3D.new()
	e.add_child(board)
	board.position = Vector3(0, 0.96, -0.08)
	board.rotation.x = 0.1
	_box(board, Vector3(0.6, 0.5, 0.03), Vector3(0, 0, 0.016), _mat("#d8ccb0"))   # canvas back
	var pic := _quad(board, Vector2(0.56, 0.46), Vector3(0, 0, -0.002), _mat("", _painting()))
	pic.rotation.y = PI   # faces the painter (back towards the tree)
	# paint pots on a crate beside her
	var crate := _mat("", _plank_tex("#6a5a3a", "#3a3020"))
	var side := Vector2(-d.y, d.x)
	var cp := PAINTER + side * 0.75 + d * 0.2
	var cy := _ground_y(game, cp.x, cp.y)
	_box(root, Vector3(0.42, 0.36, 0.42), Vector3(cp.x, cy + 0.18, cp.y), crate, 0.3, true)
	var k := 0
	for col in ["#c8362a", "#3a6ac0", "#e8c030", "#5a9a3a"]:
		var off := Vector3(-0.1 + (k % 2) * 0.2, 0, -0.08 + (k / 2) * 0.16)
		_cyl(root, 0.045, 0.08, Vector3(cp.x, cy + 0.4, cp.y) + off.rotated(Vector3.UP, 0.3), _mat(col), 6)
		k += 1
	return at


## Her painting of the plaza: sky, golden ruins, the big green tree, all chunky pixels.
static func _painting() -> ImageTexture:
	var w := 28
	var h := 23
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var sky := Color("#9ac4d8")
	var sky2 := Color("#c8dce0")
	var bld := Color("#c8a060")
	var bld2 := Color("#a07a48")
	var grass := Color("#6a9a3a")
	var crown := Color("#4a8a34")
	var crown2 := Color("#7ab84a")
	var trunk := Color("#6a4a2a")
	var ground := Color("#b8a888")
	for y in h:
		for x in w:
			var c := sky
			if y > 4 and (x + y) % 2 == 0 and y < 8:
				c = sky2   # dithered haze low in the sky
			if y >= 9 and (x < 7 or x > 21 or (y > 11 and (x < 10 or x > 18))):
				c = bld if (x / 3 + y / 4) % 2 == 0 else bld2
			if y >= 18:
				c = ground if (x + y) % 3 != 0 else grass
			img.set_pixel(x, y, c)
	for y in range(3, 14):
		for x in range(6, 22):
			var dx := (x - 14.0) / 7.5
			var dy := (y - 8.5) / 5.0
			if dx * dx + dy * dy < 1.0:
				img.set_pixel(x, y, crown2 if (x + y * 2) % 5 == 0 or (dy < -0.3 and (x + y) % 2 == 0) else crown)
	for y in range(13, 19):
		for x in range(13, 16):
			img.set_pixel(x, y, trunk)
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------------ the librarian's books, the veteran's cup

static func _books(root: Node3D, at: Vector2, dir: Vector2, rim_y: float) -> void:
	var t := Vector2(-dir.y, dir.x).normalized()
	var p := at + t * 0.55 - dir.normalized() * 0.1
	var cols := ["#3a5a7a", "#7a3a2a", "#5a6a3a"]
	for i in 3:
		var b := _box(root, Vector3(0.24 - i * 0.02, 0.06, 0.17), Vector3(p.x, rim_y + 0.03 + i * 0.06, p.y), _mat(cols[i]), 0.3 * i - 0.2)
		b.name = "Book"


## The librarian's open book (Tenzin, v.0047: the old one was a thin closed one that read as
## nothing). Held up in both paws in the "read" pose: it rides on the left paw (BoneAttachment),
## set square to her model, centred between her paws, open towards her face so the cream pages
## show to the camera above, a red cover round the back.
static func give_book(npc: NPC) -> void:
	var skel := npc.model.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null:
		return
	var hands: Array[Node3D] = []
	for side in ["L", "R"]:
		var arm := skel.find_bone("arm_" + side)
		var hips := skel.find_bone("hips")
		var arm_len := (skel.get_bone_global_rest(arm).origin.y - skel.get_bone_global_rest(hips).origin.y) * 1.05
		var att := BoneAttachment3D.new()
		att.name = "BookHand_" + side
		att.bone_name = "arm_" + side
		skel.add_child(att)
		var held := Node3D.new()
		att.add_child(held)
		held.position = Vector3(0, -arm_len, 0)
		hands.append(held)
	# once the pose is on, sit the book between the two paws, in the left paw's frame
	npc.get_tree().create_timer(0.4).timeout.connect(func():
		if not is_instance_valid(npc):
			return
		var l: Node3D = hands[0]
		var r: Node3D = hands[1]
		var m := npc.model as Node3D
		var mid := (l.global_position + r.global_position) * 0.5
		var up := m.global_basis.y.normalized()
		var fwd := m.global_basis.z.normalized()
		var at := mid + up * 0.06 + fwd * 0.03
		var book := _open_book()
		l.add_child(book)
		# held up in front of her chest, pages facing her (tipped back a little, so the camera
		# above sees the pages and anyone in front sees the red cover)
		var n := (up * 0.45 - fwd * 0.9).normalized()
		var x := m.global_basis.x.normalized()
		var k := m.global_basis.get_scale().y
		book.global_transform = Transform3D(Basis(x * k, n * k, x.cross(n) * k), at)
		r.queue_free())


## An open book, about 0.36 m across: two cream page blocks in a shallow V with ruled
## "text", on a red cloth cover with a gold band, a darker spine down the middle.
static func _open_book() -> Node3D:
	var b := Node3D.new()
	b.name = "OpenBook"
	var cover := _mat("#a8302a")
	var page := _mat("", _page_tex())
	for s in [-1.0, 1.0]:
		var half := Node3D.new()
		b.add_child(half)
		half.rotation.z = s * 0.14   # outer edges up a little
		var p := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.165, 0.04, 0.22)
		p.mesh = pm
		pm.material = page
		p.position = Vector3(s * 0.086, 0.0, 0.0)
		half.add_child(p)
		var c := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(0.18, 0.014, 0.238)
		c.mesh = cm
		cm.material = cover
		c.position = Vector3(s * 0.092, -0.027, 0.0)
		half.add_child(c)
		var band := MeshInstance3D.new()
		var bnd := BoxMesh.new()
		bnd.size = Vector3(0.18, 0.004, 0.03)
		bnd.material = _mat("#d8a838")
		band.mesh = bnd
		band.position = Vector3(s * 0.092, -0.035, 0.05)
		half.add_child(band)
	var spine := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.036, 0.024, 0.238)
	spine.mesh = sm
	sm.material = _mat("#7a2018")
	spine.position = Vector3(0, -0.03, 0)
	b.add_child(spine)
	PS1Materials.apply(b)
	return b


## Cream paper with rows of grey "words" (chunky pixels; reads as print from the street).
static func _page_tex() -> ImageTexture:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color("#f0e6cc"))
	var ink := Color("#8a8070")
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for y in [2, 4, 6, 8, 10, 12, 14]:
		var x := 1
		while x < 15:
			var w := rng.randi_range(2, 4)
			for k in w:
				if x + k < 15:
					img.set_pixel(x + k, y, ink)
			x += w + 1
	return ImageTexture.create_from_image(img)


static func _beggar_things(root: Node3D, at: Vector2, dir: Vector2, y: float) -> void:
	var d := dir.normalized()
	var t := Vector2(-d.y, d.x)
	# an old army blanket under him
	var bl := _box(root, Vector3(1.0, 0.03, 0.8), Vector3(at.x, y + 0.015, at.y) + Vector3(d.x, 0, d.y) * 0.2, _mat("", _dither_tex("#5a6040", "#464c30", 16, 16, 0.3, 11)))
	bl.rotation.y = atan2(d.x, d.y)
	# the tin cup out in front, a couple of beads in it
	var cp := at + d * 0.78 + t * 0.18
	_cyl(root, 0.06, 0.1, Vector3(cp.x, y + 0.05, cp.y), _mat("#8a8a86"), 8)
	_box(root, Vector3(0.03, 0.03, 0.03), Vector3(cp.x, y + 0.095, cp.y), _mat("#4ab84a"))
	# a cardboard sign propped against the rim beside him
	var sp := at - t * 0.62 - d * 0.05
	var s := _spot(root, Vector3(sp.x, y, sp.y), sp + d)
	# (s's +Z points out from the tree; a QuadMesh faces +Z, so the writing faces the
	# plaza as it is. A tilt node leans the top back against the rim, and the plain
	# cardboard back sits just behind the writing, never in front of it.)
	var lean := Node3D.new()
	s.add_child(lean)
	lean.position = Vector3(0, 0.0, 0.0)
	lean.rotation.x = -0.26
	var sign := _quad(lean, Vector2(0.54, 0.36), Vector3(0, 0.2, 0.006), _mat("", _sign_tex()))
	sign.name = "SignFront"
	var back := _box(lean, Vector3(0.54, 0.36, 0.01), Vector3(0, 0.2, 0.0), _mat("#a8885a"))
	back.name = "SignBack"


## "HUNGRY / ANYTHING / HELPS" hand-lettered in marker on cardboard (5x7 letters,
## big enough to read from where Joshpyn stands).
const GLYPHS := {
	"A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
	"E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
	"G": ["01110", "10001", "10000", "10111", "10001", "10001", "01111"],
	"H": ["10001", "10001", "10001", "11111", "10001", "10001", "10001"],
	"I": ["11111", "00100", "00100", "00100", "00100", "00100", "11111"],
	"L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
	"N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
	"P": ["11110", "10001", "10001", "11110", "10000", "10000", "10000"],
	"R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
	"S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
	"T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
	"U": ["10001", "10001", "10001", "10001", "10001", "10001", "01110"],
	"Y": ["10001", "10001", "01010", "00100", "00100", "00100", "00100"],
}


static func _sign_tex() -> ImageTexture:
	var w := 56
	var h := 36
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var card := Color("#c8a46a")
	var card2 := Color("#b08c56")
	for y in h:
		for x in w:
			img.set_pixel(x, y, card2 if (x * 7 + y * 3) % 13 == 0 or x == 0 or y == 0 or x == w - 1 or y == h - 1 else card)
	var ink := Color("#241c18")
	var lines := ["HUNGRY", "ANYTHING", "HELPS"]
	for li in lines.size():
		var word: String = lines[li]
		var x0 := (w - word.length() * 6 + 1) / 2
		var y0 := 3 + li * 11
		for ci in word.length():
			var g: Array = GLYPHS[word[ci]]
			for gy in 7:
				for gx in 5:
					if g[gy][gx] == "1":
						img.set_pixel(x0 + ci * 6 + gx, y0 + gy, ink)
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------------ the plant collector's round

static func _plant_collector(root: Node3D, game: Node3D) -> void:
	var r := COLLECTOR_ROUTE
	var n := r.size()
	var plants := {}
	var stem := _mat("", _dither_tex("#5a8a34", "#3e6a26", 8, 8, 0.3, 12))
	var flower_cols := ["#e8c030", "#b86ad8", "#f0ece0", "#e86a4a", "#e8c030", "#8ab0e8"]
	for k in COLLECTOR_PICKS.size():
		var i: int = COLLECTOR_PICKS[k]
		var here := Vector2(r[i][0], r[i][1])
		var prev := Vector2(r[(i - 1 + n) % n][0], r[(i - 1 + n) % n][1])
		var p := here + (here - prev).normalized() * 0.5
		var y := _ground_y(game, p.x, p.y)
		var pl := Node3D.new()
		pl.name = "WildHerb%d" % i
		root.add_child(pl)
		pl.position = Vector3(p.x, y, p.y)
		pl.rotation.y = k * 1.3
		for j in 4:
			var a := j * PI / 2.0 + 0.4
			var leaf := _box(pl, Vector3(0.05, 0.03, 0.2), Vector3(cos(a) * 0.08, 0.05, sin(a) * 0.08), stem, -a)
			leaf.rotation.x = 0.4
		_box(pl, Vector3(0.025, 0.26, 0.025), Vector3(0, 0.13, 0), stem)
		_box(pl, Vector3(0.02, 0.2, 0.02), Vector3(0.05, 0.1, 0.03), stem, 0.5)
		var fm := _mat(flower_cols[k])
		_box(pl, Vector3(0.07, 0.05, 0.07), Vector3(0, 0.27, 0), fm, 0.4)
		_box(pl, Vector3(0.05, 0.04, 0.05), Vector3(0.06, 0.2, 0.03), fm)
		plants[i] = pl
	var who := AreaNPCs.spawn(game, [{"id": "koala", "name": "Plant Collector", "x": r[0][0], "z": r[0][1],
		"look": [r[1][0], r[1][1]], "anim": "walk", "y": 3.0}])
	var jobs := {}
	for i: int in COLLECTOR_PICKS:
		jobs[i] = {"anim": "pick", "time": PICK_TIME}
	var walker := Patrol.attach(who[0], game, r, true, 0.75, "walk", jobs)
	walker.stopped.connect(func(i: int) -> void:
		var pl: Node3D = plants.get(i)
		if pl == null or not pl.visible:
			return
		var tree := pl.get_tree()
		# plucked as his paw comes up, back again a while later
		tree.create_timer(PICK_TIME * 0.55, false).timeout.connect(func() -> void:
			if is_instance_valid(pl):
				pl.hide())
		tree.create_timer(REGROW_TIME, false).timeout.connect(func() -> void:
			if is_instance_valid(pl):
				pl.show()))


# ------------------------------------------------------------ the rebels' rooftop camp

static func _rebel_camp(root: Node3D, game: Node3D, ry: float) -> void:
	var camp := Node3D.new()
	camp.name = "RebelCamp"
	root.add_child(camp)
	var bag := _mat("", _dither_tex("#9a8a62", "#7a6a48", 16, 16, 0.3, 21))
	var tarp := _mat("", _dither_tex("#3a4a5a", "#2a3644", 16, 16, 0.3, 22))
	var pole := _mat("#5a4a3a")
	var crate := _mat("", _plank_tex("#6a5a3a", "#3a3020"))
	var rust := _mat("", _dither_tex("#7a4a2a", "#5a3420", 8, 8, 0.35, 23))
	# sandbags along the roof edge facing the main street, and along the cross street
	# (kept clear of the ladder that comes up from the main street at z -38.4)
	_box(camp, Vector3(0.45, 0.55, 3.0), Vector3(-8.6, ry + 0.275, -35.1), bag, 0.0, true, "sand")
	_box(camp, Vector3(5.5, 0.55, 0.45), Vector3(-15.75, ry + 0.275, -43.55), bag, 0.0, true, "sand")
	for z in [-36.1, -35.1, -34.1]:   # the bags' seams
		_box(camp, Vector3(0.47, 0.03, 0.05), Vector3(-8.6, ry + 0.3, z), _mat("#6a5c40"))
	# a tarp lean-to with two bedrolls under it
	for x in [-22.6, -19.4]:
		_box(camp, Vector3(0.07, 1.6, 0.07), Vector3(x, ry + 0.8, -37.0), pole)
	var t := _box(camp, Vector3(3.6, 0.03, 2.75), Vector3(-21.0, ry + 0.95, -38.2), tarp)
	t.rotation.x = -0.5
	_box(camp, Vector3(0.6, 0.12, 1.6), Vector3(-21.8, ry + 0.06, -38.3), _mat("", _dither_tex("#5a6a3a", "#46542c", 8, 8, 0.3, 24)))
	_box(camp, Vector3(0.6, 0.12, 1.6), Vector3(-20.2, ry + 0.06, -38.3), _mat("", _dither_tex("#8a2a2a", "#6a2020", 8, 8, 0.3, 25)))
	# a fire in an old oil drum, a crate to sit on by it
	_cyl(camp, 0.3, 0.8, Vector3(-16.0, ry + 0.4, -38.5), rust, 8, true)
	for f in [[0.0, 0.0, "#e86a20"], [0.08, 0.05, "#f0c040"], [-0.07, -0.06, "#d84a1a"]]:
		_box(camp, Vector3(0.14, 0.16, 0.14), Vector3(-16.0 + f[0], ry + 0.86, -38.5 + f[1]), _mat(f[2]), f[0] * 10.0)
	_smoke(camp, Vector3(-16.0, ry + 1.0, -38.5))
	_box(camp, Vector3(0.45, 0.4, 0.45), Vector3(-16.0, ry + 0.2, -37.3), crate, 0.2, true)
	# supplies: a stack of crates, a radio with its aerial
	_box(camp, Vector3(0.7, 0.5, 0.5), Vector3(-13.8, ry + 0.25, -35.8), crate, 0.0, true)
	_box(camp, Vector3(0.55, 0.45, 0.45), Vector3(-13.7, ry + 0.725, -35.8), crate, 0.25, true)
	_box(camp, Vector3(0.6, 0.45, 0.45), Vector3(-12.9, ry + 0.225, -35.9), crate, -0.15, true)
	_box(camp, Vector3(0.32, 0.2, 0.18), Vector3(-13.7, ry + 1.05, -35.8), _mat("#3a3c36"), 0.25)
	_box(camp, Vector3(0.1, 0.06, 0.02), Vector3(-13.68, ry + 1.06, -35.9), _mat("#c8a040"), 0.25)
	_box(camp, Vector3(0.015, 0.6, 0.015), Vector3(-13.6, ry + 1.45, -35.75), _mat("#2a2a2a"))
	# their flag on a pole by the lean-to
	_box(camp, Vector3(0.06, 3.0, 0.06), Vector3(-22.4, ry + 1.5, -35.6), pole)
	var fl := _quad(camp, Vector2(0.95, 0.62), Vector3(-21.9, ry + 2.65, -35.6), _mat("", _flag_tex()))
	fl.rotation.y = 0.0
	fl.name = "RebelFlag"   # (taken down in the war questline: green_war.gd)
	var fl2 := _quad(camp, Vector2(0.95, 0.62), Vector3(-21.9, ry + 2.65, -35.6), _mat("", _flag_tex()))
	fl2.rotation.y = PI
	fl2.name = "RebelFlagBack"
	if GameState.flags.get("has_rebel_flag", false) or GameState.flags.get("militia_done", false):
		fl.hide()
		fl2.hide()

	var rebels := [
		# the leader back from the roof's edge by the lean-to, arms folded, keeping out of sight of
		# the street (Tenzin, v.0044: he was too easy to spot at the corner)
		{"id": "rebel-leader", "name": "Rebel Leader", "x": -18.2, "z": -40.6, "look": [-12.0, -45.0], "anim": "crossed", "y": ry + 2.0},
		# on watch behind the sandbags over the main street
		{"id": "rebel-badger", "name": "Rebel", "x": -9.25, "z": -35.3, "look": [0.0, -35.3], "anim": "watch", "y": ry + 2.0},
		# warming up at the drum
		{"id": "rebel-skunk", "name": "Rebel", "x": -16.0, "z": -37.3, "look": [-16.0, -38.5], "anim": "sit", "talk_anim": "sit",
			"turn": false, "seat": ry + 0.4},
	]
	AreaNPCs.spawn(game, rebels)
	# the lookout walks the roof's north edge, never the stairs: they don't come down
	var look := AreaNPCs.spawn(game, [{"id": "rebel-magpie", "name": "Rebel", "x": REBEL_PATROL[0][0], "z": REBEL_PATROL[0][1],
		"look": [REBEL_PATROL[1][0], REBEL_PATROL[1][1]], "anim": "walk", "y": ry + 2.0}])
	Patrol.attach(look[0], game, REBEL_PATROL, false, 0.9)


## Their flag (original): deep red, a black band at the pole, a white ring broken at the top.
static func _flag_tex() -> ImageTexture:
	var w := 24
	var h := 16
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var red := Color("#a8261e")
	var red2 := Color("#8a1e18")
	for y in h:
		for x in w:
			var c := red2 if (x + y) % 2 == 0 and x > 18 else red   # dither: frayed, faded end
			if x < 5:
				c = Color("#1e1c1e")
			img.set_pixel(x, y, c)
	var cx := 14.0
	var cy := 8.0
	for y in h:
		for x in w:
			var d := Vector2(x - cx + 0.5, y - cy + 0.5).length()
			if d > 3.6 and d < 5.4 and not (y < cy - 2 and absf(x - cx + 0.5) < 1.6):
				img.set_pixel(x, y, Color("#ece6d8"))
	return ImageTexture.create_from_image(img)


## Thin grey smoke curling up off the drum fire.
static func _smoke(parent: Node3D, at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.amount = 8
	p.lifetime = 3.0
	p.preprocess = p.lifetime
	p.local_coords = false
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.5)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/smoke_puff.gdshader")
	m.set_shader_parameter("puff_tex", preload("res://assets/env/rust-yards-1/smoke_puff.png"))
	m.set_shader_parameter("tint", Color(0.5, 0.48, 0.45))
	q.material = m
	p.mesh = q
	p.direction = Vector3(0, 1, 0)
	p.spread = 10.0
	p.gravity = Vector3(0.25, 0.3, 0.05)
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 0.7
	p.angle_min = -180.0
	p.angle_max = 180.0
	var c := Curve.new()
	c.max_value = 4.0
	c.add_point(Vector2(0, 0.4))
	c.add_point(Vector2(1, 2.2))
	p.scale_amount_curve = c
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0, 0.15, 0.6, 1])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0)])
	p.color_ramp = g
	p.position = at
	parent.add_child(p)


# ------------------------------------------------------------ rebel graffiti (v.0043, v.0044)

## Spray paint the rebels left around the district (Tenzin). All original marks: their
## broken ring (the one on their flag), a masked face stencil, the militia's star
## sprayed out with a red cross, and "REBEL!" in chunky letters (v.0044, replacing the
## ring with an arrow). Shaded like the rest of the world (v.0044): dithered darker
## paint toward the bottom, a lit top edge, worn spots where the wall shows through,
## and overspray speckles round the edges.
## Each entry: [street point x, z, direction to look for a wall, height of the middle,
## height in metres (width follows the mark's shape), mark]. A ray from the street point
## finds the wall, so the marks sit on whatever the building there actually is.
const GRAFFITI := [
	[3.0, -30.0, Vector2(1, 0), 2.0, 2.4, "ring"],
	[-3.0, -21.0, Vector2(-1, 0), 1.9, 2.0, "mask"],
	[-3.0, -36.0, Vector2(-1, 0), 2.0, 1.3, "rebel"],
	[3.0, -79.0, Vector2(1, 0), 2.0, 2.4, "star_out"],
	[-3.0, -95.0, Vector2(-1, 0), 2.1, 2.6, "ring"],
	[-14.5, -50.0, Vector2(0, 1), 2.0, 1.2, "rebel"],
	[22.0, -50.0, Vector2(0, -1), 1.6, 1.5, "mask"],
	[31.0, -54.0, Vector2(0, 1), 2.0, 2.4, "star_out"],
	[-31.0, -54.0, Vector2(0, -1), 2.1, 2.6, "ring"],
	[-36.0, -50.0, Vector2(0, 1), 1.9, 2.0, "mask"],
]

static var _graffiti_mats := {}


static func _graffiti(root: Node3D, game: Node3D) -> void:
	var holder := Node3D.new()
	holder.name = "RebelGraffiti"
	root.add_child(holder)
	for g: Array in GRAFFITI:
		var at := Vector2(g[0], g[1])
		var dir: Vector2 = g[2]
		var spot := graffiti_on_wall(holder, game, at, dir, g[3], g[4], g[5])
		if spot and ("--npc-check" in OS.get_cmdline_user_args() or "--graffiti-check" in OS.get_cmdline_user_args()):
			print("graffiti %s at %s" % [g[5], spot.global_position])


## Finds the wall from street point `at` looking along `dir` and sprays `mark` on it,
## `height` m tall, its middle `y` up. Returns the mark's node (its +Z out of the wall),
## or null if there's no wall there. Also used by the tagger and the clean-up crew.
static func graffiti_on_wall(parent: Node3D, game: Node3D, at: Vector2, dir: Vector2, y: float, height: float,
		mark: String, tex: Texture2D = null) -> MeshInstance3D:
	var space := game.get_world_3d().direct_space_state
	var d3 := Vector3(dir.x, 0, dir.y).normalized()
	var from := Vector3(at.x, y, at.y)
	var q := PhysicsRayQueryParameters3D.create(from, from + d3 * 12.0, 1)
	var hit := space.intersect_ray(q)
	if not hit or absf(hit.normal.y) > 0.3:
		push_warning("graffiti %s: no wall from %s" % [mark, from])
		return null
	var n: Vector3 = hit.normal
	n.y = 0
	n = n.normalized()
	var spot := Node3D.new()
	parent.add_child(spot)
	spot.position = hit.position + n * 0.04
	spot.look_at(spot.position - n, Vector3.UP)   # -Z into the wall, so the quad (+Z) faces the street
	var t: Texture2D = tex if tex else graffiti_tex(mark)
	var qd := _quad(spot, Vector2(height * t.get_width() / t.get_height(), height), Vector3.ZERO, _graffiti_mat(mark, t))
	qd.name = "Graffiti_" + mark
	return qd


static func _graffiti_mat(mark: String, t: Texture2D) -> Material:
	var key := [mark, t]
	if not _graffiti_mats.has(key):
		var m := _mat("", t)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		_graffiti_mats[key] = m
	return _graffiti_mats[key]


static var _graffiti_imgs := {}

## The mark as a texture (cached).
static func graffiti_tex(mark: String) -> ImageTexture:
	if not _graffiti_imgs.has(mark):
		_graffiti_imgs[mark] = ImageTexture.create_from_image(graffiti_image(mark))
	return _graffiti_imgs[mark]


const PAINT_RED := Color("#b8382c")
const PAINT_INK := Color("#221e1e")
const PAINT_WHITE := Color("#ddd6c6")
const PAINT_OLIVE := Color("#7e8448")
const PAINT_OUTLINE := Color("#1e1a1a")

## "REBEL!" letters (5 x 7, drawn at double size with thick strokes).
const TAG_GLYPHS := {
	"R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
	"E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
	"B": ["11110", "10001", "10001", "11110", "10001", "10001", "11110"],
	"L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
	"!": ["1", "1", "1", "1", "1", "0", "1"],
}


## The mark's pixels: paint first, then an outline, shading, wear and overspray.
static func graffiti_image(mark: String) -> Image:
	var img: Image
	var c := Vector2(15.5, 14.5)
	match mark:
		"rebel":
			img = Image.create(80, 26, false, Image.FORMAT_RGBA8)
			img.fill(Color(0, 0, 0, 0))
			var x := 3
			var word := "REBEL!"
			for i in word.length():
				var g: Array = TAG_GLYPHS[word[i]]
				var cols: int = String(g[0]).length()
				var lift: int = [2, 0, 3, 1, 2, 0][i]   # letters bounce up and down a little
				var lean := 0
				for gy in 7:
					for gx in cols:
						if String(g[gy])[gx] != "1":
							continue
						# double size, plus one more pixel right and down: chunky marker strokes
						lean = (6 - gy) / 3   # the tops lean right (fast, sprayed on the run)
						for py in 3:
							for px in 3:
								var xx := x + gx * 2 + px + lean
								var yy := 3 + lift + gy * 2 + py
								if xx < img.get_width() and yy < img.get_height():
									img.set_pixel(xx, yy, PAINT_RED)
				x += cols * 2 + 3
		"ring":
			img = _blank32()
			for y in 32:
				for x in 32:
					var d := Vector2(x, y).distance_to(c)
					var a := atan2(y - c.y, x - c.x)
					var gap := a > -1.25 and a < -0.55
					if d > 7.0 and d < 11.5 and not gap:
						img.set_pixel(x, y, PAINT_RED)
		"mask":
			img = _blank32()
			for y in 32:
				for x in 32:
					var dx := (x - 15.5) / 9.5
					var dy := (y - 14.5) / 12.0
					if dx * dx + dy * dy < 1.0:
						img.set_pixel(x, y, PAINT_INK)
			for y in range(11, 16):
				for x in range(8, 24):
					img.set_pixel(x, y, PAINT_WHITE)
			for p in [[11, 13], [12, 13], [19, 13], [20, 13], [11, 12], [20, 12]]:
				img.set_pixel(p[0], p[1], PAINT_RED)
			for x in range(9, 23):
				img.set_pixel(x, 21, PAINT_RED)
		"star_out":
			img = _blank32()
			var pts: Array[Vector2] = []
			for k in 10:
				var r := 12.0 if k % 2 == 0 else 5.0
				var a := -PI / 2.0 + k * PI / 5.0
				pts.append(c + Vector2(cos(a), sin(a)) * r)
			for y in 32:
				for x in 32:
					if _in_poly(Vector2(x + 0.5, y + 0.5), pts):
						img.set_pixel(x, y, PAINT_OLIVE)
			for i in range(3, 28):
				for w in range(-1, 2):
					img.set_pixel(clampi(i + w, 0, 31), i, PAINT_RED)
					img.set_pixel(clampi(31 - i + w, 0, 31), i, PAINT_RED)
		_:
			img = _blank32()
	return _spray_finish(img, mark.hash())


static func _blank32() -> Image:
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img


## Outline, dithered shading (lit from the top left, like the world's textures), a lit
## top edge, worn spots, drips and overspray.
static func _spray_finish(src: Image, seed: int) -> Image:
	var w := src.get_width()
	var h := src.get_height()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var paint := func(x: int, y: int) -> bool:
		return x >= 0 and y >= 0 and x < w and y < h and src.get_pixel(x, y).a > 0.5
	var out := Image.create(w, h, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	for y in h:
		for x in w:
			if paint.call(x, y):
				var col := src.get_pixel(x, y)
				# shade: darker toward the bottom right, in a 4x4 ordered dither
				var shade := float(x) / w * 0.35 + float(y) / h * 0.65
				if FishingGame._bayer(x, y) < (shade - 0.42) * 1.6:
					col = col.darkened(0.28)
				# a lit edge along the top of each stroke
				elif not paint.call(x, y - 1):
					col = col.lightened(0.22)
				# worn: the wall shows through here and there
				if rng.randf() < 0.035:
					continue
				out.set_pixel(x, y, col)
			else:
				# outline: any painted neighbour (black paint gets a pale one, or it'd vanish)
				for o in [[1, 0], [-1, 0], [0, 1], [0, -1]]:
					if paint.call(x + o[0], y + o[1]):
						var nb := src.get_pixel(x + o[0], y + o[1])
						out.set_pixel(x, y, PAINT_WHITE.darkened(0.1) if nb.get_luminance() < 0.15 else PAINT_OUTLINE)
						break
	# drips down from the bottom of a few strokes
	for k in maxi(3, w / 12):
		var x := rng.randi_range(2, w - 3)
		var bottom := -1
		for y in h:
			if paint.call(x, y):
				bottom = y
		if bottom < 0:
			continue
		var col := src.get_pixel(x, bottom).darkened(0.2)
		for y in range(bottom + 2, mini(h, bottom + 3 + rng.randi_range(1, 5))):
			out.set_pixel(x, y, col)
	# overspray: a few loose specks of paint just outside the outline
	for y in h:
		for x in w:
			if out.get_pixel(x, y).a > 0.5:
				continue
			for o in [[2, 0], [-2, 0], [0, 2], [0, -2], [2, 2], [-2, -2]]:
				if paint.call(x + o[0], y + o[1]) and rng.randf() < 0.1:
					out.set_pixel(x, y, src.get_pixel(x + o[0], y + o[1]).darkened(0.15))
					break
	return out


## Even-odd point-in-polygon (for the star).
static func _in_poly(p: Vector2, pts: Array[Vector2]) -> bool:
	var inside := false
	var j := pts.size() - 1
	for i in pts.size():
		var a := pts[i]
		var b := pts[j]
		if (a.y > p.y) != (b.y > p.y) and p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x:
			inside = not inside
		j = i
	return inside


# ------------------------------------------------------------ the rebel roof flicker (v.0044)

## The rebels' roof is two floor slabs at exactly the same height (7.35) that overlap
## in the middle, so their tops fought over every pixel there (the striped "stutter"
## Tenzin saw). Take both tops out of the drawn mesh (collision is already built and
## stays) and lay one roof in their place: same material, same texture mapping, cut
## into 1 m squares so the PS1 vertex snap can't tilt a huge face through anything.
const ROOF_TOP_Y := 7.35
const ROOF_AREA := Rect2(-24.0, -45.0, 17.0, 13.0)   # x, z: around both slabs

static func _fix_rebel_roof(game: Node3D) -> void:
	var mi := game.get_node_or_null("City/col_floor_slab") as MeshInstance3D
	if mi == null or mi.mesh == null:
		return
	var arr := mi.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	if idx.is_empty() or uv.is_empty():
		return
	var xf := mi.global_transform
	var keep := PackedInt32Array()
	var rects: Array[Rect2] = []
	var uv_map: Array = []   # [origin xz, uv at origin, d(uv)/dx, d(uv)/dz] from the first top
	for t in range(0, idx.size(), 3):
		var i0 := idx[t]
		var i1 := idx[t + 1]
		var i2 := idx[t + 2]
		var a := xf * v[i0]
		var b := xf * v[i1]
		var c := xf * v[i2]
		var flat := absf(a.y - ROOF_TOP_Y) < 0.01 and absf(b.y - ROOF_TOP_Y) < 0.01 and absf(c.y - ROOF_TOP_Y) < 0.01
		var mid := Vector2((a.x + b.x + c.x) / 3.0, (a.z + b.z + c.z) / 3.0)
		if flat and ROOF_AREA.has_point(mid):
			var r := Rect2(Vector2(a.x, a.z), Vector2.ZERO).expand(Vector2(b.x, b.z)).expand(Vector2(c.x, c.z))
			rects.append(r)
			if uv_map.is_empty():
				# solve uv = uv0 + ux * dx + uz * dz from the triangle's three corners
				var e1 := Vector2(b.x - a.x, b.z - a.z)
				var e2 := Vector2(c.x - a.x, c.z - a.z)
				var det := e1.x * e2.y - e1.y * e2.x
				if absf(det) > 0.0001:
					var du1 := uv[i1] - uv[i0]
					var du2 := uv[i2] - uv[i0]
					var ux := (du1 * e2.y - du2 * e1.y) / det
					var uz := (du2 * e1.x - du1 * e2.x) / det
					uv_map = [Vector2(a.x, a.z), uv[i0], ux, uz]
			continue
		keep.append_array([i0, i1, i2])
	if rects.is_empty() or uv_map.is_empty():
		return
	var mat := mi.get_surface_override_material(0)
	if mat == null:
		mat = mi.mesh.surface_get_material(0)
	arr[Mesh.ARRAY_INDEX] = keep
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, mi.mesh.surface_get_material(0))
	mi.mesh = m
	mi.set_surface_override_material(0, mat)
	# the new roof: 1 m squares over the union of the old tops
	var bound := rects[0]
	for r in rects:
		bound = bound.merge(r)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var inv := xf.affine_inverse()
	var x0 := bound.position.x
	while x0 < bound.end.x - 0.001:
		var x1 := minf(x0 + 1.0, bound.end.x)
		var z0 := bound.position.y
		while z0 < bound.end.y - 0.001:
			var z1 := minf(z0 + 1.0, bound.end.y)
			var centre := Vector2((x0 + x1) * 0.5, (z0 + z1) * 0.5)
			var covered := false
			for r in rects:
				if r.grow(0.001).has_point(centre):
					covered = true
					break
			if covered:
				var q := [Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)]
				for k in [0, 1, 2, 0, 2, 3]:
					var p: Vector2 = q[k]
					var d: Vector2 = p - uv_map[0]
					st.set_uv(uv_map[1] + uv_map[2] * d.x + uv_map[3] * d.y)
					st.add_vertex(inv * Vector3(p.x, ROOF_TOP_Y, p.y))
			z0 = z1
		x0 = x1
	var roof := MeshInstance3D.new()
	roof.name = "RebelRoofTop"
	roof.mesh = st.commit()
	roof.set_surface_override_material(0, mat)
	mi.add_child(roof)


# ------------------------------------------------------------ the tagger and the clean-up crew (v.0044)

## The rebels' tagger (Tenzin, v.0044): a lemur in the quiet west end of the cross
## street, spraying "REBEL!" on the wall letter by letter, glancing back over his
## shoulder now and then. Placeholder name plate "Tagger".
const TAGGER_WALL := Vector2(-4.0, -77.0)       # street point (north main street); the wall is west of it
const TAGGER_TIME := 45.0                       # seconds to spray the whole word
## The militia's clean-up crew (Tenzin, v.0044): two troopers on the main street by the
## way in from the beach, one scrubbing the rebels' ring off, one rolling paint over it.
const CLEANUP_WALL := Vector2(4.0, -24.0)       # street point; the wall is east of it


static func _tagger(root: Node3D, game: Node3D) -> void:
	var holder := Node3D.new()
	holder.name = "Tagger"
	root.add_child(holder)
	# the word starts blank and fills in as he sprays
	var full := graffiti_image("rebel")
	var work := Image.create(full.get_width(), full.get_height(), false, Image.FORMAT_RGBA8)
	work.fill(Color(0, 0, 0, 0))
	var tex := ImageTexture.create_from_image(work)
	var mark := graffiti_on_wall(holder, game, TAGGER_WALL, Vector2(-1, 0), 1.75, 1.15, "tagger_rebel", tex)
	if mark == null:
		return
	var spot := mark.get_parent() as Node3D
	var out := spot.global_basis.z            # out of the wall
	var along := spot.global_basis.x          # along it, left to right as you face it
	var w := 1.15 * full.get_width() / full.get_height()
	# he stands a step back from the wall, a little left of the word's middle, facing it
	var feet := spot.global_position + out * 0.75 - along * 0.2
	feet.y = _ground_y(game, feet.x, feet.z, 3.0)
	var who := AreaNPCs.spawn(game, [{"id": "rebel-lemur", "name": "Tagger", "x": feet.x, "z": feet.z,
		"look": [spot.global_position.x, spot.global_position.z], "anim": "spray", "y": 3.0}])
	var t: NPC = who[0]
	var can := Node3D.new()
	_cyl(can, 0.035, 0.13, Vector3.ZERO, _mat("#2e3a5e"), 8)
	_cyl(can, 0.026, 0.03, Vector3(0, 0.08, 0), _mat("#c4302a"), 8)
	_box(can, Vector3(0.012, 0.012, 0.02), Vector3(0, 0.1, 0.02), _mat("#d8d0c0"))
	IndustryIsland._hold(t, "spray", "arm_R", can, Vector3(0, -0.02, 0.06), Vector3(-1.2, 0, 0))
	# a can on the ground and a backpack by his feet
	var bag_at := feet - along * 0.5
	_box(holder, Vector3(0.3, 0.32, 0.18), Vector3(bag_at.x, feet.y + 0.16, bag_at.z), _mat("", _dither_tex("#3a4a5a", "#2a3644", 8, 8, 0.3, 31)), spot.global_rotation.y)
	_cyl(holder, 0.035, 0.13, feet + along * 0.45 + Vector3(0, 0.065, 0), _mat("#c4302a"), 8)
	# spray: a fine mist at the column being filled in
	var mist := CPUParticles3D.new()
	mist.amount = 10
	mist.lifetime = 0.5
	mist.local_coords = false
	var qm := QuadMesh.new()
	qm.size = Vector2(0.05, 0.05)
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.albedo_color = Color(0.72, 0.22, 0.17, 0.5)
	qm.material = mm
	mist.mesh = qm
	mist.direction = -out
	mist.spread = 25.0
	mist.initial_velocity_min = 0.15
	mist.initial_velocity_max = 0.35
	mist.gravity = Vector3.ZERO
	holder.add_child(mist)
	# fill the word in a column at a time, left to right
	var timer := Timer.new()
	timer.wait_time = 0.2
	timer.autostart = true
	holder.add_child(timer)
	var state := {"t": TAGGER_TIME * 0.35}   # already a couple of letters in when you arrive
	var cols := full.get_width()
	timer.timeout.connect(func() -> void:
		if game.busy:
			mist.emitting = false
			return   # (cutscenes, conversations: he freezes too)
		state.t += timer.wait_time
		var k := clampf(state.t / TAGGER_TIME, 0.0, 1.0)
		var upto := int(k * cols)
		for x in upto:
			for y in full.get_height():
				work.set_pixel(x, y, full.get_pixel(x, y))
		tex.update(work)
		var mid := spot.global_position + along * ((float(upto) / cols - 0.5) * w)
		mist.global_position = mid + out * 0.15
		mist.emitting = k < 1.0
		if k >= 1.0:
			# done: steps back to admire it, then starts touching it up again a while later
			if t.rest_anim == "spray":
				t.rest_anim = "crossed"
				t.model.play_anim("crossed")
			if state.t > TAGGER_TIME + 25.0:
				state.t = TAGGER_TIME * 0.6
				t.rest_anim = "spray"
				t.model.play_anim("spray"))


static func _cleanup_crew(root: Node3D, game: Node3D) -> void:
	var holder := Node3D.new()
	holder.name = "CleanupCrew"
	root.add_child(holder)
	var mark := graffiti_on_wall(holder, game, CLEANUP_WALL, Vector2(1, 0), 1.9, 2.2, "ring")
	if mark == null:
		return
	var spot := mark.get_parent() as Node3D
	var out := spot.global_basis.z
	var along := spot.global_basis.x
	# fresh paint rolled over the left half of it (a flat wall colour, dithered at the
	# ragged edge the roller hasn't reached yet)
	var cover := Image.create(24, 24, false, Image.FORMAT_RGBA8)
	cover.fill(Color(0, 0, 0, 0))
	var fresh := Color("#a39a84")   # the militia's drab paint, a shade off the wall
	for y in 24:
		for x in 24:
			var edge := 11 + int(2.0 * sin(y * 0.9))
			if x < edge or (x < edge + 3 and FishingGame._bayer(x, y) < 0.5):
				cover.set_pixel(x, y, fresh if (x + y) % 5 else fresh.darkened(0.06))
	var cm := _mat("", ImageTexture.create_from_image(cover))
	cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	var patch := _quad(spot, Vector2(2.2, 2.2), Vector3(-0.25, 0, 0.012), cm)
	patch.name = "FreshPaint"
	var y0 := _ground_y(game, CLEANUP_WALL.x, CLEANUP_WALL.y)
	var scrub_at := spot.global_position + out * 0.7 + along * 0.55
	var roll_at := spot.global_position + out * 0.85 - along * 0.75
	var crew := AreaNPCs.spawn(game, [
		{"id": "gasmask-trooper", "name": "Trooper", "x": scrub_at.x, "z": scrub_at.z,
			"look": [scrub_at.x - out.x, scrub_at.z - out.z], "anim": "scrub", "y": 3.0},
		{"id": "gasmask-trooper", "name": "Trooper", "x": roll_at.x, "z": roll_at.z,
			"look": [roll_at.x - out.x, roll_at.z - out.z], "anim": "roll", "y": 3.0},
	])
	# a scrubbing brush
	var brush := Node3D.new()
	_box(brush, Vector3(0.12, 0.04, 0.06), Vector3.ZERO, _mat("#6a4a2a"))
	_box(brush, Vector3(0.11, 0.03, 0.05), Vector3(0, -0.035, 0), _mat("#d8c070"))
	IndustryIsland._hold(crew[0], "scrub", "arm_R", brush, Vector3(0, 0, 0.05), Vector3.ZERO)
	# a roller on a pole, held in both paws
	var roller := Node3D.new()
	var pole := _cyl(roller, 0.014, 1.1, Vector3(0, 0.45, 0), _mat("#5a4a3a"), 6)
	pole.name = "Pole"
	var drum := _cyl(roller, 0.045, 0.24, Vector3(0, 1.02, 0), _mat("#d8ccb0"), 8)
	drum.rotation.z = PI / 2
	IndustryIsland._hold(crew[1], "roll", "arm_R", roller, Vector3(0, 0, 0.05), Vector3(0.5, 0, 0))
	# buckets, a paint tray, a few drips on the pavement
	var b1 := scrub_at + along * 0.35 + out * 0.1
	_cyl(holder, 0.14, 0.26, Vector3(b1.x, y0 + 0.13, b1.z), _mat("#7a7e80"), 8)
	_cyl(holder, 0.12, 0.02, Vector3(b1.x, y0 + 0.25, b1.z), _mat("#8ab0c0"), 8)   # soapy water
	var b2 := roll_at - along * 0.4 + out * 0.15
	_cyl(holder, 0.14, 0.28, Vector3(b2.x, y0 + 0.14, b2.z), _mat("#c8c0a8"), 8)
	_box(holder, Vector3(0.36, 0.04, 0.28), Vector3(b2.x, y0 + 0.02, b2.z) + along * 0.4, _mat("#9a9488"), spot.global_rotation.y)
	PS1Materials.apply(holder)
