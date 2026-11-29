extends Game
## Mount Muji, area 1 (old working name Snow Peak): a snowy mountainside above Bangboo City.
## Up the trail from the valley (south), past the shrine terrace, up the long stone stair under a
## tunnel of red torii to the high shelf: the mountain lodge where the two leaders live
## (Markers/LeaderSpot_SnowLeopard and LeaderSpot_Panther by its door), a steaming hot spring and
## a lookout over the valley. The back trail north leads down to Kart Park. Snow falls the whole time.
## The model comes from environments/source/mount_muji_1.py (col_* = collision, inv_* = hidden
## collision (spring rim, lookout railing), deco_* = looks only, far_* = backdrop).

@onready var mountain: Node3D = $Mountain
@onready var snow: CPUParticles3D = $Snowfall

const STEPS := {"snow": "snow", "snow_path": "snow", "snow_cap": "snow", "stone_step": "rock", "stone": "rock",
		"rock": "rock", "rock_bare": "rock", "planks": "wood", "wood": "wood", "wood_dark": "wood",
		"lacquer_red": "wood", "machiya": "wood", "engawa": "wood", "lookout_deck": "wood", "ramp_hidden": "rock"}
const SWAY := {"noren": [0.03, 1.0], "noren_b": [0.03, 1.0], "shimenawa": [0.03, 1.0]}
## Walkable ground, Blender (x0, y0, w, h) = PLAY in the build script.
const PLAY := Rect2(-64, -100, 128, 200)
const PUFF := preload("res://assets/env/rust-yards-1/smoke_puff.png")
const PUFF_SHADER := preload("res://shaders/smoke_puff.gdshader")

## Townsfolk (see AreaNPCs). Names are placeholders: Tenzin names them in dialogue/mount_muji.txt
## and here (the name plate = the speaker name in the dialogue file).
const TOWNSFOLK := [
	{"id": "stoat", "name": "Sled Kid", "x": -10.0, "z": 85.0, "look": [-5.8, 93.0], "anim": "idle"},
	{"id": "yak", "name": "Mountain Porter", "x": 5.0, "z": 70.0, "look": [0.0, 80.0], "anim": "idle"},
	{"id": "arctic-hare", "name": "Shrine Keeper", "x": 3.5, "z": 44.0, "look": [0.0, 40.0], "anim": "sweep"},
	{"id": "snowy-owl", "name": "Mountain Monk", "x": 7.0, "z": 37.0, "look": [4.0, 38.0], "anim": "bow"},
	{"id": "snow-macaque", "name": "Onsen Granny", "x": 7.0, "z": -40.0, "look": [12.0, -44.0], "anim": "idle"},
	{"id": "mountain-goat", "name": "Climber", "x": -45.0, "z": -28.0, "look": [-60.0, -28.0], "anim": "idle"},
]


func _area_setup() -> void:
	if GameState.next_spawn == "":
		GameState.next_spawn = "from_bangboo"   # run on its own (F6): start at the trailhead
	# clear, cold late afternoon: low sun from the south-west
	$Sun.basis = Basis.looking_at(Vector3(0.55, -0.45, -0.7).normalized())
	AreaUtil.setup_model(mountain, STEPS, {}, SWAY)
	AreaUtil.add_lamps(self, mountain, Color(1.0, 0.78, 0.5), 1.4, 6.0)
	for n: Node3D in mountain.find_children("steam_*", "Node3D", true, false):
		_add_steam(n.global_position, String(n.name) == "steam_chimney")
	$BangbooExit.body_entered.connect(_on_exit.bind("res://scenes/bangboo_city_1.tscn", "from_muji", "Bangboo City"))
	$KartExit.body_entered.connect(_on_exit.bind("res://scenes/kart_park_1.tscn", "from_muji", "Kart Park"))
	# the sides of the valley climb steeply: walls tall enough for the high shelf
	AreaUtil.edge_walls(self, PLAY, 80.0, 20.0)


