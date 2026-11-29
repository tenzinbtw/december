extends Game
## The Green District, area 1 (the Old Quarter entrance). Golden afternoon:
## collision for the buildings and streets, grass and vines swaying in the
## breeze, leaves drifting down around Joshpyn, and the fog back to the beach.

@onready var city: Node3D = $City
@onready var leaves: CPUParticles3D = $FallingLeaves

## How much each kind of plant card sways, and which end stays put (see ps1.gdshaderinc).
const SWAY := {"grass": [0.05, 0.0], "leaves": [0.04, 0.0], "vine": [0.07, 1.0]}
## Ground decals drawn this far toward the camera so they never flicker against the
## snapped road under them (see depth_pull in ps1.gdshaderinc).
const DECALS := {"grass_patch": 0.08, "lane_dash": 0.05}
## Footstep surfaces that differ here (see surfaces.gd): the building materials you can
## stand on in the quarter are the rubble heaps and broken stubs.
const SURFACES := {"facade": "rubble"}


func _area_setup() -> void:
	# low golden sun from the west-south-west: long shadows across the streets
	$Sun.basis = Basis.looking_at(Vector3(0.5, -0.62, -0.6).normalized())
	PS1Materials.apply(city)
	for mi: MeshInstance3D in city.find_children("*", "MeshInstance3D", true, false):
		if mi.name.begins_with("col_"):
			mi.create_trimesh_collision()
			Surfaces.tag(mi, SURFACES)
		if mi.name == "deco_grass_patch":
			Surfaces.add_patch(mi, "grass")   # grass breaking through the road
		if mi.name in ["deco_grass_patch", "deco_lane_dash"]:
			# flat ground decals: their shadow on the road under them striped and flickered
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.name.begins_with("far_"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			if m and DECALS.has(m.resource_name):
				m.set_shader_parameter("depth_pull", DECALS[m.resource_name])
			if m and SWAY.has(m.resource_name):
				m.set_shader_parameter("sway", SWAY[m.resource_name][0])
				m.set_shader_parameter("sway_anchor", SWAY[m.resource_name][1])
	$BeachExit.body_entered.connect(_on_beach_exit)
	$YardsExit.body_entered.connect(_on_yards_exit)
	$NeonExit.body_entered.connect(_on_neon_exit)


func _area_ambience() -> void:
	Sound.ambience("res://assets/audio/ambience/breeze_loop.wav", -10.0)


func _area_process(_delta: float) -> void:
	# the leaves fall all around Joshpyn wherever he goes (they keep their own
	# positions once spawned, so moving the emitter doesn't drag them along)
	leaves.global_position = player.global_position + Vector3(0, 5.0, 0)


func _start() -> void:
	fade.color.a = 0.0
	player.frozen = false


## The fog at the south end leads back down to the beach.
func _on_beach_exit(body: Node3D) -> void:
	if body != player or busy:
		return
	player.frozen = true
	# after the night on the beach it's daytime there
	var beach := "res://scenes/beach_day.tscn" if GameState.flags.get("slept", false) else "res://scenes/main.tscn"
	GameState.change_area(beach, "from_city", "Lone Cove")


## The fog at the west end of the cross street leads to Industry Island.
func _on_yards_exit(body: Node3D) -> void:
	if body != player or busy:
		return
	player.frozen = true
	GameState.change_area("res://scenes/rust_yards_1.tscn", "from_city", "Industry Island")


## The fog at the north end of the main street leads on to Downtown Vancouver.
func _on_neon_exit(body: Node3D) -> void:
	if body != player or busy:
		return
	player.frozen = true
	GameState.change_area("res://scenes/neon_1.tscn", "from_city", "Downtown Vancouver")
