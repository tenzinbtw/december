extends Game
## Downtown Vancouver, area 1 ("the Avenue"): the hub north of the Green District. Night and
## rain. Lit by apartment windows, street lamps and shop signs; the wet streets reflect
## them as chunky pixel streaks (a mirrored camera renders into a tiny SubViewport and
## shaders/neon_wet.gdshader reads it back). The pink pig's casino is on the avenue
## north of the square (Marker "CasinoSpot" by its doors is where he'll stand).

@onready var district: Node3D = $District
@onready var rain: CPUParticles3D = $Rain
@onready var ripples: CPUParticles3D = $Ripples

const WET_SHADER := preload("res://shaders/neon_wet.gdshader")
## ground materials -> (wet mask, how strongly they reflect)
const WET := {
	"road": ["res://assets/env/neon-1/road_wet.png", 1.0],
	"pavement": ["res://assets/env/neon-1/pavement_wet.png", 0.8],
	"square": ["res://assets/env/neon-1/square_wet.png", 0.8],
	"alley": ["res://assets/env/neon-1/pavement_wet.png", 0.6],
}
## Footsteps (see surfaces.gd): everything on the ground is wet tonight. Where the wet
## mask is brighter than PUDDLE it's a puddle and the step splashes.
const SURFACES := {"road": "wet", "pavement": "wet", "square": "wet", "alley": "wet",
		"curb": "wet", "floor_slab": "wet"}
const PUDDLE := 0.8
## Big surfaces that get the mipmapped PS1 shader (no sparkle in the distance).
const MIPMAPPED := ["facade_0", "facade_1", "facade_2", "facade_3", "facade_4", "facade_5", "facade_6",
		"shopwall_0", "shopwall_1", "shopwall_2", "shopwall_3", "shopwall_4", "shopwall_5",
		"casino_wall", "casino_base", "floor_slab", "far_tower", "far_tower2"]
## Flat decals lying on the road: drawn a little toward the camera so they never flicker.
const DECALS := {"road_paint": 0.05, "manhole": 0.05, "carpet": 0.05}
const SWAY := {"laundry": [0.05, 1.0], "awning_0": [0.015, 1.0], "awning_1": [0.015, 1.0],
		"awning_2": [0.015, 1.0], "awning_3": [0.015, 1.0], "awning_4": [0.015, 1.0]}
## The ground layer: the mirrored reflection camera leaves it out (it would only see its underside).
const GROUND_LAYER := 2
const REFL_SIZE := Vector2i(160, 90)
const PUFF := preload("res://assets/env/rust-yards-1/smoke_puff.png")
const PUFF_SHADER := preload("res://shaders/smoke_puff.gdshader")

var _wet_mats: Array[ShaderMaterial] = []
var _refl_vp: SubViewport
var _refl_cam: Camera3D
var _anim: Dictionary = {}   # material name -> ShaderMaterial, for the blinking lights
var _t := 0.0
var _flicker_t := 0.0


