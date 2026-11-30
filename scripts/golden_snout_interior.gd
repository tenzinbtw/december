class_name GoldenSnoutInterior
extends RefCounted
## Inside the Golden Snout, the pig boss's casino on the Downtown avenue (2026-11-30).
## A room of its own scene (scenes/golden_snout.tscn), built here in code like the raccoon's
## workshop: red diamond carpet, damask walls with gold pilasters, three chandeliers, a row of
## slot machines and a slot island, the roulette table in the middle, two card tables, the bar
## under the boss's portrait, a cashier's cage by the door and the roped-off VIP stage at the back.
##
## Room (Godot): x -9..9, z -24..0 (the doors are in the south wall at z 0, x -1.5..1.5), floor y 0,
## ceiling y 6. Everything is lowpoly boxes and cylinders with little pixel textures made here.

const X0 := -9.0
const X1 := 9.0
const Z0 := -24.0   # back wall (bar)
const Z1 := 0.0     # front wall (doors)
const H := 6.0
const DOOR_W := 3.0
const DOOR_H := 2.8

## Where things are (golden_snout_area.gd seats people by these)
const ROULETTE := Vector3(0, 0, -10)
const CARD_TABLES := [Vector3(5.0, 0, -7.5), Vector3(5.0, 0, -14.5)]
const SLOT_ROW_X := -8.2                 # machines against the west wall, facing east
const SLOT_ROW_Z := [-4.0, -5.4, -6.8, -8.2, -9.6, -11.0, -12.4]
const SLOT_ISLE_X := -4.2                # the island: machines facing west
const SLOT_ISLE_Z := [-5.6, -7.0, -8.4, -9.8]
const BAR_Z := -21.6                     # the bar counter's middle line (z)
const BAR_X := [-6.0, 2.0]
const STOOL_H := 0.62                    # slot / table stool tops
const BAR_STOOL_H := 0.62

const GOLD := Color("e0b840")
const GOLD_D := Color("a8842a")
const RED := Color("b8202e")
const VELVET := Color("8a1424")
const FELT := Color("1e6a3a")
const WOOD := Color("5a2a1a")

static var _mats := {}
## for golden_snout_area.gd to animate: the slot screens' materials, the roulette wheel, signs
static var reels: Array[StandardMaterial3D] = []
static var wheel: Node3D
static var blinkers: Array[StandardMaterial3D] = []


static func build(game: Node3D) -> Node3D:
	_mats.clear()
	reels.clear()
	blinkers.clear()
	var root := Node3D.new()
	root.name = "Casino"
	game.add_child(root)
	_shell(root)
	_chandeliers(root)
	_slots(root)
	_roulette(root)
	for t: Vector3 in CARD_TABLES:
		_card_table(root, t)
	_bar(root)
	_cage(root)
	_vip(root)
	_entrance(root)
	PS1Materials.apply(root)
	return root


# ------------------------------------------------------------------ the room

static func _shell(root: Node3D) -> void:
	var cx := (X0 + X1) / 2
	var cz := (Z0 + Z1) / 2
	var w := X1 - X0
	var d := Z1 - Z0
	# carpet (footsteps: rug) and the ceiling
	var floor_mi := _box(root, Vector3(w, 0.2, d), Vector3(cx, -0.1, cz), _img("carpet", _carpet_img(), Vector3(w / 2, d / 2, 1)))
	_solid(floor_mi, Vector3(w, 0.2, d), "rug")
	# (no collision on the ceiling: spawning drops everyone from above onto the carpet)
	_box(root, Vector3(w, 0.3, d), Vector3(cx, H + 0.15, cz), _img("ceiling", _ceiling_img(), Vector3(w / 3, d / 3, 1)))
	# damask walls with a gold dado band (the texture repeats every 2 m along, once up the wall)
	var wall := func(size: Vector3, pos: Vector3, along: float) -> void:
		var mi := _box(root, size, pos, _img("wall_%d" % roundi(along * 10), _wall_img(), Vector3(along / 2.0, 1, 1)))
		_solid(mi, size)
	wall.call(Vector3(0.3, H, d), Vector3(X0 - 0.15, H / 2, cz), d)
	wall.call(Vector3(0.3, H, d), Vector3(X1 + 0.15, H / 2, cz), d)
	wall.call(Vector3(w + 0.6, H, 0.3), Vector3(cx, H / 2, Z0 - 0.15), w)
	var side := (w - DOOR_W) / 2
	wall.call(Vector3(side, H, 0.3), Vector3(X0 + side / 2, H / 2, Z1 + 0.15), side)
	wall.call(Vector3(side, H, 0.3), Vector3(X1 - side / 2, H / 2, Z1 + 0.15), side)
	var lintel := _box(root, Vector3(DOOR_W, H - DOOR_H, 0.3), Vector3(0, DOOR_H + (H - DOOR_H) / 2, Z1 + 0.15), _col(Color("4a0e18")))
	_solid(lintel, lintel.mesh.size)
	# the doors from inside: dark glass with gold frames, rain-blue light behind; a green EXIT lamp
	_quad(root, Vector2(DOOR_W, DOOR_H), Vector3(0, DOOR_H / 2, Z1 + 0.05), PI, _img("doors", _doors_img()))
	var shut := StaticBody3D.new()   # the doors themselves are shut once you're in (the trigger is just inside)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(DOOR_W, DOOR_H, 0.2)
	cs.shape = bs
	shut.add_child(cs)
	shut.position = Vector3(0, DOOR_H / 2, Z1 + 0.1)
	root.add_child(shut)
	_glow_box(root, Vector3(0.7, 0.22, 0.06), Vector3(0, DOOR_H + 0.3, Z1 - 0.04), Color("40e070"))
	# gold pilasters round the walls and a gold cornice under the ceiling
	for z in range(-2, -24, -4):
		for x: float in [X0 + 0.12, X1 - 0.12]:
			_box(root, Vector3(0.24, H, 0.36), Vector3(x, H / 2, z), _col(GOLD))
	for x in range(-7, 9, 4):
		_box(root, Vector3(0.36, H, 0.24), Vector3(x, H / 2, Z0 + 0.12), _col(GOLD))
	_box(root, Vector3(w, 0.25, 0.25), Vector3(cx, H - 0.12, Z0 + 0.12), _col(GOLD))
	_box(root, Vector3(w, 0.25, 0.25), Vector3(cx, H - 0.12, Z1 - 0.12), _col(GOLD))
	_box(root, Vector3(0.25, 0.25, d), Vector3(X0 + 0.12, H - 0.12, cz), _col(GOLD))
	_box(root, Vector3(0.25, 0.25, d), Vector3(X1 - 0.12, H - 0.12, cz), _col(GOLD))


