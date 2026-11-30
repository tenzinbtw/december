class_name MarakkisLife
extends RefCounted
## Marakkis lived in (2026-11-30, Tenzin asked): every townsperson at a job
## with props, more desert folk, and set dressing round the market built in
## code (sun sails over the aisles, a tea corner, the seer's tent, the lantern
## shop, spice sacks, jugs by the oasis, a pigeon flock by the obelisk).
##
## Coordinates are Godot x, z in dune_bazaar_1.tscn (Blender y = -z). The souk
## arcade runs x -4..24, z -4.5..4.5 (stall bays behind counters at |z| 4.9..5.5);
## the market square is west of it, the obelisk at (-29, -8), stall rows face
## the aisles at z -19.5 and z 4.5, the oasis is round (-30, 28), the meerkat
## elder's domed hall is north (porch steps at z -30), the east gate at x 30.
## Movement (patrols, pigeons) happens in _physics_process only: no await loops.

## Townsfolk (AreaNPCs format). The first six came in PR 22 (models in
## assets/characters/npcs/); the rest are new desert folk (assets/characters/<id>/).
## Names are placeholder role labels (dialogue/marakkis.txt).
const PEOPLE := [
	# --- the covered souk
	{"id": "fennec_spiceseller", "dir": "npcs/fennec_spiceseller", "name": "Herbalist", "x": 4.55, "z": 3.85, "y": 2.0, "look": [3.0, 0.0], "anim": "scoop"},
	{"id": "sand-cat", "name": "Lantern Seller", "x": 20.0, "z": -3.85, "y": 2.0, "look": [18.5, 0.0], "anim": "polish"},
	# --- the rug line at the north of the square: the camel beats a hanging rug
	{"id": "camel_merchant", "dir": "npcs/camel_merchant", "name": "Merchant", "x": -28.1, "z": -27.35, "look": [-28.1, -29.0], "anim": "beat"},
	# --- a market stall on the square
	{"id": "mongoose", "name": "Fruit Seller", "x": -21.95, "z": 3.3, "look": [-21.0, 6.0], "anim": "gesture"},
	# --- the tea corner by the souk mouth
	{"id": "hoopoe", "name": "Tea Seller", "x": -9.3, "z": 6.0, "look": [-9.3, 8.0], "anim": "pour"},
	{"id": "vulture", "name": "Old Timer", "x": -11.7, "z": 7.0, "look": [-10.5, 7.0], "anim": "sitsip", "talk_anim": "sitsip", "turn": false, "seat": 0.16},
	# --- the seer in her tent, the drummer at the foot of the obelisk
	{"id": "oryx_fortuneteller", "dir": "npcs/oryx_fortuneteller", "name": "Seer", "x": -39.3, "z": -9.0, "look": [-36.0, -9.0], "anim": "cards", "talk_anim": "cards", "turn": false, "seat": 0.16},
	{"id": "hyrax", "name": "Drummer", "x": -25.5, "z": -8.0, "look": [-20.0, -8.0], "anim": "drum", "talk_anim": "drum", "turn": false, "seat": 0.05},
	# --- the scribe at his writing desk below the elder's hall
	{"id": "ibis", "name": "Scribe", "x": -21.6, "z": -28.6, "look": [-21.6, -26.0], "anim": "clipboard", "talk_anim": "idle"},
	# --- the oasis: the waterman filling jugs; the two kids play chase round the pool
	{"id": "gecko_waterseller", "dir": "npcs/gecko_waterseller", "name": "Waterman", "x": -30.0, "z": 19.35, "look": [-30.0, 28.0], "anim": "fill", "talk_anim": "idle"},
	{"id": "meerkat_kid", "dir": "npcs/meerkat_kid", "name": "Youngster", "x": -30.0, "z": 17.5, "look": [-30.0, 28.0]},
	{"id": "jerboa", "name": "Runner", "x": -30.0, "z": 38.5, "look": [-30.0, 28.0]},
	# --- the east gate
	{"id": "jackal_guard", "dir": "npcs/jackal_guard", "name": "Gatekeeper", "x": 32.6, "z": -3.6, "y": 2.0, "look": [40.0, -3.6], "anim": "watch", "talk_anim": "idle"},
	# --- people on the move: the porter from the east road to the cart, a shopper doing the rounds
	{"id": "aardvark", "name": "Porter", "x": 46.0, "z": 2.0, "y": 2.0, "look": [40.0, 2.0]},
	{"id": "caracal", "name": "Shopper", "x": 21.0, "z": 1.5, "y": 2.0, "look": [0.0, 1.5]},
]
const PORTER_ROUTE := [[46.0, 2.0], [27.0, 2.0], [0.0, -2.0], [-7.0, -2.0], [-8.0, -10.6]]
const SHOPPER_ROUTE := [[21.0, 1.5], [-2.0, 1.5], [-8.0, 2.0], [-12.0, 3.9], [-44.0, 3.9]]
const OASIS := Vector2(-30.0, 28.0)
const CHASE_R := 10.5
const CHASE_POINTS := 12