func _area_setup() -> void:
	# a faint moon behind the rain clouds; the lamps and windows do the real lighting
	$Moon.basis = Basis.looking_at(Vector3(0.3, -0.8, 0.5).normalized())
	PS1Materials.apply(district)
	_setup_reflections()
	for mi: MeshInstance3D in district.find_children("*", "MeshInstance3D", true, false):
		if mi.name.begins_with("col_"):
			mi.create_trimesh_collision()
			Surfaces.tag(mi, SURFACES)
			var wet: Array = WET.get(Surfaces.material_of(mi), [])
			if wet.size() > 0:
				Surfaces.add_puddles(mi, load(wet[0]), PUDDLE)   # splash where the puddles shine
		if mi.name.begins_with("deco_carpet"):
			Surfaces.add_patch(mi, "rug")      # the casino's red carpet
		elif mi.name.begins_with("deco_manhole"):
			Surfaces.add_patch(mi, "metal")
		if mi.name.begins_with("far_") or mi.name.begins_with("deco_"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			if m == null:
				continue
			var n := m.resource_name
			if WET.has(n):
				mi.set_surface_override_material(i, _wet_material(m))
				mi.layers = 1 << (GROUND_LAYER - 1)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif n in MIPMAPPED and m.shader != PS1Materials.WATER:
				var c := m.duplicate() as ShaderMaterial
				c.shader = PS1Materials.WATER
				mi.set_surface_override_material(i, c)
			elif DECALS.has(n):
				m.set_shader_parameter("depth_pull", DECALS[n])
				mi.layers = 1 << (GROUND_LAYER - 1)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif SWAY.has(n):
				m.set_shader_parameter("sway", SWAY[n][0])
				m.set_shader_parameter("sway_anchor", SWAY[n][1])
			if n in ["bulb_a", "bulb_b", "blink_red", "signs_flicker"]:
				_anim[n] = m
	_add_lights()
	# the rain and its ripples stay out of the reflection (it'd only be noise there)
	rain.layers = 1 << (GROUND_LAYER - 1)
	ripples.layers = 1 << (GROUND_LAYER - 1)
	$CityExit.body_entered.connect(_on_city_exit)
	$KeepExit.body_entered.connect(_on_keep_exit)
	$BangbooExit.body_entered.connect(_on_bangboo_exit)


## One material per wet ground type: the PS1 look plus the reflection lookup.
func _wet_material(src: ShaderMaterial) -> ShaderMaterial:
	var w := ShaderMaterial.new()
	w.shader = WET_SHADER
	w.resource_name = src.resource_name
	w.set_shader_parameter("albedo_tex", src.get_shader_parameter("albedo_tex"))
	w.set_shader_parameter("has_albedo_tex", true)
	w.set_shader_parameter("wet_tex", load(WET[src.resource_name][0]))
	w.set_shader_parameter("refl_strength", WET[src.resource_name][1])
	w.set_shader_parameter("refl_tex", _refl_vp.get_texture())
	w.set_shader_parameter("refl_size", Vector2(REFL_SIZE))
	_wet_mats.append(w)
	return w


## The reflection: a camera mirrored under the street (y = 0) renders everything except
## the ground into a tiny picture; the wet ground reads it back, chunky and posterised.
func _setup_reflections() -> void:
	_refl_vp = SubViewport.new()
	_refl_vp.size = REFL_SIZE
	_refl_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_refl_vp.msaa_3d = Viewport.MSAA_DISABLED
	_refl_vp.positional_shadow_atlas_size = 0
	add_child(_refl_vp)
	_refl_cam = Camera3D.new()
	_refl_cam.cull_mask = 0xFFFFF & ~(1 << (GROUND_LAYER - 1)) & ~(1 << (CharacterModel.PORTRAIT_LAYER - 1))
	_refl_cam.far = 90.0
	_refl_vp.add_child(_refl_cam)
	_refl_cam.current = true


func _update_reflection() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or _refl_cam == null:
		return
	var t := cam.global_transform
	var o := Vector3(t.origin.x, -t.origin.y, t.origin.z)
	var fwd := -t.basis.z
	var up := t.basis.y
	fwd.y = -fwd.y
	up.y = -up.y
	_refl_cam.fov = cam.fov
	_refl_cam.near = cam.near
	_refl_cam.global_transform = Transform3D(Basis.looking_at(fwd, up), o)
	var vp: Projection = _refl_cam.get_camera_projection() * Projection(_refl_cam.global_transform.affine_inverse())
	for w in _wet_mats:
		w.set_shader_parameter("refl_vp", vp)


## Street lamps (warm white) and coloured shop light spill, from the empties in the model.
## No shadows; each light fades out with distance so only the nearby ones cost anything.
func _add_lights() -> void:
	for n: Node3D in district.find_children("*", "Node3D", true, false):
		var nm := String(n.name)
		var l: OmniLight3D
		if nm.begins_with("lamp_"):
			l = OmniLight3D.new()
			l.light_color = Color(1.0, 0.86, 0.62)
			l.light_energy = 2.6
			l.omni_range = 9.0
			l.omni_attenuation = 1.4
		elif nm.begins_with("glow_"):
			l = OmniLight3D.new()
			l.light_color = Color.html(nm.substr(5, 6))
			l.light_energy = 1.1
			l.omni_range = 4.5
		elif nm.begins_with("steam_"):
			_add_steam(n.global_position)
			continue
		elif nm == "spot_casino":
			$CasinoSpot.global_position = n.global_position
			continue
		else:
			continue
		l.shadow_enabled = false
		l.distance_fade_enabled = true
		l.distance_fade_begin = 34.0
		l.distance_fade_length = 8.0
		add_child(l)
		l.global_position = n.global_position


func _add_steam(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.amount = 10
	p.lifetime = 2.2
	p.preprocess = 2.2
	p.local_coords = false
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.5)
	var m := ShaderMaterial.new()
	m.shader = PUFF_SHADER
	m.set_shader_parameter("puff_tex", PUFF)
	m.set_shader_parameter("tint", Color(0.85, 0.85, 0.9))
	q.material = m
	p.mesh = q
	p.direction = Vector3.UP
	p.spread = 10.0
	p.gravity = Vector3(0.1, 0.4, 0.05)
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.6
	p.scale_amount_curve = Curve.new()
	p.scale_amount_curve.add_point(Vector2(0, 0.5))
	p.scale_amount_curve.add_point(Vector2(1, 1.0))
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0, 0.2, 1])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
	p.color_ramp = g
	p.position = at
	add_child(p)


