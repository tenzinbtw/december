extends Game
## The Green District, area 1 (the Old Quarter entrance). Golden afternoon:
## collision for the buildings and streets, grass and vines swaying in the
## breeze, leaves drifting down around Joshpyn, and the fog back to the beach.
##
## Ladders (empties ladder_h<cm>_<n> in the .glb) go up to the flat roofs, some
## on from a low roof to a taller neighbour. The east end of the cross street is
## the militia's army camp: the turtle general at her map table, a fox sentry at
## the gate, a squirrel spotter by the mortar pits, a tank idling on standby,
## and the gun stockpile (trying to take a gun gets Joshpyn apprehended, see
## dialogue/green_district.txt).

@onready var city: Node3D = $City
@onready var leaves: CPUParticles3D = $FallingLeaves

## How much each kind of plant card sways, and which end stays put (see ps1.gdshaderinc).
const SWAY := {"grass": [0.05, 0.0], "leaves": [0.04, 0.0], "vine": [0.07, 1.0]}
## Ground decals drawn this far toward the camera so they never flicker against the
## snapped road under them (see depth_pull in ps1.gdshaderinc).
const DECALS := {"grass_patch": 0.08, "lane_dash": 0.05, "tank_tracks": 0.05}
## Footstep surfaces that differ here (see surfaces.gd): the building materials you can
## stand on in the quarter are the rubble heaps and broken stubs.
const SURFACES := {"facade": "rubble", "camp_dirt": "mud", "sandbag": "sand", "tank_paint": "metal",
	"tank_track": "metal", "supply_crate": "wood", "planks": "wood", "olive_metal": "metal",
	"drum": "metal", "canvas": "rug", "tarp": "rug"}

const PUFF := preload("res://assets/env/rust-yards-1/smoke_puff.png")
const PUFF_SHADER := preload("res://shaders/smoke_puff.gdshader")

@onready var general: NPC = $General
@onready var sentry: NPC = $Sentry
@onready var spotter: NPC = $Spotter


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
		if mi.name in ["deco_grass_patch", "deco_lane_dash", "deco_tank_tracks", "deco_tarp"]:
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
	for n: Node3D in city.find_children("ladder_h*", "Node3D", true, false):
		player.ladders.append(Ladder.from_marker(n))
	player.climbed_rung.connect(func(): Sound.step("metal"))
	_setup_camp()
	StockpileGuns.spawn(self, city)
	$BeachExit.body_entered.connect(_on_beach_exit)
	$YardsExit.body_entered.connect(_on_yards_exit)
	$NeonExit.body_entered.connect(_on_neon_exit)


func _area_ambience() -> void:
	Sound.ambience("res://assets/audio/ambience/breeze_loop.wav", -10.0)


## Townsfolk (see AreaNPCs): people getting on with life in the overgrown city.
## Names are placeholders: Tenzin names them in dialogue/green_district.txt and
## here (the name plate = the speaker name in the dialogue file).
## The gardener, plant collector, painter, librarian and veteran are placed with
## their gardens, easel and so on by GreenDistrictLife (green_district_life.gd).
const TOWNSFOLK := [
	{"id": "boar", "name": "Camp Cook", "x": 58.0, "z": -40.5, "look": [62.0, -45.0], "anim": "idle", "y": 3.0},
]


func _area_after_ground() -> void:
	AreaNPCs.spawn(self, TOWNSFOLK)
	GreenDistrictLife.spawn(self)
	Militia.spawn(self)
	GreenWar.spawn(self)


func _area_process(_delta: float) -> void:
	# the leaves fall all around Joshpyn wherever he goes (they keep their own
	# positions once spawned, so moving the emitter doesn't drag them along)
	leaves.global_position = player.global_position + Vector3(0, 5.0, 0)


## Dev switches that skip the opening speech (they'd fight it for the camera).
const DEV_ARGS := ["--area-capture=", "--talk-test", "--militia-check", "--ladder-test", "--capture=", "--no-speech", "--war-test="]