## The four aisle crossings that already have lantern poles at x +-3.4 (the sun sails go over them).
const SAILS := [Vector2(-37, -19.5), Vector2(-21, -19.5), Vector2(-37, 4.5), Vector2(-21, 4.5)]
const TEA := Vector3(-10.5, 0, 7.0)
const TENT := Vector3(-38.4, 0, -9.0)
const PIGEONS_AT := Vector3(-22.5, 0, -11.5)

static var _mats := {}


static func spawn(game: Node3D) -> void:
	var props := Node3D.new()
	props.name = "MarakkisProps"
	game.add_child(props)
	var folk := AreaNPCs.spawn(game, PEOPLE)
	var by := {}
	for n: NPC in folk:
		by[n.npc_id] = n
	# on the move
	Patrol.attach(by.porter, game, PORTER_ROUTE, false, 0.85)
	Patrol.attach(by.shopper, game, SHOPPER_ROUTE, false, 0.95)
	var ring := []
	for i in CHASE_POINTS:
		var a := TAU * i / CHASE_POINTS
		ring.append([OASIS.x + sin(a) * CHASE_R, OASIS.y - cos(a) * CHASE_R])
	Patrol.attach(by.youngster, game, ring, true, 2.3)
	var ring2 := ring.slice(3) + ring.slice(0, 3)   # the runner starts a quarter lap ahead
	Patrol.attach(by.runner, game, ring2, true, 2.3)
	_dressing(props)
	_folk_props.call_deferred(game, by, props)
	var flock := PigeonFlock.new()
	flock.name = "Pigeons"
	flock.home = PIGEONS_AT
	flock.game = game
	props.add_child(flock)


# ------------------------------------------------------------------ helpers

static func _mat(c: Color, tex: Texture2D = null, glow := 0.0) -> StandardMaterial3D:
	var key := [c, tex, glow]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if tex:
		m.albedo_texture = tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	_mats[key] = m
	return m


## A little pixel texture: stripes of the given colours across x, `w` texels each, a darker hem top and bottom.
static func _stripes(cols: Array, w: int) -> ImageTexture:
	var n := cols.size() * w
	var img := Image.create(n, 16, false, Image.FORMAT_RGB8)
	for x in n:
		var c: Color = cols[(x / w) % cols.size()]
		for y in 16:
			img.set_pixel(x, y, c.darkened(0.25) if y == 0 or y == 15 else c)
	return ImageTexture.create_from_image(img)


## A rug: border colour, field colour, a diamond in the middle.
static func _rug_tex(border: Color, field: Color, motif: Color) -> ImageTexture:
	var img := Image.create(16, 24, false, Image.FORMAT_RGB8)
	for y in 24:
		for x in 16:
			var c := field
			if x < 2 or x > 13 or y < 2 or y > 21:
				c = border
			elif abs(x - 7.5) + abs(y - 11.5) * 0.66 < 4.5:
				c = motif
			elif (x + y) % 6 == 0:
				c = field.darkened(0.12)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