## The townsfolk (dialogue/downtown.txt). Face: degrees, 0 = looking north up the avenue, 90 = west.
const PEOPLE := [
	{"id": "vendor", "name": "Vendor", "model": "cat_vendor", "at": Vector3(-5.2, 0, -51), "face": -90},
	{"id": "bouncer", "name": "Bouncer", "model": "rhino_bouncer", "at": Vector3(5.2, 0, -74.5), "face": 90},
	{"id": "courier", "name": "Courier", "model": "rabbit_courier", "at": Vector3(2.2, 0, -12), "face": 150},
	{"id": "gambler", "name": "Gambler", "model": "sheep_highroller", "at": Vector3(2.8, 0, -66), "face": 160},
	{"id": "hacker", "name": "Hacker", "model": "bat_hacker", "at": Vector3(-7.5, 0, -18.4), "face": -80},
	{"id": "busker", "name": "Busker", "model": "gator_busker", "at": Vector3(4.5, 0, -41), "face": 200},
]


## The boss's family on the Golden Snout's forecourt (dialogue/downtown.txt): her nine piglets and
## her three bear bouncers. AreaNPCs format (models in assets/characters/<id>/); "y": 3 drops them
## from under the marquee canopy. The casino doors face west at x 8, z -80; red carpet x 5..8.
const FAMILY := [
	# her bears: the big one in the doorway, one each side of the velvet ropes, arms folded
	{"id": "bear-head-bouncer", "name": "Head Bouncer", "x": 7.3, "z": -80.0, "look": [0.0, -80.0], "anim": "crossed", "talk_anim": "loom", "y": 3.0},
	{"id": "bear-muscle", "name": "Muscle", "x": 6.7, "z": -76.7, "look": [0.0, -77.4], "anim": "crossed", "talk_anim": "loom", "y": 3.0},
	{"id": "bear-heavy", "name": "Heavy", "x": 6.7, "z": -83.3, "look": [0.0, -82.6], "anim": "crossed", "talk_anim": "loom", "y": 3.0},
	# the two eldest at the mouth of the red carpet, like they own it
	{"id": "piglet-heir", "name": "Eldest Son", "x": 4.5, "z": -77.0, "look": [2.0, -79.0], "y": 3.0},
	{"id": "piglet-eldest-daughter", "name": "Eldest Daughter", "x": 4.5, "z": -83.0, "look": [2.4, -81.0], "y": 3.0},
	# the twins chatting on the pavement south of the forecourt; the bookish one doing the sums by the wall
	{"id": "piglet-twin-ace", "name": "Twin Ace", "x": 4.0, "z": -71.2, "look": [4.0, -72.4], "anim": "chat", "y": 3.0},
	{"id": "piglet-twin-deuce", "name": "Twin Deuce", "x": 4.0, "z": -72.4, "look": [4.0, -71.2], "anim": "chat", "y": 3.0},
	{"id": "piglet-bookish", "name": "Bookish Son", "x": 7.2, "z": -72.2, "look": [5.0, -73.0], "y": 3.0},
	# the rebel sulking in the north corner; the little ones (and the baby) by the north pig statue
	{"id": "piglet-rebel", "name": "Rebel Daughter", "x": 7.3, "z": -88.4, "look": [4.0, -87.0], "y": 3.0},
	{"id": "piglet-little-daughter", "name": "Little Daughter", "x": 5.6, "z": -87.0, "look": [3.0, -86.0], "anim": "cheer", "y": 3.0},
	{"id": "piglet-little-son", "name": "Little Son", "x": 4.6, "z": -88.3, "look": [5.6, -87.0], "y": 3.0},
	{"id": "piglet-baby", "name": "Baby", "x": 5.4, "z": -89.1, "look": [5.4, -87.0], "anim": "sit", "talk_anim": "sit", "turn": false, "y": 3.0},
]