static func _chandeliers(root: Node3D) -> void:
	for z: float in [-5.0, -11.5, -18.0]:
		var p := Vector3(0, 0, z)
		_cyl(root, 0.03, 0.03, 1.2, _col(GOLD_D), 6).position = p + Vector3(0, H - 0.6, 0)
		_cyl(root, 0.9, 0.7, 0.14, _col(GOLD), 10).position = p + Vector3(0, H - 1.4, 0)
		_cyl(root, 0.55, 0.4, 0.12, _col(GOLD), 8).position = p + Vector3(0, H - 1.1, 0)
		_cyl(root, 0.05, 0.22, 0.4, _col(GOLD), 8).position = p + Vector3(0, H - 1.65, 0)
		for k in 10:   # candle bulbs round the big ring, crystals hanging under it
			var a := k * TAU / 10.0
			_glow_box(root, Vector3(0.09, 0.14, 0.09), p + Vector3(cos(a) * 0.82, H - 1.25, sin(a) * 0.82), Color("fff0b0"))
			_box(root, Vector3(0.05, 0.16, 0.05), p + Vector3(cos(a + 0.3) * 0.7, H - 1.56, sin(a + 0.3) * 0.7), _col(Color("d8f0ff")))
		for k in 6:
			var a := k * TAU / 6.0 + 0.4
			_glow_box(root, Vector3(0.08, 0.12, 0.08), p + Vector3(cos(a) * 0.5, H - 0.98, sin(a) * 0.5), Color("fff0b0"))
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.85, 0.6)
		l.light_energy = 2.2
		l.omni_range = 11.0
		l.omni_attenuation = 1.2
		l.position = p + Vector3(0, H - 1.9, 0)
		root.add_child(l)


static func _slots(root: Node3D) -> void:
	var cab_cols := [Color("b8202e"), Color("6a2a9a"), Color("1f6a9a"), Color("c88a20")]
	for k in 3:
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(_reels_img(k))
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		m.emission_enabled = true
		m.emission_texture = m.albedo_texture
		m.emission = Color.WHITE
		m.emission_energy_multiplier = 0.3
		m.uv1_scale = Vector3(1, 0.375, 1)   # shows a quarter of the reel strip; golden_snout_area.gd rolls it
		reels.append(m)
	var i := 0
	for z: float in SLOT_ROW_Z:
		_slot_machine(root, Vector3(SLOT_ROW_X, 0, z), 1.0, cab_cols[i % 4], reels[i % 3])
		i += 1
	for z: float in SLOT_ISLE_Z:
		_slot_machine(root, Vector3(SLOT_ISLE_X - 0.36, 0, z), -1.0, cab_cols[(i + 1) % 4], reels[i % 3])
		_slot_machine(root, Vector3(SLOT_ISLE_X + 0.36, 0, z), 1.0, cab_cols[i % 4], reels[(i + 1) % 3])
		i += 1
	# the island's gold cap and the glowing JACKPOT bar over it
	var zc: float = (SLOT_ISLE_Z[0] + SLOT_ISLE_Z[-1]) / 2
	var zl: float = absf(SLOT_ISLE_Z[-1] - SLOT_ISLE_Z[0]) + 1.4
	_box(root, Vector3(1.6, 0.12, zl), Vector3(SLOT_ISLE_X, 2.02, zc), _col(GOLD))
	var jp := StandardMaterial3D.new()
	jp.albedo_texture = ImageTexture.create_from_image(_jackpot_img())
	jp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	jp.emission_enabled = true
	jp.emission_texture = jp.albedo_texture
	jp.emission = Color.WHITE
	jp.emission_energy_multiplier = 0.6
	blinkers.append(jp)
	for s: float in [-1.0, 1.0]:
		_quad(root, Vector2(zl * 0.8, 0.5), Vector3(SLOT_ISLE_X + s * 0.07, 2.45, zc), s * PI / 2, jp)
	_box(root, Vector3(0.12, 0.6, zl * 0.82), Vector3(SLOT_ISLE_X, 2.42, zc), _col(Color("2a0a14")))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.45, 0.75)
	l.light_energy = 1.2
	l.omni_range = 5.0
	l.position = Vector3(-6.2, 2.2, -8.0)
	root.add_child(l)