static func _box(parent: Node3D, size: Vector3, pos: Vector3, m: Material, rot_y := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	mi.rotation.y = rot_y
	parent.add_child(mi)
	return mi


static func _cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, m: Material, segs := 8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _ball(parent: Node3D, r: float, pos: Vector3, m: Material, squash := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0 * squash
	sm.radial_segments = 8
	sm.rings = 4
	mi.mesh = sm
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


## A flat rug lying on the ground (a hair above it so it never flickers).
static func _rug(parent: Node3D, pos: Vector3, size: Vector2, tex: Texture2D, rot_y := 0.0) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()   # one face with the whole texture on it (a BoxMesh splits it over six)
	pm.size = size
	mi.mesh = pm
	mi.material_override = _mat(Color.WHITE, tex)
	mi.position = pos + Vector3(0, 0.015, 0)
	mi.rotation.y = rot_y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## A clay pot / jug: a squashed ball body and a neck.
static func _jug(parent: Node3D, pos: Vector3, s: float, c: Color) -> void:
	_ball(parent, 0.2 * s, pos + Vector3(0, 0.19 * s, 0), _mat(c), 1.05)
	_cyl(parent, 0.07 * s, 0.09 * s, 0.14 * s, pos + Vector3(0, 0.42 * s, 0), _mat(c.darkened(0.1)), 6)


## A hanging lantern: a brass cap, a glowing body, a ring on top.
static func _lantern(parent: Node3D, pos: Vector3, c: Color, s := 1.0) -> void:
	var brass := _mat(Color(0.78, 0.6, 0.25))
	_cyl(parent, 0.03 * s, 0.1 * s, 0.07 * s, pos + Vector3(0, 0.15 * s, 0), brass, 6)
	_cyl(parent, 0.1 * s, 0.07 * s, 0.22 * s, pos, _mat(c, null, 1.6), 6)
	_cyl(parent, 0.04 * s, 0.07 * s, 0.05 * s, pos + Vector3(0, -0.13 * s, 0), brass, 6)


static func _post(parent: Node3D, pos: Vector3, h: float) -> void:
	_box(parent, Vector3(0.1, h, 0.1), pos + Vector3(0, h * 0.5, 0), _mat(Color(0.45, 0.3, 0.18)))


## A cloth canopy on four posts: `size` x/z, `h` = height of the cloth, sagging a touch.
static func _canopy(parent: Node3D, centre: Vector3, size: Vector2, h: float, tex: Texture2D) -> void:
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_post(parent, centre + Vector3(sx * size.x * 0.5, 0, sz * size.y * 0.5), h)
	# two panels meeting a bit lower in the middle (a soft sag)
	for side in [-1, 1]:
		var p := _box(parent, Vector3(size.x + 0.2, 0.03, size.y * 0.5 + 0.05), centre + Vector3(0, h - 0.06, side * size.y * 0.25), _mat(Color.WHITE, tex))
		p.rotation.x = side * -0.12
	# a valance flap at the front and back
	for side in [-1, 1]:
		_box(parent, Vector3(size.x + 0.2, 0.22, 0.02), centre + Vector3(0, h - 0.15, side * (size.y * 0.5 + 0.03)), _mat(Color.WHITE, tex))


static func _solid(parent: Node3D, pos: Vector3, size: Vector3) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	b.add_child(cs)
	b.position = pos + Vector3(0, size.y * 0.5, 0)
	parent.add_child(b)


## Smoke curling up from a brazier or the like.
static func _smoke(parent: Node3D, at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.amount = 10
	p.lifetime = 2.6
	p.local_coords = false
	var q := QuadMesh.new()
	q.size = Vector2(0.22, 0.22)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	q.material = m
	p.mesh = q
	p.direction = Vector3.UP
	p.spread = 12.0
	p.gravity = Vector3(0.25, 0.35, 0)
	p.initial_velocity_min = 0.25
	p.initial_velocity_max = 0.45
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.6
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.85, 0.82, 0.78, 0.55), Color(0.9, 0.88, 0.85, 0.0)])
	g.offsets = PackedFloat32Array([0, 1])
	p.color_ramp = g
	p.position = at
	parent.add_child(p)


## Puffs of dust off the rug every time the beater lands.
static func _dust(parent: Node3D, at: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 12
	p.lifetime = 0.9
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.85
	p.local_coords = false
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	p.mesh = q
	p.direction = Vector3(0, 0.3, 1)
	p.spread = 60.0
	p.gravity = Vector3(0, -0.4, 0)
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 0.9
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.86, 0.74, 0.55, 0.8), Color(0.9, 0.8, 0.62, 0.0)])
	g.offsets = PackedFloat32Array([0, 1])
	p.color_ramp = g
	p.position = at
	parent.add_child(p)
	return p


# ------------------------------------------------------------------ set dressing