func _area_after_ground() -> void:
	AmbientNPCs.spawn(self, PEOPLE)
	AreaNPCs.spawn(self, FAMILY)


func _area_ambience() -> void:
	Sound.ambience("res://assets/audio/ambience/neon_rain_loop.wav", -6.0)


func _area_process(delta: float) -> void:
	# the rain falls all around Joshpyn wherever he goes; ripples on the ground round him
	rain.global_position = player.global_position + Vector3(0, 9.0, 0)
	ripples.global_position = Vector3(player.global_position.x, 0.1, player.global_position.z)
	_update_reflection()
	_t += delta
	# marquee chaser bulbs swap every quarter second; antenna lights blink
	var on := int(_t * 4.0) % 2 == 0
	if _anim.has("bulb_a"):
		_anim["bulb_a"].set_shader_parameter("emission_energy", 2.0 if on else 0.15)
		_anim["bulb_b"].set_shader_parameter("emission_energy", 0.15 if on else 2.0)
	if _anim.has("blink_red"):
		_anim["blink_red"].set_shader_parameter("emission_energy", 2.0 if fmod(_t, 1.6) < 0.5 else 0.1)
	# a few failing signs stutter now and then
	if _anim.has("signs_flicker"):
		_flicker_t -= delta
		if _flicker_t <= 0.0:
			var off := randf() < 0.35
			_anim["signs_flicker"].set_shader_parameter("emission_energy", 0.1 if off else 1.6)
			_flicker_t = randf_range(0.04, 0.12) if off else randf_range(0.2, 2.5)


func _start() -> void:
	fade.color.a = 0.0
	player.frozen = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--neon-capture="):
			var c: Node = load("res://scripts/neon_capture.gd").new()
			add_child(c)


## The fog at the south end of the avenue leads back to the Green District.
func _on_city_exit(body: Node3D) -> void:
	if body != player or busy:
		return
	player.frozen = true
	GameState.change_area("res://scenes/overgrown_1.tscn", "from_neon", "The Green District")


## The fog at the north end of the avenue leads to Valxendo Keep.
func _on_keep_exit(body: Node3D) -> void:
	if body != player or busy:
		return
	player.frozen = true
	GameState.change_area("res://scenes/valxendo_keep_1.tscn", "from_city", "Valxendo Keep")


## The fog at the east end of the cross street leads to Bangboo City.
func _on_bangboo_exit(body: Node3D) -> void:
	if body != player or busy:
		return
	player.frozen = true
	GameState.change_area("res://scenes/bangboo_city_1.tscn", "from_city", "Bangboo City")
