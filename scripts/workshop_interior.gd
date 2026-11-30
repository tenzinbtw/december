class_name WorkshopInterior
extends RefCounted
## Inside the raccoon tinkerer's workshop on the north pier of Industry Island
## (2026-11-30). The brick shell and its doorway come from the area model
## (environments/source/rust_yards_1.py); everything inside is built here:
## his workbench under a pegboard of tools, blueprints of robots and planes,
## a half-built robot on the assembly table, charging docks, a forge, parts
## shelves, oil drums and hanging lamps.
##
## Inside walls (Godot): x -31.75..-19.25, z -40.75..-33.25; floor y 0; ceiling 5.2.
## The doorway is in the south wall, x -27.5..-23.5, 2.3 m high.

const ENV := "res://assets/env/rust-yards-1/rust-yards-1_%s.png"

const X0 := -31.75
const X1 := -19.25
const Z0 := -40.75   # back wall
const Z1 := -33.25   # front wall (doorway)
const BENCH_TOP := 0.72
## Where things are (the robots and the tinkerer use these too)
const TINKERER_AT := Vector3(-25.5, 0, -39.3)
const BENCH_DROP := Vector3(-24.1, BENCH_TOP, -40.25)
const PARTS_BIN := Vector3(-20.35, 0, -35.9)
const TABLE_AT := Vector3(-25.9, 0, -36.8)
const DOCKS := [Vector3(-31.0, 0, -35.2), Vector3(-31.0, 0, -37.7)]

static var _mats := {}