static func _dressing(P: Node3D) -> void:
	var sand_red := _stripes([Color(0.86, 0.3, 0.22), Color(0.96, 0.9, 0.78)], 2)
	var teal := _stripes([Color(0.16, 0.6, 0.62), Color(0.95, 0.9, 0.78), Color(0.16, 0.6, 0.62), Color(0.9, 0.7, 0.25)], 2)
	var saffron := _stripes([Color(0.93, 0.66, 0.2), Color(0.96, 0.9, 0.78)], 3)
	var indigo := _stripes([Color(0.24, 0.28, 0.58), Color(0.95, 0.9, 0.78)], 2)
	# --- sun sails over the aisle crossings, tied to the lantern poles, sagging between them
	var sail_tex := [sand_red, teal, saffron, indigo]
	for i in SAILS.size():
		var c: Vector2 = SAILS[i]
		for side in [-1, 1]:
			var s := _box(P, Vector3(6.8, 0.03, 2.1), Vector3(c.x, 4.55, c.y + side * 1.0), _mat(Color.WHITE, sail_tex[i]))
			s.rotation.x = side * -0.1
		# guy ropes from the sail corners down to pegs, so it reads as tied up
		for sx in [-1, 1]:
			for sz in [-1, 1]:
				var a := Vector3(c.x + sx * 3.4, 4.45, c.y + sz * 2.05)
				var b := Vector3(c.x + sx * 3.4, 4.6, c.y)
				var rope := _box(P, Vector3(0.02, 0.02, a.distance_to(b)), (a + b) * 0.5, _mat(Color(0.75, 0.66, 0.48)))
				rope.look_at_from_position((a + b) * 0.5, b, Vector3.UP)

	# --- the tea corner by the souk mouth: a shade, rugs, a low brass table, cushions, a brazier
	_canopy(P, TEA, Vector2(3.4, 3.0), 2.5, teal)
	_rug(P, TEA, Vector2(2.6, 2.2), _rug_tex(Color(0.55, 0.12, 0.14), Color(0.8, 0.24, 0.2), Color(0.95, 0.78, 0.32)))
	var brass := _mat(Color(0.82, 0.62, 0.26))
	_cyl(P, 0.04, 0.06, 0.28, TEA + Vector3(0, 0.14, 0), brass, 6)
	_cyl(P, 0.46, 0.46, 0.04, TEA + Vector3(0, 0.3, 0), brass, 10)
	_teapot(P, TEA + Vector3(0.1, 0.32, -0.05), 1.0)
	for k in 4:
		var a := k * TAU / 4.0 + 0.4
		_cyl(P, 0.035, 0.028, 0.07, TEA + Vector3(cos(a) * 0.28, 0.355, sin(a) * 0.28), _mat(Color(0.75, 0.5, 0.2), null, 0.2), 6)
	var cush := [Color(0.85, 0.65, 0.2), Color(0.25, 0.45, 0.7), Color(0.7, 0.2, 0.35)]
	for k in 3:
		var a := PI + (k - 1) * 0.9
		var cp := TEA + Vector3(cos(a) * 1.2, 0.07, sin(a) * 1.2)
		_box(P, Vector3(0.6, 0.14, 0.6), cp, _mat(cush[k]), a)
	# the brazier with the kettle on it, smoke going up
	var bz := TEA + Vector3(1.25, 0, 0.6)
	_cyl(P, 0.22, 0.14, 0.42, bz + Vector3(0, 0.21, 0), _mat(Color(0.25, 0.22, 0.2)), 8)
	_cyl(P, 0.2, 0.2, 0.04, bz + Vector3(0, 0.43, 0), _mat(Color(1.0, 0.45, 0.12), null, 1.8), 8)
	_teapot(P, bz + Vector3(0, 0.45, 0), 1.3)
	_smoke(P, bz + Vector3(0, 0.75, 0))
	_solid(P, bz, Vector3(0.45, 0.5, 0.45))
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.6, 0.3)
	glow.light_energy = 0.6
	glow.omni_range = 2.2
	glow.position = bz + Vector3(0, 0.6, 0)
	P.add_child(glow)

	# --- the seer's tent: purple canopy, a rug, a low table with a glowing crystal ball, cushions
	var plum := _stripes([Color(0.42, 0.18, 0.5), Color(0.3, 0.12, 0.38)], 3)
	_canopy(P, TENT, Vector2(2.8, 2.6), 2.3, plum)
	_rug(P, TENT, Vector2(2.4, 2.2), _rug_tex(Color(0.2, 0.12, 0.32), Color(0.38, 0.22, 0.55), Color(0.92, 0.78, 0.3)))
	var tbl := TENT + Vector3(0.55, 0, 0)
	_box(P, Vector3(0.6, 0.3, 0.6), tbl + Vector3(0, 0.15, 0), _mat(Color(0.35, 0.22, 0.14)))
	_box(P, Vector3(0.66, 0.02, 0.66), tbl + Vector3(0, 0.31, 0), _mat(Color(0.55, 0.2, 0.5)))
	_cyl(P, 0.08, 0.1, 0.05, tbl + Vector3(0, 0.345, 0), brass, 6)
	_ball(P, 0.13, tbl + Vector3(0, 0.49, 0), _mat(Color(0.65, 0.55, 1.0), null, 1.4))
	for k in 3:   # cards laid out
		_box(P, Vector3(0.08, 0.01, 0.12), tbl + Vector3(-0.2, 0.33, -0.18 + k * 0.18), _mat(Color(0.95, 0.92, 0.85)))
	_box(P, Vector3(0.6, 0.14, 0.6), TENT + Vector3(1.35, 0.07, 0), _mat(Color(0.85, 0.65, 0.2)))   # the visitor's cushion
	_box(P, Vector3(0.6, 0.14, 0.6), TENT + Vector3(-0.9, 0.07, 0), _mat(Color(0.7, 0.2, 0.35)))   # hers
	_solid(P, tbl, Vector3(0.6, 0.5, 0.6))
	var orb := OmniLight3D.new()
	orb.light_color = Color(0.7, 0.55, 1.0)
	orb.light_energy = 0.7
	orb.omni_range = 2.0
	orb.position = tbl + Vector3(0, 0.6, 0)
	P.add_child(orb)
	var tw := orb.create_tween().set_loops()
	tw.tween_property(orb, "light_energy", 1.1, 1.4)
	tw.tween_property(orb, "light_energy", 0.5, 1.4)

	# --- the lantern shop in the souk: lanterns hanging from the bay's lintel, more stacked by the counter
	var cols := [Color(0.95, 0.55, 0.2), Color(0.3, 0.7, 0.75), Color(0.85, 0.25, 0.3), Color(0.95, 0.8, 0.3), Color(0.45, 0.4, 0.85)]
	for k in 5:
		var lx := 17.1 + k * 0.7
		var drop := 0.35 + (k % 2) * 0.3
		_box(P, Vector3(0.015, drop, 0.015), Vector3(lx, 3.2 - drop * 0.5, -4.6), _mat(Color(0.3, 0.25, 0.2)))
		_lantern(P, Vector3(lx, 3.2 - drop - 0.12, -4.6), cols[k])
	for k in 3:
		_lantern(P, Vector3(16.6 + (k % 2) * 0.25, 0.14 + (k / 2) * 0.32, -4.4 + (k % 2) * 0.1), cols[(k + 2) % 5], 1.2)
	var shop := OmniLight3D.new()
	shop.light_color = Color(1.0, 0.75, 0.45)
	shop.light_energy = 0.9
	shop.omni_range = 3.0
	shop.position = Vector3(18.5, 2.3, -4.4)
	P.add_child(shop)

	# --- the spice seller's open sacks out in front of her bay, each heaped with a colour
	var spice := [Color(0.85, 0.35, 0.12), Color(0.95, 0.72, 0.15), Color(0.55, 0.3, 0.15), Color(0.5, 0.62, 0.25), Color(0.75, 0.15, 0.15)]
	for k in 5:
		var sp := Vector3(5.0 + k * 0.75, 0, 4.15 - (k % 2) * 0.12)
		_cyl(P, 0.24, 0.22, 0.42, sp + Vector3(0, 0.21, 0), _mat(Color(0.82, 0.72, 0.52)), 8)
		_cyl(P, 0.27, 0.24, 0.06, sp + Vector3(0, 0.43, 0), _mat(Color(0.72, 0.62, 0.42)), 8)   # rolled-down rim
		_cyl(P, 0.02, 0.22, 0.2, sp + Vector3(0, 0.52, 0), _mat(spice[k]), 8)
		_solid(P, sp, Vector3(0.45, 0.45, 0.45))

	# --- the fruit seller's stall: fruit piled on the counter and crates of melons beside it
	var fruit := Vector3(-24.0, 0.95, 2.4)
	var fc := [Color(0.95, 0.55, 0.12), Color(0.85, 0.2, 0.2), Color(0.95, 0.85, 0.25), Color(0.55, 0.75, 0.25)]
	for k in 9:
		var fx := -0.9 + (k % 5) * 0.45 + (0.22 if k >= 5 else 0.0)
		_ball(P, 0.11, fruit + Vector3(fx, 0.1 + (0.14 if k >= 5 else 0.0), -0.05), _mat(fc[k % fc.size()]))
	for k in 2:
		var cr := Vector3(-26.3 - k * 0.8, 0, 3.3)
		_box(P, Vector3(0.7, 0.4, 0.5), cr + Vector3(0, 0.2, 0), _mat(Color(0.6, 0.42, 0.24)))
		for j in 3:
			_ball(P, 0.16, cr + Vector3(-0.2 + j * 0.2, 0.5, 0), _mat(Color(0.35, 0.6, 0.25)), 0.85)
		_solid(P, cr, Vector3(0.7, 0.5, 0.5))

	# --- the drummer's rug, a bowl for coins
	_rug(P, Vector3(-25.0, 0, -8.0), Vector2(1.4, 1.8), _rug_tex(Color(0.2, 0.35, 0.55), Color(0.85, 0.72, 0.45), Color(0.75, 0.2, 0.2)), PI / 2)
	_cyl(P, 0.16, 0.1, 0.08, Vector3(-24.0, 0.04, -7.2), brass, 8)
	for k in 3:
		_cyl(P, 0.03, 0.03, 0.01, Vector3(-24.02 + k * 0.03, 0.085, -7.2 + k * 0.02), _mat(Color(0.95, 0.8, 0.3)), 6)

	# --- the scribe's writing desk: a slanted top, scrolls, an inkpot, a stool
	var desk := Vector3(-21.6, 0, -27.75)
	_box(P, Vector3(1.0, 0.55, 0.5), desk + Vector3(0, 0.275, 0), _mat(Color(0.42, 0.27, 0.16)))
	var top := _box(P, Vector3(1.05, 0.04, 0.56), desk + Vector3(0, 0.6, 0), _mat(Color(0.5, 0.33, 0.2)))
	top.rotation.x = 0.2
	_box(P, Vector3(0.4, 0.01, 0.3), desk + Vector3(-0.15, 0.63, 0.02), _mat(Color(0.93, 0.88, 0.74)))
	_cyl(P, 0.04, 0.05, 0.07, desk + Vector3(0.36, 0.64, 0.0), _mat(Color(0.1, 0.1, 0.14)), 6)
	for k in 3:
		var sc := _cyl(P, 0.04, 0.04, 0.35, desk + Vector3(-0.3 + k * 0.12, 0.08, 0.45), _mat(Color(0.9, 0.84, 0.68)), 6)
		sc.rotation.z = PI / 2
	_solid(P, desk, Vector3(1.0, 0.65, 0.5))

	# --- the oasis: the waterman's jugs and a yoke laid down, reeds of washing on a line between two palms' posts
	for k in 4:
		_jug(P, Vector3(-31.6 + k * 0.42 + (1.6 if k >= 2 else 0.0), 0, 18.9 - (k % 2) * 0.2), 1.0, [Color(0.72, 0.42, 0.26), Color(0.8, 0.5, 0.3)][k % 2])
	var yoke := _box(P, Vector3(1.6, 0.06, 0.06), Vector3(-30.0, 0.05, 18.2), _mat(Color(0.5, 0.34, 0.2)))
	yoke.rotation.y = 0.15
	# washing hung out to dry along the south wall houses (a line on two posts, cloths pegged on it)
	var line_a := Vector3(-24.0, 0, 35.0)
	var line_b := Vector3(-18.0, 0, 35.0)
	_post(P, line_a, 2.1)
	_post(P, line_b, 2.1)
	_box(P, Vector3(6.0, 0.015, 0.015), (line_a + line_b) * 0.5 + Vector3(0, 2.05, 0), _mat(Color(0.75, 0.66, 0.48)))
	var cloth := [Color(0.95, 0.92, 0.84), Color(0.2, 0.55, 0.6), Color(0.85, 0.3, 0.22), Color(0.93, 0.7, 0.2), Color(0.95, 0.92, 0.84)]
	for k in 5:
		_box(P, Vector3(0.75, 0.7 + (k % 2) * 0.2, 0.02), Vector3(-23.2 + k * 1.1, 1.7 - (k % 2) * 0.1, 35.0), _mat(cloth[k]))

	# --- the porter's drop: sacks stacked by the hand cart
	for k in 4:
		_cyl(P, 0.2, 0.25, 0.45, Vector3(-7.3 + (k % 2) * 0.48, 0.22 + (k / 2) * 0.42, -11.6), _mat(Color(0.78, 0.68, 0.46)), 6)
	_solid(P, Vector3(-7.05, 0, -11.6), Vector3(1.0, 0.85, 0.5))

	# --- more rugs for sale laid out along the rug line, and stacked pots by the souk mouth
	var rugs := [[Color(0.6, 0.15, 0.15), Color(0.85, 0.6, 0.3), Color(0.2, 0.3, 0.55)],
			[Color(0.15, 0.3, 0.4), Color(0.85, 0.82, 0.7), Color(0.75, 0.25, 0.2)],
			[Color(0.45, 0.25, 0.1), Color(0.9, 0.7, 0.35), Color(0.2, 0.45, 0.3)]]
	for k in 3:
		var r: Array = rugs[k]
		_rug(P, Vector3(-31.6 + k * 1.75, 0.01 * k, -25.2), Vector2(1.4, 2.0), _rug_tex(r[0], r[1], r[2]), 0.05 * (k - 1))
	for k in 6:
		_jug(P, Vector3(-6.2 + (k % 3) * 0.45, 0, -4.4 - (k / 3) * 0.45), 1.0 + (k % 2) * 0.25, [Color(0.75, 0.45, 0.28), Color(0.3, 0.55, 0.6), Color(0.85, 0.75, 0.55)][k % 3])
	_solid(P, Vector3(-5.75, 0, -4.65), Vector3(1.4, 0.6, 1.0))
	PS1Materials.apply(P)


