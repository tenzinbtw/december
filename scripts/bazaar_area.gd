extends Game
## Marakkis, area 1: a sandstone market town on a mesa above a vast dune sea.
## Bright desert day: collision for the town, lantern light in the covered souk, blowing
## sand around Joshpyn, heat shimmer on the horizon, and invisible walls at the cliff edges.
## The model comes from environments/source/dune_bazaar_1.py (mesh names: col_* = collision,
## deco_* = looks only, far_* = backdrop with no shadows).

@onready var town: Node3D = $Town
@onready var sand: CPUParticles3D = $BlowingSand
@onready var haze: MeshInstance3D = $HeatHaze

## How much each kind of card sways in the wind, and which end stays put (see ps1.gdshaderinc).
const SWAY := {"reeds": [0.06, 0.0], "dry_grass": [0.06, 0.0], "palm_frond": [0.0, 0.0],
		"banner_teal": [0.05, 1.0], "banner_red": [0.05, 1.0], "banner_blue": [0.05, 1.0]}
## Flat things lying on the ground, drawn a little toward the camera so they never flicker.
const DECAL_PREFIXES := ["rug_", "goods_"]
## Lantern light in the covered souk (Godot coords). Few on purpose: each light is another pass.
const SOUK_LIGHTS := [Vector3(-1.5, 4.3, 0), Vector3(6.5, 4.3, 0), Vector3(10.5, 4.3, 0),
		Vector3(18.5, 4.3, 0), Vector3(22.5, 4.3, 0)]
## Edges of the mesa (Blender x, y rectangles, same as MESA in the build script).
const MESA := [Rect2(-112, -60, 144, 116), Rect2(32, -22, 44, 44)]


func _area_setup() -> void:
	if GameState.next_spawn == "":
		GameState.next_spawn = "from_highkeep"   # run on its own (F6): start at the east gate road
	# high sun from the south-east: short crisp shadows, bright sand
	$Sun.basis = Basis.looking_at(Vector3(-0.5, -0.95, -0.42).normalized())
	PS1Materials.apply(town)
	for mi: MeshInstance3D in town.find_children("*", "MeshInstance3D", true, false):
		var n := String(mi.name)
		if n.begins_with("col_"):
			mi.create_trimesh_collision()
			Surfaces.tag(mi, {"road": "sandstone"})   # the old stone road, not asphalt
		if n.begins_with("deco_rug"):
			Surfaces.add_patch(mi, "rug")   # rugs laid out on the ground (not the hanging ones)
		if n == "col_ramp_hidden":
			mi.visible = false   # only there so the steps walk up smoothly
		if n.begins_with("far_") or n.begins_with("deco_rug") or n.begins_with("deco_lantern") \
				or n == "deco_cliff" or n.contains("goods"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			if m == null:
				continue
			for p: String in DECAL_PREFIXES:
				if m.resource_name.begins_with(p):
					m.set_shader_parameter("depth_pull", 0.05)
			if SWAY.has(m.resource_name) and SWAY[m.resource_name][0] > 0.0:
				m.set_shader_parameter("sway", SWAY[m.resource_name][0])
				m.set_shader_parameter("sway_anchor", SWAY[m.resource_name][1])
	for p: Vector3 in SOUK_LIGHTS:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.68, 0.34)
		l.light_energy = 1.8
		l.omni_range = 7.5
		l.omni_attenuation = 1.4
		l.position = p
		add_child(l)
	$KeepExit.body_entered.connect(_on_keep_exit)
	_build_walls()


## The townsfolk (dialogue/marakkis.txt). Face: degrees, 0 = looking north, 90 = west, -90 = east.
const PEOPLE := [
	{"id": "merchant", "name": "Merchant", "model": "camel_merchant", "at": Vector3(16, 0, -2.2), "face": 180},
	{"id": "herbalist", "name": "Herbalist", "model": "fennec_spiceseller", "at": Vector3(6, 0, 2.2), "face": 0},
	{"id": "waterman", "name": "Waterman", "model": "gecko_waterseller", "at": Vector3(-24, 0, 21), "face": 20},
	{"id": "gatekeeper", "name": "Gatekeeper", "model": "jackal_guard", "at": Vector3(33, 0, -3.5), "face": -90},
	{"id": "seer", "name": "Seer", "model": "oryx_fortuneteller", "at": Vector3(-38, 0, -6), "face": -70},
	{"id": "youngster", "name": "Youngster", "model": "meerkat_kid", "at": Vector3(-25, 0, -28), "face": 180},
]


func _area_after_ground() -> void:
	AmbientNPCs.spawn(self, PEOPLE)


func _area_ambience() -> void:
	Sound.ambience("res://assets/audio/ambience/breeze_loop.wav", -13.0)


func _area_process(_delta: float) -> void:
	# sand grains blow past Joshpyn wherever he goes; the shimmer band stays centred on him
	sand.global_position = player.global_position + Vector3(-6.0, 0.35, -2.0)
	haze.global_position = Vector3(player.global_position.x, -6.0, player.global_position.z)


func _start() -> void:
	fade.color.a = 0.0
	player.frozen = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bazaar-capture="):
			var c: Node = load("res://scripts/bazaar_capture.gd").new()
			add_child(c)


## The fog on the east road leads to Valxendo Keep.
func _on_keep_exit(body: Node3D) -> void:
	if body != player or busy:
		return
	player.frozen = true
	GameState.change_area("res://scenes/valxendo_keep_1.tscn", "from_bazaar", "Valxendo Keep")


## Invisible walls just inside the cliff edges of the mesa (and across the east road
## behind the fog). They sit on the wall layer, so the camera ignores them.
func _build_walls() -> void:
	var walls := StaticBody3D.new()
	walls.name = "CliffWalls"
	walls.collision_layer = WALL_LAYER
	walls.collision_mask = 0
	add_child(walls)
	var add := func(a: Vector2, b: Vector2) -> void:
		# a, b: Blender (x, y) ends of a cliff edge; the wall's inner face is 0.6 m inside it
		var d := (b - a).normalized()
		var out := Vector2(d.y, -d.x)   # outward for a counter-clockwise outline
		var mid := (a + b) * 0.5 - out * 0.1
		var c := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3((b - a).length() + 2.0, 14.0, 1.0)
		c.shape = box
		c.position = Vector3(mid.x, 5.0, -mid.y)
		c.rotation.y = atan2(d.y, d.x)
		walls.add_child(c)
	var outline := [Vector2(-112, -60), Vector2(32, -60), Vector2(32, -22), Vector2(76, -22),
			Vector2(76, 22), Vector2(32, 22), Vector2(32, 56), Vector2(-112, 56)]
	for i in outline.size():
		add.call(outline[i], outline[(i + 1) % outline.size()])