## One slot machine with its stool; dir +1 faces east (+X), -1 faces west.
static func _slot_machine(root: Node3D, at: Vector3, dir: float, cab: Color, reel: StandardMaterial3D) -> void:
	var cabm := _col(cab)
	var body := _box(root, Vector3(0.7, 1.15, 0.9), at + Vector3(0, 0.575, 0), cabm)
	_solid(body, body.mesh.size)
	_box(root, Vector3(0.5, 0.65, 0.84), at + Vector3(-dir * 0.1, 1.48, 0), cabm)               # the top box
	_box(root, Vector3(0.12, 0.08, 0.86), at + Vector3(dir * 0.32, 1.12, 0), _col(GOLD))          # ledge
	_quad(root, Vector2(0.66, 0.4), at + Vector3(dir * 0.18, 1.45, 0), dir * PI / 2, reel)       # the reels
	_box(root, Vector3(0.04, 0.5, 0.74), at + Vector3(dir * 0.14, 1.45, 0), _col(GOLD))           # screen frame
	var key := "slot_top_" + cab.to_html()
	if not _mats.has(key):
		var tm := StandardMaterial3D.new()
		tm.albedo_color = cab.lightened(0.3)
		tm.emission_enabled = true
		tm.emission = cab.lightened(0.2)
		tm.emission_energy_multiplier = 0.7
		_mats[key] = tm
	var top := _box(root, Vector3(0.44, 0.2, 0.84), at + Vector3(-dir * 0.1, 1.9, 0), _mats[key])
	top.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for k in 3:   # buttons on the ledge
		_glow_box(root, Vector3(0.05, 0.03, 0.08), at + Vector3(dir * 0.34, 1.17, -0.22 + k * 0.22), [Color("ff4040"), Color("f0d040"), Color("40e070")][k])
	# the lever on the machine's right-hand side (facing out), knob on top
	var side := -0.48 * dir   # right of a machine facing +X is -Z... and +Z facing -X
	_cyl(root, 0.03, 0.03, 0.55, _col(Color("c8ccd0")), 6).position = at + Vector3(dir * 0.1, 1.35, side)
	_box(root, Vector3(0.08, 0.12, 0.06), at + Vector3(dir * 0.1, 1.08, side + dir * 0.02), _col(Color("c8ccd0")))
	var knob := _cyl(root, 0.07, 0.07, 0.12, _col(Color("e02030")), 8)
	knob.position = at + Vector3(dir * 0.1, 1.66, side)
	# stool in front of it
	_stool(root, at + Vector3(dir * 1.0, 0, 0), STOOL_H)


static func _stool(root: Node3D, at: Vector3, h: float) -> void:
	_cyl(root, 0.2, 0.2, 0.08, _col(VELVET), 8).position = at + Vector3(0, h - 0.04, 0)
	_cyl(root, 0.035, 0.035, h - 0.08, _col(GOLD_D), 6).position = at + Vector3(0, (h - 0.08) / 2, 0)
	_cyl(root, 0.18, 0.18, 0.03, _col(GOLD_D), 8).position = at + Vector3(0, 0.015, 0)
	var sb := _box(root, Vector3(0.4, h, 0.4), at + Vector3(0, h / 2, 0), null)
	sb.name = "Stool"


static func _roulette(root: Node3D) -> void:
	var c := ROULETTE
	var top := _box(root, Vector3(3.4, 0.08, 1.7), c + Vector3(0, 0.86, 0), _img("roulette_felt", _roulette_img()))
	_box(root, Vector3(3.6, 0.1, 1.9), c + Vector3(0, 0.79, 0), _col(WOOD))          # padded rim
	_box(root, Vector3(3.2, 0.74, 1.5), c + Vector3(0, 0.37, 0), _col(Color("2a0e0a")), true)
	_box(root, Vector3(3.62, 0.06, 1.92), c + Vector3(0, 0.9, 0), null)
	top.position.y = 0.88
	# the wheel at the east end: a bowl, the spinning numbered wheel, a gold turret
	var bowl := _cyl(root, 0.62, 0.55, 0.16, _col(WOOD), 12)
	bowl.position = c + Vector3(1.15, 0.96, 0)
	wheel = Node3D.new()
	wheel.position = c + Vector3(1.15, 1.05, 0)
	root.add_child(wheel)
	var disc := _cyl(wheel, 0.5, 0.5, 0.03, _img("wheel", _wheel_img()), 16)
	disc.position = Vector3.ZERO
	var turret := _cyl(wheel, 0.03, 0.09, 0.14, _col(GOLD), 6)
	turret.position = Vector3(0, 0.08, 0)
	for k in 4:
		var arm := _box(wheel, Vector3(0.24, 0.025, 0.025), Vector3(cos(k * PI / 2) * 0.1, 0.12, sin(k * PI / 2) * 0.1), _col(GOLD))
		arm.rotation.y = -k * PI / 2
	# chip stacks on the betting layout
	var chip_cols := [Color("d8283c"), Color("2a2a2a"), Color("f4f0e8"), Color("2a70c8"), GOLD]
	var spots := [Vector3(-1.2, 0, 0.3), Vector3(-0.6, 0, -0.35), Vector3(-0.1, 0, 0.4), Vector3(0.3, 0, -0.1), Vector3(-0.9, 0, -0.1)]
	for k in spots.size():
		var st := _cyl(root, 0.06, 0.06, 0.04 + 0.03 * (k % 3), _img("chips_%d" % k, _chip_img(chip_cols[k])), 8)
		st.position = c + spots[k] + Vector3(0, 0.94 + st.mesh.height / 2 - 0.02, 0)


