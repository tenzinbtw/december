extends Game
## Bangboo City, area 1 (old working name Lantern Valley): a Japanese-inspired river town at dusk.
## Arrive from Downtown Vancouver on the west road under a big red torii, walk Lantern Street
## between the townhouses to the riverside plaza, cross the red arched bridge to the octopus's
## walled mansion (Markers/LeaderSpot_Octopus by its door). The north road passes the shrine and
## the pagoda on its way to Kart Park; the path on the far bank climbs east toward Mount Muji.
## The model comes from environments/source/bangboo_city_1.py (col_* = collision, inv_* = hidden
## collision (bridge deck rails, river railings, pond rim), deco_* = looks only, far_* = backdrop).

@onready var town: Node3D = $Town
@onready var petals: CPUParticles3D = $FallingPetals

const STEPS := {"street": "rock", "paving": "rock", "gravel": "rubble", "raked": "rubble", "grass": "grass",
		"moss_grass": "grass", "planks": "wood", "wood": "wood", "wood_dark": "wood", "engawa": "wood",
		"stone": "rock", "kerb_stone": "rock", "embankment": "rock", "stepping_stone": "rock",
		"lacquer_red": "wood", "machiya": "wood", "garden_rock": "rock", "ramp_hidden": "wood"}
const DECALS := {"petals": 0.04}
const SWAY := {"nobori": [0.05, 1.0], "noren_0": [0.03, 1.0], "noren_1": [0.03, 1.0], "noren_2": [0.03, 1.0],
		"noren_3": [0.03, 1.0], "sakura": [0.02, 0.0], "maple_red": [0.02, 0.0], "bamboo_leaf": [0.04, 0.0],
		"shimenawa": [0.03, 1.0]}
## Walkable ground, Blender (x0, y0, w, h) = PLAY in the build script.
const PLAY := Rect2(-84, -80, 168, 168)

var wheel: MeshInstance3D
var _lanterns: Array[OmniLight3D] = []
var _t := 0.0

## Townsfolk (see AreaNPCs). Names are placeholders: Tenzin names them in dialogue/bangboo_city.txt
## and here (the name plate = the speaker name in the dialogue file).
const TOWNSFOLK := [
	{"id": "red-panda", "name": "Lantern Maker", "x": -52.0, "z": 33.0, "look": [-52.0, 28.0], "anim": "idle", "y": 2.0},
	{"id": "tanuki", "name": "Festival Vendor", "x": -34.0, "z": 27.2, "look": [-34.0, 32.0], "anim": "chat", "y": 2.0},
	{"id": "calico-cat", "name": "Teahouse Waitress", "x": -22.0, "z": 32.8, "look": [-22.0, 28.0], "anim": "bow", "y": 2.0},
	{"id": "crane", "name": "Tea Lady", "x": 2.0, "z": 21.0, "look": [-2.0, 26.0], "anim": "idle"},
	{"id": "frog", "name": "Bridge Fisher", "x": 7.5, "z": 14.0, "look": [14.0, 14.0], "anim": "idle"},
	{"id": "moon-bear", "name": "Mansion Guard", "x": 27.5, "z": 30.0, "look": [20.0, 30.0], "anim": "idle", "y": 2.0},
]


func _area_setup() -> void:
	if GameState.next_spawn == "":
		GameState.next_spawn = "from_city"   # run on its own (F6): start under the town gate
	# low sun in the west, warm; the lanterns do the rest
	$Sun.basis = Basis.looking_at(Vector3(0.85, -0.3, 0.25).normalized())
	for mi in AreaUtil.setup_model(town, STEPS, DECALS, SWAY):
		if String(mi.name) == "deco_waterwheel":
			wheel = mi
		if String(mi.name).begins_with("deco_petals"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# the river (and the pond) slowly drift
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			if m and (m.resource_name == "water" or m.resource_name == "pond_water"):
				var w := m.duplicate() as ShaderMaterial
				w.shader = preload("res://shaders/murky_water.gdshader")
				w.set_shader_parameter("drift", Vector2(0.0, 0.03) if m.resource_name == "water" else Vector2(0.006, 0.003))
				mi.set_surface_override_material(i, w)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	AreaUtil.add_lamps(self, town, Color(1.0, 0.72, 0.42), 1.6, 7.0)
	for l in find_children("*", "OmniLight3D", false, false):
		_lanterns.append(l)
	$CityExit.body_entered.connect(_on_exit.bind("res://scenes/neon_1.tscn", "from_bangboo", "Downtown Vancouver"))
	$KartExit.body_entered.connect(_on_exit.bind("res://scenes/kart_park_1.tscn", "from_bangboo", "Kart Park"))
	$MujiExit.body_entered.connect(_on_exit.bind("res://scenes/mount_muji_1.tscn", "from_bangboo", "Mount Muji"))
	AreaUtil.edge_walls(self, PLAY)


func _area_after_ground() -> void:
	AreaNPCs.spawn(self, TOWNSFOLK)


func _area_ambience() -> void:
	Sound.ambience("res://assets/audio/ambience/bangboo_loop.wav", -9.0)


func _area_process(delta: float) -> void:
	_t += delta
	petals.global_position = player.global_position + Vector3(0, 4.0, 0)
	if wheel:
		wheel.rotate_object_local(Vector3.RIGHT, -delta * 0.5)
	# lantern flames breathe a little (stepped, 8 times a second)
	if fmod(_t, 0.125) < delta:
		for i in _lanterns.size():
			_lanterns[i].light_energy = 1.5 + 0.15 * sin(_t * 3.0 + i * 1.7)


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


## Screenshot tour / walk test for scripts/area_capture.gd (dev only).
func capture_plan() -> Dictionary:
	return {
		"cams": [
			["cam_aerial", Vector3(-70, 40, 40), Vector3(-10, 0, 10)],
			["cam_north_row", Vector3(-20, 2, 32), Vector3(-20, 2, 20)],
			["cam_south_row", Vector3(-45, 2, 28), Vector3(-45, 2, 40)],
			["cam_bridge", Vector3(4, 5, 42), Vector3(18, 1, 26)],
			["cam_mansion", Vector3(28, 9, 6), Vector3(48, 3, 24)],
			["cam_pagoda", Vector3(-30, 8, -20), Vector3(-10, 8, -44)],
		],
		"views": [
			["arrival", -76, 30, -90, 4],
			["torii_gate", -60, 30, 90, 8],
			["lantern_street", -50, 30, -90, 6],
			["street_mid", -30, 30, -90, 6],
			["plaza", 0, 26, -80, 6],
			["bridge", 8, 30, -90, 6],
			["on_bridge", 16, 30, -90, 6, 2.6],
			["mansion_gate", 26, 30, -90, 6],
			["mansion_garden", 34, 34, -60, 6],
			["mansion", 38, 24, -90, 8],
			["north_road", -40, 0, 0, 6],
			["shrine", -26, -24, 0, 8],
			["east_path", 40, -50, -90, 6],
			["waterwheel", 30, -12, 90, 4],
		],
		"walks": [
			["over_the_bridge", 4, 30, -90, 6.0],          # up and over the arch (expect x ~ 30, y 0)
			["into_the_river", 0, 0, -90, 4.0],            # river railing stops him (expect x ~ 9.5)
			["into_the_pond", 34, 43, -60, 4.0],           # pond rim stops him
			["to_west_fog", -72, 30, 90, 4.0],             # loads Downtown Vancouver
		],
	}