func _start() -> void:
	fade.color.a = 0.0
	player.frozen = false
	var dev := false
	for a in OS.get_cmdline_user_args():
		for d: String in DEV_ARGS:
			if a.begins_with(d):
				dev = true
		if a.begins_with("--speech-test"):
			GameState.flags.erase(GreenSpeech.FLAG)
			dev = false
			add_child(load("res://scripts/speech_test.gd").new())
	# the first time here: the general's speech in the plaza (green_speech.gd)
	if GreenSpeech.should_play() and not dev:
		speech = GreenSpeech.new(self)
		add_child(speech)
		speech.play()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--area-capture="):
			add_child(load("res://scripts/area_capture.gd").new())
		if a == "--talk-test":
			_talk_test()
		if a == "--militia-check":
			_militia_check()
		if a == "--ladder-test":
			add_child(load("res://scripts/ladder_test.gd").new())
		if a.begins_with("--war-test="):
			GameState.flags[GreenSpeech.FLAG] = true
			add_child(load("res://scripts/war_test.gd").new())


## Dev only: where every soldier is now and 8 s later (patrols should have moved).
func _militia_check() -> void:
	var before := {}
	for n: NPC in get_tree().get_nodes_in_group("npc"):
		before[n] = n.global_position
	await get_tree().create_timer(8.0).timeout
	for n: NPC in before:
		print("%-10s %s -> %s %s" % [n.display_name, before[n], n.global_position, "patrol" if n.has_node("Patrol") else ""])
	get_tree().quit()


## Dev only: talk to J. Otter and a patrolling trooper, then leave for the beach
## (patrols must not hold the scene change up).
func _talk_test() -> void:
	await get_tree().create_timer(1.0).timeout
	for who in ["j. otter", "trooper"]:
		var n: NPC = null
		for x: NPC in get_tree().get_nodes_in_group("npc"):
			if x.npc_id == who and (who != "trooper" or x.has_node("Patrol")):
				n = x
				break
		player.global_position = n.global_position + Vector3(1.0, 0.2, 0)
		var before := n.global_position
		talk_to(n, player)
		for k in 30:
			await get_tree().create_timer(0.3).timeout
			for on in [true, false]:
				var e := InputEventAction.new()
				e.action = "advance"
				e.pressed = on
				Input.parse_input_event(e)
				await get_tree().process_frame
			if not busy:
				break
		print("talked to ", who, ": flags=", flags, " moved while talking: ", n.global_position.distance_to(before) > 0.3)
	var tree := get_tree()
	tree.create_timer(8.0).timeout.connect(func():
		print("scene now: ", tree.current_scene.name if tree.current_scene else "none")
		tree.quit())
	GameState.change_area("res://scenes/main.tscn", "from_city", "Lone Cove")