static func _card_table(root: Node3D, c: Vector3) -> void:
	_cyl(root, 1.1, 1.1, 0.06, _col(FELT), 14).position = c + Vector3(0, 0.84, 0)
	_cyl(root, 0.62, 0.62, 0.062, _col(Color("2a7a48")), 14).position = c + Vector3(0, 0.84, 0)
	_cyl(root, 1.2, 1.2, 0.1, _col(WOOD), 14).position = c + Vector3(0, 0.79, 0)
	_cyl(root, 0.25, 0.5, 0.74, _col(Color("2a0e0a")), 8).position = c + Vector3(0, 0.37, 0)
	_box(root, Vector3(1.7, 0.9, 1.7), c + Vector3(0, 0.45, 0), null)
	# the shoe and chip tray on the dealer's (east) side, cards dealt to each seat
	_box(root, Vector3(0.3, 0.1, 0.5), c + Vector3(0.75, 0.92, 0), _col(Color("2a2a2e")))
	_box(root, Vector3(0.2, 0.12, 0.16), c + Vector3(0.72, 0.93, 0.45), _col(Color("1a1a1e")))
	for a: float in [-0.6, 0.0, 0.6]:
		var p := c + Vector3(-cos(a) * 0.65, 0.875, sin(a) * 0.65)
		for k in 2:
			var card := _box(root, Vector3(0.09, 0.01, 0.13), p + Vector3(0, 0.005 * k, k * 0.05), _img("card", _card_img()))
			card.rotation.y = a + k * 0.2
		_stool(root, c + Vector3(-cos(a) * 1.5, 0, sin(a) * 1.5), STOOL_H)


static func _bar(root: Node3D) -> void:
	var x0: float = BAR_X[0]
	var x1: float = BAR_X[1]
	var cx := (x0 + x1) / 2
	var w := x1 - x0
	# the counter: wood front with gold trim, a marble-ish top
	_box(root, Vector3(w, 0.86, 0.7), Vector3(cx, 0.43, BAR_Z), _img("bar_front", _bar_front_img(), Vector3(w / 1.0, 1, 1)), true)
	_box(root, Vector3(w + 0.2, 0.08, 0.9), Vector3(cx, 0.9, BAR_Z), _col(Color("2a1a1e")))
	_box(root, Vector3(w + 0.22, 0.05, 0.05), Vector3(cx, 0.15, BAR_Z + 0.37), _col(GOLD))   # foot rail
	# glasses and bottles on top, a shaker
	for k in 4:
		_box(root, Vector3(0.07, 0.1, 0.07), Vector3(x0 + 1.0 + k * 1.7, 0.99, BAR_Z + 0.1), _col(Color("d8e8f0")))
	# the back bar: shelves of glowing bottles against a smoky mirror, the boss's portrait above
	_quad(root, Vector2(w - 0.4, 1.6), Vector3(cx, 1.9, Z0 + 0.02), 0.0, _img("mirror", _mirror_img()))
	_box(root, Vector3(w, 0.9, 0.45), Vector3(cx, 0.45, Z0 + 0.23), _col(WOOD), true)
	# the bartender's duckboard behind the counter, so he's seen over it
	_box(root, Vector3(w, 0.25, 1.5), Vector3(cx, 0.125, (Z0 + 0.45 + BAR_Z - 0.35) / 2), _col(Color("3a2014")), true)
	var bottle_cols := [Color("3aa060"), Color("c88a20"), Color("a8303a"), Color("6aa0d8"), Color("e8c048"), Color("8a4ac8")]
	for row in 2:
		var y := 1.35 + row * 0.6
		_box(root, Vector3(w - 0.4, 0.04, 0.3), Vector3(cx, y - 0.02, Z0 + 0.15), _col(GOLD_D))
		for k in 16:
			var bh := 0.3 + 0.04 * ((k + row) % 3)
			_glow_box(root, Vector3(0.1, bh, 0.1), Vector3(x0 + 0.5 + k * (w - 1.0) / 15.0, y + bh / 2, Z0 + 0.15), bottle_cols[(k * 7 + row * 3) % 6].darkened(0.3))
	_quad(root, Vector2(2.8, 2.0), Vector3(cx, 4.3, Z0 + 0.03), 0.0, _img("portrait", _portrait_img()))
	_box(root, Vector3(3.1, 2.3, 0.06), Vector3(cx, 4.3, Z0 + 0.0), _col(GOLD))
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.7, 0.45)
	l.light_energy = 1.0
	l.omni_range = 6.0
	l.position = Vector3(cx, 2.6, BAR_Z - 0.6)
	root.add_child(l)
	# bar stools along the front
	for k in 5:
		_stool(root, Vector3(x0 + 0.8 + k * 1.6, 0, BAR_Z + 0.95), BAR_STOOL_H)