func _area_after_ground() -> void:
	AreaNPCs.spawn(self, TOWNSFOLK)


func _area_ambience() -> void:
	Sound.ambience("res://assets/audio/ambience/wind_loop.ogg", -8.0)


func _area_process(_delta: float) -> void:
	snow.global_position = player.global_position + Vector3(0, 6.0, 0)
	# safety net: if Joshpyn ever slips under the slope, put him back at the trailhead
	if player.global_position.y < -8.0 and not busy:
		player.global_position = $Spawns/from_bangboo.global_position + Vector3.UP * 0.5
		player.velocity = Vector3.ZERO


func _start() -> void:
	fade.color.a = 0.0
	player.frozen = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--area-capture="):
			add_child(load("res://scripts/area_capture.gd").new())


func _on_exit(body: Node3D, scene: String, spawn: String, title: String) -> void:
	if body != player or busy:
		return
	player.frozen = true
	GameState.change_area(scene, spawn, title)


## Hot-spring steam (and smoke from the lodge chimney): slow dithered puffs.
func _add_steam(at: Vector3, chimney: bool) -> void:
	var p := CPUParticles3D.new()
	p.amount = 8 if chimney else 12
	p.lifetime = 4.0
	p.preprocess = 4.0
	p.local_coords = false
	var q := QuadMesh.new()
	q.size = Vector2(1.4, 1.4) if not chimney else Vector2(0.9, 0.9)
	var m := ShaderMaterial.new()
	m.shader = PUFF_SHADER
	m.set_shader_parameter("puff_tex", PUFF)
	m.set_shader_parameter("tint", Color(0.95, 0.96, 1.0) if not chimney else Color(0.75, 0.75, 0.8))
	q.material = m
	p.mesh = q
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 1.6 if not chimney else 0.2
	p.direction = Vector3.UP
	p.spread = 15.0
	p.gravity = Vector3(0.15, 0.35, 0.05)
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.5
	p.scale_amount_curve = Curve.new()
	p.scale_amount_curve.add_point(Vector2(0, 0.5))
	p.scale_amount_curve.add_point(Vector2(1, 1.4))
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0, 0.25, 1])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)])
	p.color_ramp = g
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = at
	add_child(p)


## Screenshot tour / walk test for scripts/area_capture.gd (dev only).
func capture_plan() -> Dictionary:
	return {
		"cams": [
			["cam_aerial_stair", Vector3(30, 30, 40), Vector3(0, 8, 0)],
			["cam_shelf", Vector3(40, 30, -10), Vector3(-5, 16, -50)],
			["cam_valley", Vector3(-55, 19, -30), Vector3(-150, -60, 200)],
		],
		"views": [
			["arrival", -5.8, 93, 0, 6],
			["trail", 2, 70, 0, 8],
			["shrine_terrace", 0, 46, -30, 6, 6.0],
			["sacred_rock", 4, 38, -90, 4, 6.0],
			["stair_bottom", 0, 30, 0, 14, 6.0],
			["stair_mid", 0, 5, 0, 12, 11.0],
			["stair_top_back", 0, -21, 180, -6, 17.0],
			["lodge", 4, -46, 90, 6, 17.0],
			["lodge_door", -6, -50, 90, 4, 17.0],
			["hot_spring", 12, -44, -60, 6, 17.0],
			["lookout", -50, -30, 90, 14, 17.0],
			["back_trail", 0, -80, 0, 6, 17.0],
		],
		"walks": [
			["up_the_stair", 0, 28, 0, 14.0, 6.0],         # all the way up (expect y ~16, z ~ -20)
			["into_the_spring", 14, -50, -90, 3.0, 17.0],  # rim stops him (expect x ~ 18)
			["off_the_lookout", -50, -30, 90, 6.0, 17.0],  # railing stops him (expect x ~ -61)
			["to_south_fog", -5.8, 88, 180, 5.0],          # loads Bangboo City
		],
	}