## Screenshot tour for scripts/area_capture.gd (dev only).
func capture_plan() -> Dictionary:
	return {
		"cams": [
			["cam_aerial", Vector3(-30, 70, 30), Vector3(20, 0, -55)],
			["cam_plaza_top", Vector3(0.5, 40, -51.5), Vector3(0, 0, -52)],
			["cam_plaza_sw", Vector3(-14, 9, -34), Vector3(0, 0, -50)],
			["cam_roof_camp", Vector3(-4, 16, -30), Vector3(-15, 7, -39)],
			["cam_rebels", Vector3(-7.5, 10.2, -45.5), Vector3(-15, 7.6, -39)],
			["cam_rebels_back", Vector3(-22.5, 9.6, -33.5), Vector3(-13, 7.4, -41)],
			["cam_guns", Vector3(80.2, 2.0, -42.4), Vector3(84.0, 0.6, -37.0)],
			["cam_guns_rack", Vector3(82.6, 1.2, -39.6), Vector3(82.6, 0.6, -37.9)],
			["cam_guns_table", Vector3(85.0, 1.6, -41.6), Vector3(86.5, 0.7, -40.0)],
			["cam_garden", Vector3(-6.5, 2.6, -43.0), Vector3(-9.5, 0.4, -47.5)],
			["cam_librarian", Vector3(-4.0, 1.9, -45.5), Vector3(-1.65, 0.9, -49.5)],
			["cam_veteran", Vector3(4.8, 1.7, -46.2), Vector3(2.3, 0.4, -49.2)],
			["cam_tagger", Vector3(-4.5, 1.9, -74.0), Vector3(-7.6, 1.3, -77.0)],
			["cam_tagger_wide", Vector3(2.0, 3.0, -69.0), Vector3(-7.5, 1.2, -77.0)],
			["cam_cleanup", Vector3(1.5, 2.2, -21.0), Vector3(7.5, 1.3, -24.0)],
			["cam_cleanup_side", Vector3(3.5, 1.8, -28.5), Vector3(7.5, 1.2, -23.5)],
			["cam_badger_face", Vector3(-8.3, 8.45, -35.3), Vector3(-9.25, 8.3, -35.3)],
			["cam_rebel_leader", Vector3(-15.6, 9.0, -42.6), Vector3(-18.2, 8.2, -40.6)],
			["cam_painter", Vector3(3.8, 2.4, -64.6), Vector3(6.0, 1.0, -67.4)],
			["cam_graffiti_ring", Vector3(3.0, 2.0, -27.0), Vector3(8.0, 1.7, -30.0)],
			["cam_graffiti_mask", Vector3(-3.0, 1.9, -18.0), Vector3(-8.0, 1.6, -21.0)],
			["cam_graffiti_rebel", Vector3(-14.5, 2.0, -49.0), Vector3(-14.5, 1.7, -44.0)],
			["cam_graffiti_star", Vector3(3.0, 1.9, -82.0), Vector3(8.0, 1.6, -79.0)],
			["cam_graffiti_bus", Vector3(21.0, 1.9, -47.0), Vector3(22.0, 1.6, -51.4)],
			["cam_librarian_close", Vector3(-3.2, 1.4, -46.6), Vector3(-1.56, 0.9, -49.6)],
			["cam_veteran_sign", Vector3(2.0, 1.0, -46.6), Vector3(1.4, 0.3, -48.8)],
			["cam_camp", Vector3(45, 26, -22), Vector3(72, 0, -54)],
			["cam_gate", Vector3(47.5, 2.6, -47.0), Vector3(53.0, 1.0, -50.0)],
			["cam_mess", Vector3(57.5, 2.2, -46.5), Vector3(61.0, 0.6, -43.5)],
			["cam_tower", Vector3(57.0, 7.5, -66.5), Vector3(55.0, 5.5, -71.0)],
			["cam_flag", Vector3(56.0, 2.0, -57.5), Vector3(58.5, 1.2, -62.0)],
			["cam_tank", Vector3(73.5, 2.6, -46.5), Vector3(78.0, 1.2, -50.5)],
			["cam_mortar", Vector3(66.0, 2.4, -65.0), Vector3(63.5, 0.8, -69.5)],
		],
		"views": [
			["arrival", 0, -2, 0, 4],
			["main_street", 0, -28, 0, -8],
			["plaza_east", 10, -52, -90, 4],
			["plaza_west", -10, -52, 90, -6],
			["north_end", 0, -90, 180, -6],
			["camp_gate", 42, -52, -90, 4],
			["camp_inside", 56, -46, -55, 4],
			["tank", 68, -50, -90, 4],
			["stockpile", 81, -45, 180, 6],
			["mortars", 70, -63, 0, 4],
			["general", 58.5, -59, -90, 4],
		],
	}


# ------------------------------------------------------------ the army camp

## Puts the camp's people on their marks (empties spot_* in the .glb) and the
## tank's exhaust going.
func _setup_camp() -> void:
	for pair in [[general, "spot_general"], [sentry, "spot_sentry"], [spotter, "spot_spotter"]]:
		var m := city.find_child(pair[1], true, false) as Node3D
		if m:
			pair[0].global_position = m.global_position
	var st := city.find_child("spot_stockpile", true, false) as Node3D
	if st:
		$Stockpile.global_position = st.global_position + Vector3(0, 0.6, 0)
	var tab := city.find_child("spot_map_table", true, false) as Node3D
	if tab:
		$Spots/MapTable.global_position = tab.global_position
	for n: NPC in [general, sentry, spotter]:
		n.rest()
	var ex := city.find_child("smoke_tank", true, false) as Node3D
	if ex:
		_tank_exhaust(ex.global_position)