## The cashier's cage by the doors (south-east corner): counter, gold bars, a CHIPS lamp.
static func _cage(root: Node3D) -> void:
	var z0 := -1.0
	var z1 := -4.6
	var x := 6.6
	_box(root, Vector3(0.6, 1.1, z0 - z1), Vector3(x, 0.55, (z0 + z1) / 2), _img("bar_front", _bar_front_img(), Vector3(3, 1, 1)), true)
	_box(root, Vector3(0.7, 0.06, z0 - z1 + 0.1), Vector3(x, 1.13, (z0 + z1) / 2), _col(Color("2a1a1e")))
	var z := z1 + 0.15
	while z < z0:
		_cyl(root, 0.02, 0.02, 1.7, _col(GOLD), 4).position = Vector3(x, 2.0, z)
		z += 0.22
	_box(root, Vector3(0.1, 0.1, z0 - z1), Vector3(x, 2.85, (z0 + z1) / 2), _col(GOLD))
	_box(root, Vector3(X1 - x, 0.1, z0 - z1), Vector3((x + X1) / 2, 2.9, (z0 + z1) / 2), _col(Color("2a0a14")))
	_box(root, Vector3(X1 - x, 2.9, 0.12), Vector3((x + X1) / 2, 1.45, z1), _img("wall_cage", _wall_img(), Vector3(1, 1, 1)), true)
	var sign_m := _img("chips_sign", _chips_sign_img())
	sign_m.emission_enabled = true
	sign_m.emission_texture = sign_m.albedo_texture
	sign_m.emission = Color.WHITE
	sign_m.emission_energy_multiplier = 0.7
	_quad(root, Vector2(1.6, 0.4), Vector3(x - 0.06, 3.2, (z0 + z1) / 2), -PI / 2, sign_m)
	# stacks of chips and a cash drawer inside
	for k in 4:
		var st := _cyl(root, 0.07, 0.07, 0.12, _img("chips_%d" % k, _chip_img([Color("d8283c"), Color("2a2a2a"), GOLD, Color("2a70c8")][k])), 8)
		st.position = Vector3(x + 0.1, 1.22, -1.6 - k * 0.35)


## The roped-off VIP stage at the back (north-east): a gold pig statue and the boss's door.
static func _vip(root: Node3D) -> void:
	var x0 := 4.2
	var z0 := -18.6
	var st := _box(root, Vector3(X1 - x0, 0.35, z0 - Z0), Vector3((x0 + X1) / 2, 0.175, (z0 + Z0) / 2), _img("carpet_vip", _carpet_img(true), Vector3(2.4, 2.6, 1)))
	_solid(st, st.mesh.size, "rug")
	_box(root, Vector3(X1 - x0, 0.06, 0.06), Vector3((x0 + X1) / 2, 0.37, z0), _col(GOLD))
	# velvet rope on gold posts across the front and down the side (an invisible wall: VIPs only)
	var posts := [Vector3(x0 + 0.1, 0, z0 + 0.4), Vector3(6.6, 0, z0 + 0.4), Vector3(X1 - 0.3, 0, z0 + 0.4)]
	for p: Vector3 in posts:
		_cyl(root, 0.05, 0.07, 0.95, _col(GOLD), 6).position = p + Vector3(0, 0.475, 0)
		_cyl(root, 0.08, 0.08, 0.08, _col(GOLD), 6).position = p + Vector3(0, 0.98, 0)
	for k in posts.size() - 1:
		var a: Vector3 = posts[k]
		var b: Vector3 = posts[k + 1]
		var r := _cyl(root, 0.035, 0.035, a.distance_to(b), _col(VELVET), 6)
		r.position = (a + b) / 2 + Vector3(0, 0.78, 0)
		r.rotation.z = PI / 2
	var wall := _box(root, Vector3(X1 - x0, 2.0, 0.2), Vector3((x0 + X1) / 2, 1.0, z0 + 0.4), null)
	wall.name = "VipRope"
	var wall2 := _box(root, Vector3(0.2, 2.0, z0 - Z0), Vector3(x0 - 0.1, 1.0, (z0 + Z0) / 2), null)
	wall2.name = "VipSide"
	_glow_box(root, Vector3(0.6, 0.2, 0.04), Vector3(6.6, 1.3, z0 + 0.42), Color("ff70c0"))   # little VIP plaque
	# the boss's door in the back wall, gold, shut; a pink VIP lamp over it
	_quad(root, Vector2(1.6, 2.6), Vector3(6.6, 0.35 + 1.3, Z0 + 0.03), 0.0, _img("vip_door", _vip_door_img()))
	_box(root, Vector3(1.9, 0.2, 0.12), Vector3(6.6, 3.1, Z0 + 0.06), _col(GOLD))
	var sign_m := _img("vip_sign", _vip_sign_img())
	sign_m.emission_enabled = true
	sign_m.emission_texture = sign_m.albedo_texture
	sign_m.emission = Color.WHITE
	sign_m.emission_energy_multiplier = 0.8
	blinkers.append(sign_m)
	_quad(root, Vector2(1.2, 0.45), Vector3(6.6, 3.55, Z0 + 0.04), 0.0, sign_m)
	# a big gold pig on a plinth (like the ones outside)
	var p := Vector3(5.0, 0.35, -21.6)
	_box(root, Vector3(0.9, 0.6, 0.9), p + Vector3(0, 0.3, 0), _col(Color("2a0a14")), true)
	var g := _col(GOLD)
	var body := _sphere(root, 0.55, g)
	body.position = p + Vector3(0, 1.3, 0)
	body.scale = Vector3(0.95, 0.85, 1.3)
	var head := _sphere(root, 0.38, g)
	head.position = p + Vector3(0, 1.58, 0.62)
	var snout := _cyl(root, 0.15, 0.15, 0.18, g, 8)
	snout.position = p + Vector3(0, 1.52, 0.98)
	snout.rotation.x = PI / 2
	for s: float in [-0.2, 0.2]:
		var ear := _cyl(root, 0.0, 0.1, 0.24, g, 4)
		ear.position = p + Vector3(s, 1.92, 0.55)
		_cyl(root, 0.1, 0.1, 0.4, g, 6).position = p + Vector3(s * 1.6, 0.8, -0.35)
		_cyl(root, 0.1, 0.1, 0.4, g, 6).position = p + Vector3(s * 1.6, 0.8, 0.35)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.5, 0.8)
	l.light_energy = 1.2
	l.omni_range = 5.5
	l.position = Vector3(6.4, 3.0, -20.5)
	root.add_child(l)


