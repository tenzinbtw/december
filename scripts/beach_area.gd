extends Game
## Lone Cove: sets up the imported beach (PS1 materials, collision, lights),
## the bonfire, the waves, the kickable ball, the wading limit and the intro.
## The daytime Lone Cove (beach_day_area.gd) extends this and reuses the
## beach setup, the walls and the fog exit.

@onready var beach: Node3D = $Beach
@onready var fire_light: OmniLight3D = get_node_or_null("FireLight")
## Night: the tiki torches at the stairs are lit.
var torches_lit := true

var _fire_base := 0.0
var _foam: Array[Node3D] = []
var _foam_z: Array[float] = []
var _t := 0.0

# Which parts of the beach .glb get collision.
const TRIMESH := ["sand", "wet_sand", "merged_rock", "merged_rock_moss", "merged_palm_trunk",
		"merged_cliff", "merged_cliff_grass", "stair_ramp", "merged_lifeguard_paint", "merged_torchwood"]
const CONVEX := ["castle_base", "castle_keep", "castle_tower", "chair_frame", "chair_sling",
		"umbrella_pole", "driftwood", "rowboat", "lifeguard_deck", "lifeguard_hut",
		"cooler", "cooler_lid", "sign_post", "sign_board"]
## Sea surface height, and how deep Joshpyn may wade before an invisible wall stops him
const SEA_Y := -0.35
const MAX_WADE_DEPTH := 0.45


func _area_setup() -> void:
	# moonlight comes from the moon in the sky shader (low over the sea, -Z)
	$Moon.basis = Basis.looking_at(Vector3(-0.25, -0.35, 1.0))
	_setup_beach()
	_fire_base = fire_light.light_energy
	$CityExit.body_entered.connect(_on_city_exit)


func _area_ambience() -> void:
	# beach ambience (CC0 recordings, see README): waves everywhere,
	# the bonfire gets louder as you walk up to it
	Sound.ambience("res://assets/audio/ambience/waves_loop.ogg", -4.0)
	Sound.ambience("res://assets/audio/ambience/fire_loop.ogg", 0.0, $FireBlocker, 1.5)


func _surface_at(at: Vector3, collider: Object) -> String:
	if at.y < SEA_Y - 0.03:
		return "water"   # wading in the shallows
	return super(at, collider)


func _area_after_ground() -> void:
	for n: Node3D in [$Tenturong, $Phone]:
		_snap_to_ground(n)
	if GameState.inventory.any(func(i): return i.name == $Phone.item_name):
		$Phone.queue_free()   # already picked up on an earlier visit
	$Tenturong.rest()
	if flags.get("tenturong_left", false):
		$Tenturong.vanish()   # gone to visit Liondon
	_add_sleep_spot()
	_build_walls()
	_add_night_folk()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--area-capture="):
			add_child(load("res://scripts/area_capture.gd").new())


## At night only the fisherman is out: night fishing from the rowboat by the
## light of a lantern (the rest of the townsfolk turn up in the morning, see
## beach_day_area.gd). His lines are in dialogue/beach_night.txt.
const NIGHT_FOLK := [
	{"id": "pelican", "name": "Fisherman", "x": -12.74, "z": -3.75, "look": [-12.74, -10.0], "anim": "fish",
		"talk_anim": "fish", "turn": false, "at_y": 0.63},
]


func _add_night_folk() -> void:
	var folk := AreaNPCs.spawn(self, NIGHT_FOLK)
	LoneCoveFolk.give_rod(folk[0], SEA_Y)
	LoneCoveFolk.lantern(self, Vector3(-12.3, 0.63, -3.55))


func _start() -> void:
	if OS.get_cmdline_user_args().has("--skip-intro") or flags.get("woke_up", false):
		fade.color.a = 0.0
		flags["woke_up"] = true
		player.frozen = false
	else:
		_intro()


## The beach chair: once Tenturong has left, [E] Sleep plays "sleep_chair"
## from the dialogue file (which ends with @ sleep_until_morning).
func _add_sleep_spot() -> void:
	var chair := beach.find_child("chair_sling*", true, false) as Node3D
	if chair == null:
		push_warning("No chair_sling in the beach model: no sleep spot")
		return
	var spot := StorySpot.new()
	spot.name = "SleepSpot"
	spot.prompt = "Sleep"
	spot.block = "sleep_chair"
	spot.needs = "tenturong_left, !slept"
	add_child(spot)
	spot.global_position = (chair as MeshInstance3D).global_transform * (chair as MeshInstance3D).get_aabb().get_center() if chair is MeshInstance3D else chair.global_position