## The tank on standby: its engine idles, a thin grey puff from the exhaust.
func _tank_exhaust(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.amount = 10
	p.lifetime = 3.5
	p.preprocess = p.lifetime
	p.local_coords = false
	var q := QuadMesh.new()
	q.size = Vector2(0.7, 0.7)
	var m := ShaderMaterial.new()
	m.shader = PUFF_SHADER
	m.set_shader_parameter("puff_tex", PUFF)
	m.set_shader_parameter("tint", Color(0.42, 0.4, 0.37))
	q.material = m
	p.mesh = q
	p.direction = Vector3(0.6, 1, 0)
	p.spread = 15.0
	p.gravity = Vector3(0.3, 0.25, 0.1)
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 0.9
	p.angle_min = -180.0
	p.angle_max = 180.0
	var c := Curve.new()
	c.max_value = 4.0
	c.add_point(Vector2(0, 0.5))
	c.add_point(Vector2(1, 2.4))
	p.scale_amount_curve = c
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0, 0.15, 0.6, 1])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
	p.color_ramp = g
	p.position = at   # before it joins the tree, so preprocessed puffs start here
	add_child(p)


# ------------------------------------------------------------ the general's speech

## The opening cutscene's stage directions (see green_speech.gd and the
## green_speech block in dialogue/green_district.txt).
var speech: GreenSpeech

func cue_crowd_gathers(_args: Array) -> void:
	if speech:
		await speech.crowd_gathers()

func cue_wait_for_crowd(_args: Array) -> void:
	if speech:
		await speech.wait_for_crowd()

func cue_shot(args: Array) -> void:
	if speech and args.size():
		speech.cut(args[0])

func cue_general_pose(args: Array) -> void:
	if speech:
		speech.general_pose(args[0] if args.size() else "idle")

func cue_soldiers_salute(_args: Array) -> void:
	if speech:
		await speech.soldiers_salute()

func cue_soldiers_cheer(_args: Array) -> void:
	if speech:
		await speech.soldiers_cheer()

func cue_crowd_disperses(_args: Array) -> void:
	if speech:
		await speech.finish()

## "@ beat 1.5": a pause in a cutscene that holding E skips.
func cue_beat(args: Array) -> void:
	if speech:
		await speech.beat(float(args[0]) if args.size() else 1.0)


## "@ give_snack": Joshpyn hands the veteran the first snack in his items (from the
## walrus's stand). Flag gave_snack says whether he had one to give.
func cue_give_snack(_args: Array) -> void:
	flags["gave_snack"] = false
	for i in inventory.size():
		if Snacks.MENU.has(inventory[i].name):
			flags["gave_snack"] = true
			inventory.remove_at(i)
			_update_items()
			Sound.play("pickup", 0.05, -4.0)
			break


## The war questline (green_war.gd): "@ take_rebel_flag" off the rebels' pole,
## "@ take_plans" off the general's map table.
func cue_take_rebel_flag(_args: Array) -> void:
	await GreenWar.take_rebel_flag(self)

func cue_take_plans(_args: Array) -> void:
	await GreenWar.take_plans(self)


## "@ grab_gun": he reaches into the rifle rack.
func cue_grab_gun(_args: Array) -> void:
	player.face_towards($Stockpile.global_position)
	Sound.play("pickup", 0.05, -4.0)
	await get_tree().create_timer(0.5, false).timeout


## "@ apprehended": caught. Fade, and he's stood in front of the general with
## the sentry and the spotter either side of him.
func cue_apprehended(_args: Array) -> void:
	await cues.run("fade_out", ["0.35"])
	var fwd := general.model.global_basis.z
	fwd.y = 0
	fwd = (fwd.normalized() if fwd.length() > 0.01 else Vector3.LEFT)
	var spot := general.global_position + fwd * 1.5
	player.global_position = spot + Vector3.UP * 0.05
	var side := fwd.cross(Vector3.UP)
	sentry.global_position = spot + side * 0.9 + fwd * 0.2
	spotter.global_position = spot - side * 0.9 + fwd * 0.2
	player.face_towards(general.global_position)
	general.attend(player)
	sentry.attend(player)
	spotter.attend(player)
	rig.frame_conversation(player, general)
	await cues.run("fade_in", ["0.35"])


## "@ thrown_out": fade, and he's outside the camp gate. Everyone back to their posts.
func cue_thrown_out(_args: Array) -> void:
	await cues.run("fade_out", ["0.5"])
	_setup_camp()
	var m := $Spawns/camp_gate_out as Node3D
	var fwd := -m.global_basis.z
	player.global_position = m.global_position + Vector3.UP * 0.3
	player.face_towards(player.global_position + fwd)
	rig.end_conversation()
	rig.rotation.y = atan2(-fwd.x, -fwd.z)
	await cues.run("fade_in", ["0.5"])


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