static func _entrance(root: Node3D) -> void:
	# velvet ropes making a lane in from the doors, potted palms either side
	for s: float in [-1.0, 1.0]:
		var a := Vector3(s * 1.7, 0, -0.5)
		var b := Vector3(s * 1.7, 0, -2.8)
		for p: Vector3 in [a, b]:
			_cyl(root, 0.05, 0.07, 0.95, _col(GOLD), 6).position = p + Vector3(0, 0.475, 0)
			_cyl(root, 0.08, 0.08, 0.08, _col(GOLD), 6).position = p + Vector3(0, 0.98, 0)
		var r := _cyl(root, 0.035, 0.035, a.distance_to(b), _col(VELVET), 6)
		r.position = (a + b) / 2 + Vector3(0, 0.78, 0)
		r.rotation.x = PI / 2
		var pot := Vector3(s * 2.6, 0, -0.6)
		_cyl(root, 0.32, 0.24, 0.6, _col(GOLD_D), 8).position = pot + Vector3(0, 0.3, 0)
		_cyl(root, 0.05, 0.06, 1.0, _col(Color("6a4a2a")), 5).position = pot + Vector3(0, 1.0, 0)
		for k in 5:
			var leaf := _box(root, Vector3(0.14, 0.03, 0.8), pot + Vector3(0, 1.5, 0), _col(Color("2a7a3a") if k % 2 else Color("3a9a4a")))
			leaf.rotation = Vector3(-0.5, k * TAU / 5.0, 0)
			leaf.position += Vector3(sin(k * TAU / 5.0), 0, cos(k * TAU / 5.0)) * 0.35
		_box(root, Vector3(0.6, 1.6, 0.6), pot + Vector3(0, 0.8, 0), null)
	# a red carpet runner from the doors to the floor
	_box(root, Vector3(2.4, 0.02, 3.6), Vector3(0, 0.01, -1.8), _col(Color("c8283a")))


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


static func _solid(mi: Node3D, size: Vector3, surface := "wood") -> void:
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	sb.add_child(cs)
	mi.add_child(sb)
	sb.set_meta(Surfaces.META, surface)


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