static func _teapot(parent: Node3D, pos: Vector3, s: float) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	var m := _mat(Color(0.82, 0.66, 0.32))
	_ball(n, 0.08 * s, Vector3(0, 0.07 * s, 0), m, 0.9)
	_cyl(n, 0.02 * s, 0.05 * s, 0.07 * s, Vector3(0, 0.15 * s, 0), m, 6)
	_ball(n, 0.022 * s, Vector3(0, 0.2 * s, 0), m)
	var spout := _cyl(n, 0.01 * s, 0.02 * s, 0.12 * s, Vector3(0.1 * s, 0.1 * s, 0), m, 5)
	spout.rotation.z = -0.9
	var handle := _box(n, Vector3(0.015 * s, 0.1 * s, 0.03 * s), Vector3(-0.1 * s, 0.09 * s, 0), m)
	handle.rotation.z = 0.3
	return n


# ------------------------------------------------------------------ props in paws

static func _folk_props(game: Node3D, by: Dictionary, P: Node3D) -> void:
	# tea seller: the pot high in the right paw, a glass in the left
	if by.has("tea seller"):
		var pot := Node3D.new()
		_teapot(pot, Vector3.ZERO, 1.1).rotation.z = 0.6
		IndustryIsland._hold(by["tea seller"], "pour", "arm_R", pot, Vector3(0, -0.05, 0.05), Vector3.ZERO)
		var glass := Node3D.new()
		_cyl(glass, 0.04, 0.03, 0.09, Vector3.ZERO, _mat(Color(0.75, 0.5, 0.2), null, 0.2), 6)
		IndustryIsland._hold(by["tea seller"], "pour", "arm_L", glass, Vector3(0, 0.02, 0.04), Vector3.ZERO)
	# old timer: his tea glass
	if by.has("old timer"):
		var g2 := Node3D.new()
		_cyl(g2, 0.04, 0.03, 0.09, Vector3.ZERO, _mat(Color(0.75, 0.5, 0.2), null, 0.2), 6)
		IndustryIsland._hold(by["old timer"], "sitsip", "arm_R", g2, Vector3(0, 0.02, 0.04), Vector3.ZERO)
	# lantern seller: the lantern he's polishing
	if by.has("lantern seller"):
		var ln := Node3D.new()
		_lantern(ln, Vector3(0, 0.05, 0.06), Color(0.95, 0.6, 0.25), 1.1)
		IndustryIsland._hold(by["lantern seller"], "polish", "arm_L", ln, Vector3.ZERO, Vector3.ZERO)
	# herbalist: a paper cone for the spice
	if by.has("herbalist"):
		var cone := Node3D.new()
		var c := _cyl(cone, 0.06, 0.005, 0.16, Vector3(0, 0.02, 0.05), _mat(Color(0.93, 0.88, 0.74)), 6)
		c.rotation.x = 0.2
		IndustryIsland._hold(by.herbalist, "scoop", "arm_L", cone, Vector3.ZERO, Vector3.ZERO)
	# merchant: the rug beater, and dust off the rug each time it lands
	if by.has("merchant"):
		var beater := Node3D.new()
		_box(beater, Vector3(0.03, 0.03, 0.5), Vector3(0, 0, 0.25), _mat(Color(0.55, 0.38, 0.2)))
		var loop := _cyl(beater, 0.09, 0.09, 0.02, Vector3(0, 0, 0.55), _mat(Color(0.55, 0.38, 0.2)), 6)
		loop.rotation.x = PI / 2
		IndustryIsland._hold(by.merchant, "beat", "arm_R", beater, Vector3.ZERO, Vector3(-0.4, 0, 0))
		var m: NPC = by.merchant
		var puff := _dust(P, Vector3(m.global_position.x, 1.45, -28.35))
		var beat := RugBeat.new()
		beat.npc = m
		beat.puff = puff
		m.add_child(beat)
	# waterman: a jug in both paws as he dips it
	if by.has("waterman"):
		var jug := Node3D.new()
		_jug(jug, Vector3(0, -0.15, 0.1), 0.8, Color(0.72, 0.42, 0.26))
		IndustryIsland._hold(by.waterman, "fill", "arm_R", jug, Vector3.ZERO, Vector3.ZERO)
	# drummer: a goblet drum in his lap
	if by.has("drummer"):
		var d: NPC = by.drummer
		var fwd := d.model.global_basis.z
		fwd.y = 0.0
		fwd = fwd.normalized()
		var drum := Node3D.new()
		P.add_child(drum)
		drum.global_position = d.global_position + fwd * 0.42 + Vector3(0, 0.1, 0)
		_cyl(drum, 0.17, 0.17, 0.05, Vector3(0, 0.3, 0), _mat(Color(0.93, 0.86, 0.7)), 10)
		_cyl(drum, 0.17, 0.08, 0.2, Vector3(0, 0.18, 0), _mat(Color(0.7, 0.35, 0.2)), 10)
		_cyl(drum, 0.08, 0.14, 0.12, Vector3(0, 0.03, 0), _mat(Color(0.7, 0.35, 0.2)), 10)
		_cyl(drum, 0.175, 0.175, 0.03, Vector3(0, 0.25, 0), _mat(Color(0.85, 0.7, 0.3)), 10)
		PS1Materials.apply(drum)