static func build(game: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "WorkshopInterior"
	game.add_child(root)
	var wood := _tex("crate")
	var steel := _tex("steel_dark")
	var rust := _tex("rust")
	var pipe := _tex("pipe_rust")
	var dark := _col(Color(0.2, 0.19, 0.18))
	var hazard := _img("hazard", _hazard_img())
	# an oily concrete floor mat inside (darker than the pier outside)
	_box(root, Vector3(X1 - X0, 0.02, Z1 - Z0), Vector3((X0 + X1) / 2, 0.01, (Z0 + Z1) / 2), _img("floor", _floor_img(), Vector3(6, 4, 1)))

	# --- his workbench along the back wall, pegboard and lamp above it
	var b := Vector3(-25.5, 0, Z0 + 0.42)
	_box(root, Vector3(5.0, 0.08, 0.84), b + Vector3(0, BENCH_TOP - 0.04, 0), wood, true)
	for dx in [-2.4, 0.0, 2.4]:
		_box(root, Vector3(0.1, BENCH_TOP - 0.08, 0.7), b + Vector3(dx, (BENCH_TOP - 0.08) / 2, 0), steel)
	_box(root, Vector3(4.8, 0.05, 0.7), b + Vector3(0, 0.22, 0), wood)   # low shelf
	_box(root, Vector3(4.9, 0.5, 0.82), b + Vector3(0, 0.33, 0), null, true)   # (just the solid bit)
	# on the bench: a vice, a toolbox, a soldering lamp, a robot eye on a stand, cogs
	_box(root, Vector3(0.22, 0.16, 0.18), b + Vector3(-2.0, BENCH_TOP + 0.08, 0.1), steel)
	_box(root, Vector3(0.5, 0.22, 0.26), b + Vector3(-1.2, BENCH_TOP + 0.11, -0.12), _col(Color(0.72, 0.2, 0.16)))
	_box(root, Vector3(0.5, 0.04, 0.26), b + Vector3(-1.2, BENCH_TOP + 0.24, -0.12), _col(Color(0.55, 0.14, 0.12)))
	var lamp_arm := _box(root, Vector3(0.04, 0.6, 0.04), b + Vector3(1.6, BENCH_TOP + 0.3, -0.2), steel)
	lamp_arm.rotation.x = 0.4
	var shade := _cyl(root, 0.12, 0.05, 0.14, _col(Color(0.3, 0.5, 0.45)))
	shade.position = b + Vector3(1.6, BENCH_TOP + 0.62, 0.02)
	_glow_box(root, Vector3(0.08, 0.04, 0.08), b + Vector3(1.6, BENCH_TOP + 0.54, 0.02), Color(1, 0.9, 0.6))
	for k in 3:
		var c := _cyl(root, 0.06 + k * 0.03, 0.06 + k * 0.03, 0.03, _col(Color(0.8, 0.62, 0.25)), 8)
		c.position = b + Vector3(0.4 + k * 0.32, BENCH_TOP + 0.015, 0.15)
	# pegboard of tools and the blueprints on the back wall
	_quad(root, Vector2(4.4, 1.3), Vector3(-25.5, 1.75, Z0 + 0.01), 0.0, _img("pegboard", _pegboard_img()))
	_quad(root, Vector2(1.6, 1.1), Vector3(-29.9, 1.9, Z0 + 0.01), 0.0, _img("print_robot", _blueprint_img(true)))
	_quad(root, Vector2(1.6, 1.1), Vector3(-21.1, 1.9, Z0 + 0.01), 0.0, _img("print_plane", _blueprint_img(false)))
	_quad(root, Vector2(1.4, 1.0), Vector3(X1 - 0.01, 2.3, -34.6), -PI / 2, _img("print_robot2", _blueprint_img(true, 2)))

	# --- the assembly table: a robot being built (see IndustryIsland, which puts it there)
	var t := TABLE_AT
	_box(root, Vector3(1.8, 0.07, 1.0), t + Vector3(0, 0.58, 0), steel, true)
	for dx in [-0.8, 0.8]:
		for dz in [-0.42, 0.42]:
			_box(root, Vector3(0.07, 0.55, 0.07), t + Vector3(dx, 0.275, dz), steel)
	_box(root, Vector3(1.7, 0.5, 0.9), t + Vector3(0, 0.3, 0), null, true)
	# parts on the floor by it: a tread unit, a spare arm, a crate of bolts
	_box(root, Vector3(0.16, 0.24, 0.6), t + Vector3(1.3, 0.12, 0.5), _tex("tyre"))
	_box(root, Vector3(0.06, 0.06, 0.3), t + Vector3(0.6, 0.65, -0.25), _col(Color(0.31, 0.54, 0.5)))
	_box(root, Vector3(0.4, 0.25, 0.3), t + Vector3(-1.25, 0.125, -0.55), wood, true)

	# --- two charging docks on the west wall (hazard plate, back plate, a cable, a light)
	for d: Vector3 in DOCKS:
		_box(root, Vector3(1.0, 0.03, 1.0), d + Vector3(0.1, 0.015, 0), hazard)
		_box(root, Vector3(0.12, 1.1, 0.9), Vector3(X0 + 0.06, 0.55, d.z), steel)
		_glow_box(root, Vector3(0.04, 0.1, 0.1), Vector3(X0 + 0.13, 0.95, d.z + 0.3), Color(0.4, 1.0, 0.5))
		_box(root, Vector3(0.12, 0.12, 0.12), Vector3(X0 + 0.15, 0.6, d.z), dark)

	# --- the forge in the north-east corner, its flue up through the roof
	var f := Vector3(X1 - 0.75, 0, Z0 + 0.8)
	_box(root, Vector3(1.3, 1.0, 1.3), f + Vector3(0, 0.5, 0), _tex("brick"), true)
	_box(root, Vector3(1.4, 0.1, 1.4), f + Vector3(0, 1.05, 0), steel)
	_quad(root, Vector2(0.7, 0.4), f + Vector3(-0.66, 0.45, 0), -PI / 2, _glow_mat("furnace", ENV % "furnace_glow", ENV % "furnace_glow_emit"))
	var flue := _cyl(root, 0.22, 0.22, 4.1, pipe, 8)
	flue.position = f + Vector3(0, 3.15, 0)
	var forge_light := OmniLight3D.new()
	forge_light.light_color = Color(1.0, 0.5, 0.2)
	forge_light.light_energy = 1.4
	forge_light.omni_range = 4.0
	forge_light.position = f + Vector3(-1.0, 0.6, 0)
	root.add_child(forge_light)
	var tw := forge_light.create_tween().set_loops()
	tw.tween_property(forge_light, "light_energy", 1.0, 0.35)
	tw.tween_property(forge_light, "light_energy", 1.5, 0.25)

	# --- parts shelves on the east wall, the parts bin in front of them
	var s := Vector3(X1 - 0.3, 0, -36.0)
	for y in [0.05, 0.6, 1.15, 1.7]:
		_box(root, Vector3(0.5, 0.05, 2.4), s + Vector3(0, y, 0), wood)
	for dz in [-1.15, 1.15]:
		_box(root, Vector3(0.5, 1.8, 0.06), s + Vector3(0, 0.9, dz), steel)
	_box(root, Vector3(0.5, 1.8, 2.4), s + Vector3(0, 0.9, 0), null, true)
	var jar_cols := [Color(0.8, 0.62, 0.25), Color(0.45, 0.47, 0.5), Color(0.54, 0.29, 0.17), Color(0.31, 0.54, 0.5)]
	for k in 12:
		var y: float = [0.6, 1.15, 1.7][k % 3]
		var c := _box(root, Vector3(0.22, randf_range(0.12, 0.3), 0.22), s + Vector3(0, y + 0.1, -0.95 + (k / 3) * 0.6), _col(jar_cols[k % 4]))
		c.position.y = y + 0.025 + c.mesh.size.y / 2
	_box(root, Vector3(0.6, 0.35, 0.55), PARTS_BIN + Vector3(0, 0.175, 0), wood, true)   # the bin (parts sit on top)

	# --- drums, tyres and crates by the door; a propeller and a wing on the west wall
	for k in 3:
		var dr := _cyl(root, 0.28, 0.28, 0.85, _tex(["barrel_red", "barrel_blue", "barrel_yellow"][k]), 8)
		dr.position = Vector3(-21.0 + k * 0.62, 0.425, Z1 - 0.5)
		_solid(dr, Vector3(0.56, 0.85, 0.56))
	for k in 2:
		_box(root, Vector3(0.6, 0.6, 0.6), Vector3(-30.9, 0.3 + k * 0.6, Z1 - 0.55), wood, true)
	var prop := _box(root, Vector3(0.05, 2.0, 0.16), Vector3(X0 + 0.04, 2.8, -36.4), wood)
	prop.rotation.x = 0.5
	_cyl(root, 0.09, 0.09, 0.08, steel, 8).transform = Transform3D(Basis(Vector3.FORWARD, PI / 2), Vector3(X0 + 0.06, 2.8, -36.4))
	_box(root, Vector3(0.05, 0.5, 2.4), Vector3(X0 + 0.04, 3.6, -38.8), _col(Color(0.31, 0.54, 0.5)))

	# --- hanging lamps (shade on a cable) and the lights they give
	for x in [-29.0, -25.5, -22.0]:
		var p := Vector3(x, 0, -37.2)
		var cable := _box(root, Vector3(0.02, 2.0, 0.02), p + Vector3(0, 4.2, 0), dark)
		var sh := _cyl(root, 0.05, 0.28, 0.2, _col(Color(0.3, 0.5, 0.45)), 8)
		sh.position = p + Vector3(0, 3.12, 0)
		_glow_box(root, Vector3(0.12, 0.08, 0.12), p + Vector3(0, 3.0, 0), Color(1, 0.88, 0.6))
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.82, 0.55)
		l.light_energy = 1.3
		l.omni_range = 6.5
		l.position = p + Vector3(0, 2.8, 0)
		root.add_child(l)
		cable.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	PS1Materials.apply(root)
	return root


