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
	var rim_y := _ground_y(game, FOUNTAIN.x + 3.05, FOUNTAIN.y)
	var roof_y := _ground_y(game, ROOF_PROBE.x, ROOF_PROBE.y)

	_garden(root, game)
	var easel_at := _easel(root, game)
	var lib := _on_rim(LIBRARIAN_DIR, 3.0)
	var vet := _on_rim(VETERAN_DIR, 3.62)
	_books(root, lib, LIBRARIAN_DIR, rim_y)
	_beggar_things(root, vet, VETERAN_DIR, plaza_y)

	var g_stand := GARDEN + Vector2(-0.3, 1.45)
	var folk := [
		{"id": "hen", "name": "Gardener", "x": g_stand.x, "z": g_stand.y, "look": [g_stand.x, GARDEN.y], "anim": "tend", "y": 3.0},
		{"id": "poodle", "name": "Painter", "x": PAINTER.x, "z": PAINTER.y, "look": [easel_at.x, easel_at.y], "anim": "paint", "y": 3.0},
		{"id": "sloth", "name": "Librarian", "x": lib.x, "z": lib.y, "look": [lib.x + LIBRARIAN_DIR.x, lib.y + LIBRARIAN_DIR.y],
			"anim": "read", "talk_anim": "sit", "turn": false, "seat": rim_y},
		{"id": "porcupine", "name": "Veteran", "x": vet.x, "z": vet.y, "look": [vet.x + VETERAN_DIR.x, vet.y + VETERAN_DIR.y],
			"anim": "beg", "talk_anim": "beg", "turn": false, "at_y": plaza_y},
	]
	AreaNPCs.spawn(game, folk)
	_plant_collector(root, game)
	_rebel_camp(root, game, roof_y)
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
	var sign := _quad(s, Vector2(0.52, 0.36), Vector3(0, 0.19, 0), _mat("", _sign_tex()))
	sign.rotation.x = -0.28
	sign.rotation.y = PI   # quads face -Z: turn it to face out from the tree
	var back := _box(s, Vector3(0.52, 0.36, 0.01), Vector3(0, 0.19, -0.03), _mat("#a8885a"))
	back.rotation.x = -0.28


## "HUNGRY / ANYTHING / HELPS" in a 3x5 pixel hand on cardboard.
const GLYPHS := {
	"A": ["010", "101", "111", "101", "101"], "E": ["111", "100", "110", "100", "111"],
	"G": ["011", "100", "101", "101", "011"], "H": ["101", "101", "111", "101", "101"],
	"I": ["111", "010", "010", "010", "111"], "L": ["100", "100", "100", "100", "111"],
	"N": ["101", "111", "111", "111", "101"], "P": ["110", "101", "110", "100", "100"],
	"R": ["110", "101", "110", "101", "101"], "S": ["011", "100", "010", "001", "110"],
	"T": ["111", "010", "010", "010", "010"], "U": ["101", "101", "101", "101", "111"],
	"Y": ["101", "101", "010", "010", "010"],
}


static func _sign_tex() -> ImageTexture:
	var w := 36
	var h := 24
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var card := Color("#c8a46a")
	var card2 := Color("#b08c56")
	for y in h:
		for x in w:
			img.set_pixel(x, y, card2 if (x * 7 + y * 3) % 11 == 0 or x == 0 or y == 0 or x == w - 1 or y == h - 1 else card)
	var ink := Color("#2a2420")
	var lines := ["HUNGRY", "ANYTHING", "HELPS"]
	for li in lines.size():
		var word: String = lines[li]
		var x0 := (w - word.length() * 4 + 1) / 2
		var y0 := 2 + li * 7
		for ci in word.length():
			var g: Array = GLYPHS[word[ci]]
			for gy in 5:
				for gx in 3:
					if g[gy][gx] == "1":
						img.set_pixel(x0 + ci * 4 + gx, y0 + gy + (1 if ci % 3 == 1 else 0), ink)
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
	var fl2 := _quad(camp, Vector2(0.95, 0.62), Vector3(-21.9, ry + 2.65, -35.6), _mat("", _flag_tex()))
	fl2.rotation.y = PI

	var rebels := [
		# the leader at the corner of the roof, arms folded, watching the plaza and the militia beyond
		{"id": "rebel-leader", "name": "Rebel Leader", "x": -12.9, "z": -42.9, "look": [0.0, -52.0], "anim": "crossed", "y": ry + 2.0},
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