## Plays the dust puff on the rug at each downswing of the "beat" clip.
class RugBeat extends Node:
	var npc: NPC
	var puff: CPUParticles3D
	var _last := -1

	func _physics_process(_d: float) -> void:
		if not is_inside_tree() or npc == null:
			return
		var ap := npc.model.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap == null or ap.current_animation != "beat":
			_last = -1
			return
		var f := int(ap.current_animation_position * 4.0)   # 4 fps
		if f != _last:
			_last = f
			if f in [1, 3, 5]:
				puff.restart()


## A flock of pigeons pecking about on the square. When Joshpyn comes close they
## all flap up and circle, then settle again somewhere nearby once he's gone.
## All in _physics_process; bodies are tiny code-built birds.
class PigeonFlock extends Node3D:
	var home := Vector3.ZERO
	var game: Node3D
	var _birds: Array[Node3D] = []
	var _state: Array = []      # per bird: {at, vel, mode: "peck"/"fly", t, wings}
	var _scared := 0.0
	const N := 7

	func _ready() -> void:
		var grey := MarakkisLife._mat(Color(0.55, 0.56, 0.62))
		var dark := MarakkisLife._mat(Color(0.32, 0.34, 0.4))
		var sheen := MarakkisLife._mat(Color(0.35, 0.55, 0.5))
		var beak := MarakkisLife._mat(Color(0.85, 0.6, 0.4))
		for i in N:
			var b := Node3D.new()
			add_child(b)
			MarakkisLife._ball(b, 0.09, Vector3(0, 0.1, 0), grey, 0.85)
			MarakkisLife._ball(b, 0.055, Vector3(0, 0.2, 0.07), dark)
			MarakkisLife._ball(b, 0.035, Vector3(0, 0.15, 0.06), sheen)
			MarakkisLife._box(b, Vector3(0.02, 0.02, 0.04), Vector3(0, 0.2, 0.13), beak)
			MarakkisLife._box(b, Vector3(0.08, 0.02, 0.1), Vector3(0, 0.12, -0.11), dark)
			var wings := Node3D.new()
			wings.position = Vector3(0, 0.14, 0)
			b.add_child(wings)
			for s in [-1, 1]:
				var w := MarakkisLife._box(wings, Vector3(0.16, 0.015, 0.1), Vector3(s * 0.08, 0, 0), grey)
				w.name = "W%d" % (s + 1)
			wings.visible = false
			var at := home + Vector3(randf_range(-1.6, 1.6), 0, randf_range(-1.2, 1.2))
			b.position = at
			b.rotation.y = randf() * TAU
			_birds.append(b)
			_state.append({"at": at, "vel": Vector3.ZERO, "mode": "peck", "t": randf() * 2.0, "wings": wings, "ang": randf() * TAU})
		PS1Materials.apply(self)

	func _physics_process(delta: float) -> void:
		if not is_inside_tree() or game == null or not is_instance_valid(game.player):
			return
		var pp: Vector3 = game.player.global_position
		var near := Vector2(pp.x - home.x, pp.z - home.z).length() < 4.0
		if near:
			_scared = 6.0
		elif _scared > 0.0:
			_scared -= delta
		for i in N:
			var b := _birds[i]
			var s: Dictionary = _state[i]
			var wings: Node3D = s.wings
			if _scared > 0.0:
				# up and round in a loose circle over the square
				s.mode = "fly"
				s.ang += delta * (0.9 + i * 0.05)
				var r := 3.5 + (i % 3) * 0.8
				var target: Vector3 = home + Vector3(cos(s.ang) * r, 5.5 + (i % 4) * 0.6, sin(s.ang) * r)
				b.position = b.position.lerp(target, clampf(delta * 1.6, 0.0, 1.0))
				b.look_at(b.position + Vector3(-sin(s.ang), 0, cos(s.ang)), Vector3.UP, true)
				wings.visible = true
				wings.rotation.z = 0.0
				for w: Node3D in wings.get_children():
					var flap := sin(Time.get_ticks_msec() * 0.03 + i) * 0.9
					w.rotation.z = flap if w.position.x > 0 else -flap
			else:
				if s.mode == "fly":
					# glide back down to a spot near home
					var land: Vector3 = s.at
					b.position = b.position.move_toward(land, delta * 3.0)
					if b.position.distance_to(land) < 0.05:
						s.mode = "peck"
						wings.visible = false
					continue
				# pecking about: a little hop now and then, head dipping
				s.t -= delta
				if s.t <= 0.0:
					s.t = randf_range(0.6, 2.2)
					var hop := Vector3(randf_range(-0.35, 0.35), 0, randf_range(-0.35, 0.35))
					var to: Vector3 = (s.at + hop)
					to.x = clampf(to.x, home.x - 2.0, home.x + 2.0)
					to.z = clampf(to.z, home.z - 1.5, home.z + 1.5)
					if hop.length() > 0.05:
						b.look_at(Vector3(to.x, b.position.y, to.z), Vector3.UP, true)
					s.at = to
				b.position = b.position.move_toward(s.at, delta * 0.8)
				var peck := fmod(Time.get_ticks_msec() * 0.001 + i * 0.37, 1.3) < 0.15
				b.rotation.x = 0.45 if peck else 0.0