# ------------------------------------------------------------------ helpers

static func _box(parent: Node3D, size: Vector3, pos: Vector3, m: Material, solid := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if m != null:
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	if solid or m == null:
		_solid(mi, size)
	return mi


static func _solid(mi: Node3D, size: Vector3) -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	sb.add_child(cs)
	mi.add_child(sb)
	sb.set_meta(Surfaces.META, "metal")


static func _cyl(parent: Node3D, r_top: float, r_bot: float, h: float, m: Material, segs := 8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = m
	parent.add_child(mi)
	return mi


## An upright card on a wall; yaw 0 faces +Z (into the room from the back wall).
static func _quad(parent: Node3D, size: Vector2, pos: Vector3, yaw: float, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = size
	mi.mesh = q
	mi.material_override = m
	mi.position = pos
	mi.rotation.y = yaw
	parent.add_child(mi)
	return mi


static func _glow_box(parent: Node3D, size: Vector3, pos: Vector3, c: Color) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 2.0
	return _box(parent, size, pos, m)


static func _col(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		_mats[key] = m
	return _mats[key]


static func _tex(name: String) -> StandardMaterial3D:
	if not _mats.has(name):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(ENV % name)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_mats[name] = m
	return _mats[name]


static func _glow_mat(key: String, tex: String, emit: String) -> StandardMaterial3D:
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(tex)
		m.emission_enabled = true
		m.emission_texture = load(emit)
		m.emission_energy_multiplier = 1.6
		_mats[key] = m
	return _mats[key]


static func _img(key: String, img: Image, uv := Vector3.ONE) -> StandardMaterial3D:
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(img)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.uv1_scale = uv
		_mats[key] = m
	return _mats[key]


# ------------------------------------------------------------------ pictures

static func _hazard_img() -> Image:
	var img := Image.create(16, 16, false, Image.FORMAT_RGB8)
	for x in 16:
		for y in 16:
			img.set_pixel(x, y, Color("e8c22e") if ((x + y) / 4) % 2 == 0 else Color("26221e"))
	return img


static func _floor_img() -> Image:
	var img := Image.create(16, 16, false, Image.FORMAT_RGB8)
	img.fill(Color("5e5a52"))
	for p in [[3, 4], [4, 4], [3, 5], [4, 5], [5, 5], [11, 10], [12, 10], [12, 11]]:
		img.set_pixel(p[0], p[1], Color("3e3b36"))   # oil spots
	for x in 16:
		img.set_pixel(x, 15, Color("54504a"))
	for y in 16:
		img.set_pixel(15, y, Color("54504a"))
	return img


static func _pegboard_img() -> Image:
	var img := Image.create(44, 13, false, Image.FORMAT_RGB8)
	img.fill(Color("8a6a46"))
	for x in range(1, 44, 3):
		for y in range(1, 13, 3):
			img.set_pixel(x, y, Color("5e452c"))
	var g := Color("9a9c9e")
	var r := Color("c8322a")
	# a wrench, a hammer, a saw, screwdrivers, pliers
	for y in range(2, 11): img.set_pixel(4, y, g)
	for x in range(3, 6): img.set_pixel(x, 2, g); img.set_pixel(x, 10, g)
	for y in range(3, 11): img.set_pixel(10, y, Color("6b4a2a"))
	for x in range(8, 13): img.set_pixel(x, 2, g); img.set_pixel(x, 3, g)
	for x in range(16, 26):
		for y in range(3, 6 + (26 - x) / 4): img.set_pixel(x, y, g)
	for x in range(26, 29):
		for y in range(3, 7): img.set_pixel(x, y, Color("6b4a2a"))
	for k in 3:
		for y in range(2, 6): img.set_pixel(32 + k * 2, y, r)
		for y in range(6, 10): img.set_pixel(32 + k * 2, y, g)
	for y in range(3, 10): img.set_pixel(40, y, g); img.set_pixel(42, y, g)
	return img


static func _blueprint_img(robot: bool, seed := 1) -> Image:
	var img := Image.create(32, 22, false, Image.FORMAT_RGB8)
	img.fill(Color("2f4f86"))
	var w := Color("d8e4f0")
	var faint := Color("4a6aa0")
	for x in range(0, 32, 4):
		for y in 22: img.set_pixel(x, y, faint)
	for y in range(0, 22, 4):
		for x in 32: img.set_pixel(x, y, faint)
	if robot:
		var ox := 9 + seed
		_rect(img, ox, 8, ox + 10, 16, w)          # body
		_rect(img, ox - 1, 16, ox + 11, 19, w)     # treads
		for x in [ox + 3, ox + 7]:
			_circle(img, x, 4, 2, w)               # eyes
		for y in range(6, 8): img.set_pixel(ox + 5, y, w)
		for x in range(ox + 11, ox + 15): img.set_pixel(x, 11, w)   # arm
	else:
		for x in range(6, 26): img.set_pixel(x, 11, w)      # fuselage
		for x in range(6, 26): img.set_pixel(x, 13, w)
		_rect(img, 13, 4, 16, 20, w)                        # wing
		_rect(img, 5, 8, 7, 14, w)                          # tail
		for y in range(8, 17): img.set_pixel(27, y, w)      # propeller
	for x in range(2, 12): img.set_pixel(x, 20, w)          # the title line
	return img


static func _rect(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	for x in range(x0, x1 + 1):
		img.set_pixel(x, y0, c); img.set_pixel(x, y1, c)
	for y in range(y0, y1 + 1):
		img.set_pixel(x0, y, c); img.set_pixel(x1, y, c)


static func _circle(img: Image, cx: int, cy: int, r: int, c: Color) -> void:
	for a in 16:
		var t := a * TAU / 16.0
		img.set_pixel(clampi(cx + roundi(cos(t) * r), 0, 31), clampi(cy + roundi(sin(t) * r), 0, 21), c)