## The front fog on the cliff top leads on to the Green District, but only
## after Joshpyn has slept (it's the next morning there). Before that the
## dialogue block "fog_not_yet" plays and he steps back.
func _on_city_exit(body: Node3D) -> void:
	if body != player or busy:
		return
	if not flags.get("slept", false):
		player.global_position += Vector3(0, 0, -1.2)   # step back out of the fog
		player.velocity = Vector3.ZERO
		if dialogue.blocks.has("fog_not_yet"):
			await play_block("fog_not_yet")
		return
	player.frozen = true
	GameState.change_area("res://scenes/overgrown_1.tscn", "from_beach", "The Green District")

func _setup_beach() -> void:
	PS1Materials.apply(beach)
	for n in beach.find_children("*", "Light3D", true, false):
		n.queue_free()   # our own lights below are tuned for Godot
	for mi: MeshInstance3D in beach.find_children("*", "MeshInstance3D", true, false):
		var base := mi.name.get_slice(".", 0)
		if base in TRIMESH:
			mi.create_trimesh_collision()
			Surfaces.tag(mi)
		elif base in CONVEX:
			mi.create_convex_collision(true, true)
			Surfaces.tag(mi)
		if base == "stair_ramp":
			mi.visible = false   # only there so you can walk up the stairs
		if base == "beach_ball":
			_make_ball.call_deferred(mi)
		if base.begins_with("foam_"):
			_foam.append(mi)
			_foam_z.append(mi.position.z)


## The beach ball becomes a physics ball you can kick (see beach_ball.gd).
func _make_ball(mi: MeshInstance3D) -> void:
	var ball := BeachBall.new()
	var at := mi.global_position
	add_child(ball)
	ball.global_position = at
	mi.get_parent().remove_child(mi)
	ball.add_child(mi)
	mi.transform = Transform3D.IDENTITY
	ball.setup(mi)


## Walls you can't see: the deep-water line (found by feeling along the sea
## floor), the two ends of the beach and the back of the cliff top.
func _build_walls() -> void:
	var space := get_world_3d().direct_space_state
	var walls := StaticBody3D.new()
	walls.name = "InvisibleWalls"
	walls.collision_layer = WALL_LAYER
	walls.collision_mask = 0
	add_child(walls)
	var add := func(center: Vector3, size: Vector3) -> void:
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = size
		c.shape = b
		c.position = center
		walls.add_child(c)
	# deep water: walk out from the beach until the water would be too deep
	for i in 68:
		var x := -33.5 + i
		var z := -3.0
		while z > -16.0:
			var q := PhysicsRayQueryParameters3D.create(Vector3(x, 10, z), Vector3(x, -10, z), 1)
			var hit := space.intersect_ray(q)
			if hit and hit.position.y < SEA_Y - MAX_WADE_DEPTH:
				break
			z -= 0.1
		add.call(Vector3(x, 0.5, z - 0.3), Vector3(1.05, 6.0, 0.6))
	add.call(Vector3(-34.5, 2.0, 12.0), Vector3(1.0, 12.0, 70.0))   # left end
	add.call(Vector3(34.5, 2.0, 12.0), Vector3(1.0, 12.0, 70.0))    # right end
	add.call(Vector3(0.0, 6.0, 44.0), Vector3(70.0, 12.0, 1.0))     # back of the cliff top
	# warm light from the tiki torches at the bottom of the stairs
	for x in ([-6.6, -3.4] if torches_lit else []):
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, 10, 11.5), Vector3(x, -10, 11.5), 1)
		var hit := space.intersect_ray(q)
		var l := OmniLight3D.new()
		l.light_color = Color(1, 0.62, 0.3)
		l.light_energy = 1.3
		l.omni_range = 5.0
		l.position = Vector3(x, (hit.position.y if hit else 0.0) + 1.7, 11.5)
		add_child(l)


func _area_process(delta: float) -> void:
	_t += delta
	# bonfire flicker, stepped so it feels low-framerate
	var step := floorf(_t * 12.0)
	if fire_light:
		fire_light.light_energy = _fire_base * (0.85 + 0.15 * sin(step * 1.7) * sin(step * 0.63 + 1.0))
	# foam lines lap in and out
	for i in _foam.size():
		_foam[i].position.z = _foam_z[i] + sin(_t * 0.8 + i * 1.3) * 0.25

func _intro() -> void:
	# first-person opening; everything it does is driven by the "intro" block
	# in the dialogue file (its @ lines are handled in scripts/cues.gd)
	items_label.hide()
	bead_hud.hide()
	cues.begin_first_person()
	await play_block("intro")
	cues.end_first_person()   # safety net if the block forgot "@ stand_up"
	items_label.show()
	bead_hud.show()