static func _sphere(parent: Node3D, r: float, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2
	sm.radial_segments = 10
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = m
	parent.add_child(mi)
	return mi


## An upright card; yaw 0 faces +Z (into the room from the back wall).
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
	var key := "glow_" + c.to_html()
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 2.0
		_mats[key] = m
	var mi := _box(parent, size, pos, _mats[key])
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _col(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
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


# ------------------------------------------------------------------ pictures (little pixel textures)

static func _canvas(w: int, h: int, c: Color) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(c)
	return img


static func _fill(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	for x in range(maxi(x0, 0), mini(x1, img.get_width() - 1) + 1):
		for y in range(maxi(y0, 0), mini(y1, img.get_height() - 1) + 1):
			img.set_pixel(x, y, c)


## The boss's red diamond, w = half width in pixels.
static func _diamond(img: Image, cx: int, cy: int, w: int, c: Color) -> void:
	for dy in range(-w, w + 1):
		var r := w - absi(dy)
		_fill(img, cx - r, cy + dy, cx + r, cy + dy, c)


## Checkerboard dither between two colours over a box (the PS1-ish shading in the textures).
static func _dither(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	for x in range(x0, x1 + 1):
		for y in range(y0, y1 + 1):
			if (x + y) % 2 == 0:
				img.set_pixel(x, y, c)


static func _carpet_img(vip := false) -> Image:
	var base := Color("6a0e1c") if not vip else Color("2a0a3a")
	var img := _canvas(16, 16, base)
	_dither(img, 0, 0, 15, 15, base.darkened(0.15))
	_diamond(img, 8, 8, 5, Color("8a1424") if not vip else Color("4a1460"))
	_diamond(img, 8, 8, 3, GOLD_D)
	_diamond(img, 8, 8, 1, GOLD)
	for p in [[0, 0], [15, 0], [0, 15], [15, 15], [1, 0], [0, 1], [14, 15], [15, 14], [14, 0], [15, 1], [0, 14], [1, 15]]:
		img.set_pixel(p[0], p[1], GOLD_D)
	return img


static func _ceiling_img() -> Image:
	var img := _canvas(16, 16, Color("2a0a14"))
	_fill(img, 0, 0, 15, 0, GOLD_D)
	_fill(img, 0, 0, 0, 15, GOLD_D)
	_dither(img, 3, 3, 12, 12, Color("3a0e1c"))
	return img


static func _wall_img() -> Image:
	var img := _canvas(16, 48, Color("5a0e1c"))
	# damask: little gold-ish fleurs in a diamond lattice
	for y in range(0, 34, 8):
		for x in range(((y / 8) % 2) * 4, 16, 8):
			_diamond(img, x, y + 2, 2, Color("7a1828"))
			img.set_pixel(x, y + 2, Color("9a6a2a"))
	_fill(img, 0, 34, 15, 35, GOLD)          # dado rail
	_fill(img, 0, 36, 15, 47, Color("3a0810"))   # dark panelling below
	for x in [0, 8]:
		_fill(img, x, 37, x, 46, Color("2a060c"))
	_fill(img, 0, 47, 15, 47, GOLD_D)
	return img


static func _doors_img() -> Image:
	var img := _canvas(30, 28, GOLD)
	for half in 2:
		var x0 := 2 + half * 14
		_fill(img, x0, 2, x0 + 11, 25, Color("1a2030"))
		_dither(img, x0, 2, x0 + 11, 12, Color("2a3a5a"))   # rain-blue street light through the glass
		_diamond(img, x0 + 6, 18, 3, Color("d8283c"))
	_fill(img, 14, 10, 15, 14, Color("fff0a0"))   # handles
	return img


static func _reels_img(seed: int) -> Image:
	# a vertical strip of 8 symbols; the material shows 3 rows of it (uv1_scale.y) and rolls it
	var img := _canvas(24, 64, Color("f4f0e8"))
	var syms := ["diamond", "bell", "seven", "cherry", "snout", "bar", "diamond", "star"]
	for col in 3:
		for k in 8:
			var s: String = syms[(k + col * 3 + seed * 2) % 8]
			var cx := 4 + col * 8
			var cy := 4 + k * 8
			match s:
				"diamond": _diamond(img, cx, cy, 2, Color("d8283c"))
				"bell": _fill(img, cx - 2, cy - 1, cx + 1, cy + 2, GOLD); _fill(img, cx - 1, cy - 2, cx, cy - 2, GOLD)
				"seven": _fill(img, cx - 2, cy - 2, cx + 1, cy - 2, Color("d8283c")); _fill(img, cx + 1, cy - 1, cx + 1, cy - 1, Color("d8283c")); _fill(img, cx, cy, cx, cy + 2, Color("d8283c"))
				"cherry": img.set_pixel(cx - 1, cy + 1, Color("c82030")); img.set_pixel(cx + 1, cy + 1, Color("c82030")); img.set_pixel(cx, cy - 1, Color("3a8a3a")); img.set_pixel(cx, cy - 2, Color("3a8a3a"))
				"snout": _fill(img, cx - 2, cy - 1, cx + 1, cy + 1, Color("f09cb2")); img.set_pixel(cx - 1, cy, Color("9a4060")); img.set_pixel(cx, cy, Color("9a4060"))
				"bar": _fill(img, cx - 2, cy - 1, cx + 1, cy + 1, Color("2a2a2a")); _fill(img, cx - 1, cy, cx, cy, Color("f4f0e8"))
				"star": _diamond(img, cx, cy, 1, GOLD); img.set_pixel(cx, cy - 2, GOLD); img.set_pixel(cx, cy + 2, GOLD)
	for x in [7, 15]:
		_fill(img, x, 0, x, 63, Color("8a8a90"))
	return img


static func _jackpot_img() -> Image:
	# chaser lights round a red panel with a gold diamond row (no words: reads at any size)
	var img := _canvas(32, 8, Color("8a1424"))
	for x in range(0, 32, 2):
		img.set_pixel(x, 0, Color("fff0a0")); img.set_pixel(x + 1 if x + 1 < 32 else x, 7, Color("fff0a0"))
	for k in 5:
		_diamond(img, 4 + k * 6, 4, 2, GOLD)
	return img


static func _roulette_img() -> Image:
	var img := _canvas(32, 16, FELT)
	_dither(img, 0, 0, 31, 15, Color("1a5a32"))
	# the number grid: 3 rows of red/black boxes, a green zero, outside bets along the bottom
	_fill(img, 1, 2, 2, 11, Color("3aa060"))
	for col in 8:
		for row in 3:
			var x := 4 + col * 3
			var y := 2 + row * 3
			_fill(img, x, y, x + 1, y + 1, Color("c82030") if (col + row) % 2 == 0 else Color("1a1a1a"))
	_fill(img, 4, 12, 27, 13, Color("e8e4d8"))
	for x in range(4, 28, 6):
		img.set_pixel(x, 12, FELT)
	return img


static func _wheel_img() -> Image:
	var img := _canvas(32, 32, Color("1a1a1a"))
	for x in 32:
		for y in 32:
			var d := Vector2(x - 15.5, y - 15.5)
			var a := atan2(d.y, d.x)
			var seg := int(floor((a + PI) / TAU * 18.0))
			if d.length() < 6:
				img.set_pixel(x, y, Color("6a3a1a"))
			elif d.length() < 15:
				img.set_pixel(x, y, Color("3aa060") if seg == 0 else (Color("c82030") if seg % 2 else Color("1a1a1a")))
			else:
				img.set_pixel(x, y, GOLD_D)
	return img


static func _chip_img(c: Color) -> Image:
	var img := _canvas(8, 8, c)
	for x in range(0, 8, 2):
		img.set_pixel(x, 3, Color("f4f0e8")); img.set_pixel(x, 4, Color("f4f0e8"))
	return img


static func _cardfelt_img() -> Image:
	var img := _canvas(16, 16, FELT)
	_dither(img, 0, 0, 15, 15, Color("1a5a32"))
	for x in 16:
		for y in 16:
			var d := Vector2(x - 7.5, y - 7.5).length()
			if d > 7.0:
				img.set_pixel(x, y, Color("14482a"))
			elif absf(d - 4.5) < 0.6:
				img.set_pixel(x, y, Color("e8c048"))
	return img


static func _card_img() -> Image:
	var img := _canvas(4, 6, Color("f4f0e8"))
	img.set_pixel(1, 1, Color("d8283c")); img.set_pixel(2, 4, Color("1a1a1a"))
	return img


static func _bar_front_img() -> Image:
	var img := _canvas(16, 16, WOOD)
	_dither(img, 0, 0, 15, 15, Color("4a2014"))
	_fill(img, 0, 0, 15, 1, GOLD)
	_fill(img, 0, 14, 15, 15, GOLD_D)
	_fill(img, 2, 4, 13, 11, Color("6a3020"))
	_diamond(img, 8, 8, 2, Color("b8202e"))
	return img


static func _mirror_img() -> Image:
	var img := _canvas(32, 12, Color("3a3040"))
	for x in 32:
		for y in 12:
			if (x - y * 2) % 11 == 0 or (x - y * 2) % 11 == 1:
				img.set_pixel(x, y, Color("5a5068"))
	return img


## The boss in a gold frame: a pink pig in her red dress, gold cat-eye shades and pearls of gold.
static func _portrait_img() -> Image:
	var img := _canvas(28, 20, Color("2a0a14"))
	_dither(img, 0, 0, 27, 19, Color("3a0e1c"))
	var pink := Color("f09cb2")
	for x in 28:
		for y in 20:
			if Vector2((x - 14) * 0.85, y - 8).length() < 6.2:
				img.set_pixel(x, y, pink)   # head
			if y >= 14 and absf(x - 14) < 3 + (y - 14) * 1.4:
				img.set_pixel(x, y, Color("c81e2e"))   # red dress
	_fill(img, 12, 14, 16, 15, pink)             # bare shoulders/neck into the V
	img.set_pixel(14, 16, pink)
	for p in [[8, 2], [9, 3], [19, 2], [18, 3]]:
		img.set_pixel(p[0], p[1], pink)           # ears
	_fill(img, 9, 6, 12, 7, GOLD); _fill(img, 16, 6, 19, 7, GOLD); _fill(img, 13, 6, 15, 6, GOLD)   # shades
	_fill(img, 10, 7, 11, 7, Color("2a1a2a")); _fill(img, 17, 7, 18, 7, Color("2a1a2a"))
	_fill(img, 12, 9, 16, 11, Color("f8bccb"))   # snout
	img.set_pixel(13, 10, Color("9a4060")); img.set_pixel(15, 10, Color("9a4060"))
	img.set_pixel(13, 12, Color("c83a5a")); img.set_pixel(14, 12, Color("c83a5a")); img.set_pixel(15, 12, Color("c83a5a"))
	for x in range(11, 18, 2):
		img.set_pixel(x, 14, GOLD)                # gold chain
	img.set_pixel(8, 9, GOLD); img.set_pixel(20, 9, GOLD)   # earrings
	return img


static func _chips_sign_img() -> Image:
	# CASHIER lamp: three chip stacks and a gold coin, glowing (no lettering)
	var img := _canvas(16, 4, Color("1a0a14"))
	for k in 3:
		_fill(img, 2 + k * 3, 1, 3 + k * 3, 2, [Color("d8283c"), Color("f4f0e8"), Color("2a70c8")][k])
	_diamond(img, 13, 2, 1, GOLD)
	return img


static func _vip_door_img() -> Image:
	var img := _canvas(16, 26, GOLD)
	_fill(img, 1, 1, 14, 24, Color("c89a30"))
	_fill(img, 3, 3, 12, 11, GOLD); _fill(img, 3, 14, 12, 22, GOLD)
	_diamond(img, 8, 7, 2, Color("d8283c"))
	_fill(img, 12, 13, 13, 14, Color("fff0a0"))
	return img


static func _vip_sign_img() -> Image:
	# "VIP" in chunky pink pixels
	var img := _canvas(15, 6, Color("1a0a14"))
	var p := Color("ff70c0")
	for y in 4:
		img.set_pixel(1 + y / 2, 1 + y, p); img.set_pixel(5 - y / 2, 1 + y, p)   # V
	_fill(img, 7, 1, 7, 4, p)                                                      # I
	_fill(img, 9, 1, 9, 4, p); _fill(img, 10, 1, 11, 1, p); _fill(img, 11, 2, 11, 2, p); _fill(img, 10, 3, 11, 3, p)   # P
	return img
