extends "res://scripts/beach_area.gd"
## Lone Cove the next morning (Joshpyn slept on the beach chair). Same beach
## as the night, in daylight. The Green District militia (a fox corporal and a
## squirrel private) block the cliff stairs until Joshpyn pays a fine of one
## gold sea shell for sleeping on the beach. The only gold shell around keeps
## popping into the sand, and ends up with the goldfish, who makes Joshpyn win
## it in a shell game (three right in a row; a wrong guess gets him shocked by
## the eels).
##
## Story flags (all also usable in the dialogue file, beach_day.txt):
##   woke_day            the morning wake-up has played
##   fined               the soldiers stopped him at the stairs
##   shell_hop_1..4      how far the gold shell has hopped
##   goldfish_has_shell  the shell reached the goldfish
##   won_shell_game      three in a row: the goldfish hands it over
##   bought_gold_shell   or Joshpyn bought it off him for 50 beads instead
##   has_gold_shell      it's in Joshpyn's items
##   paid_fine           the soldiers took it and stepped aside
##   won_moat            the Beach Kid's moat game was won (after "@ moat_game")
##   built_moat          her sandcastle has its moat (stays dug for the day)
##   has_pink_shell      her prize; the walrus swaps it for a jawbreaker
##   gave_jawbreaker     the stork got the jawbreaker and waded out of the fish's way:
##                       the fisherman lends Joshpyn a rod ("@ fishing")
##   fish_caught         how many fish he's caught (a number); fish_<id> per fish

@onready var corporal: NPC = $Corporal
@onready var private: NPC = $Private
@onready var goldfish: NPC = $Goldfish
@onready var shell_game: ShellGame = $ShellGame
@onready var gold_shell: HoppingShell = $GoldShell

const SHELL_ITEM := "Gold Sea Shell"
const SHELL_DESC := "(PLACEHOLDER) A sea shell made of real gold. Won fair and square from Bubbly Guppo. The soldiers want it as a fine."
const SHELL_ICON := preload("res://assets/props/gold_shell/icon_gold_shell.png")

## Where the soldiers stand once they've been paid (either side of the stairs).
const CORPORAL_ASIDE := Vector3(-7.4, 0, 10.2)
const PRIVATE_ASIDE := Vector3(-2.6, 0, 10.2)
## Where he's sent back to if he sneaks round them before paying.
const STAIRS_FRONT := Vector3(-5, 0, 8.2)

var _held_shell: Node3D   # the shell in the goldfish's eel's mouth
var _eel_faces: Dictionary = {}
var _eel_mats: Array[ShaderMaterial] = []
var _flash: ColorRect
var _eel: EelSpeaker   # "Eel:" lines in the dialogue file


func _area_setup() -> void:
	torches_lit = false
	$Sun.basis = Basis.looking_at(Vector3(0.3, -0.75, 0.55))   # high over the sea
	_setup_beach()
	$CityExit.body_entered.connect(_on_city_exit)
	$StairsCheckpoint.body_entered.connect(_on_checkpoint)
	$StairFoot.body_entered.connect(_on_stair_foot)
	gold_shell.reached_goldfish.connect(_on_shell_reached_goldfish)
	_flash = ColorRect.new()
	_flash.color = Color(1, 0.97, 0.7, 0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	$UI.add_child(_flash)
	$UI.move_child(_flash, 0)


func _area_ambience() -> void:
	Sound.ambience("res://assets/audio/ambience/waves_loop.ogg", -4.0)


## The eels can talk too ("Eel [happy]: ..."), with an eel-face portrait.
func _speakers() -> Dictionary:
	var s := super()
	if _eel:
		s["eel"] = _eel
	return s


func _area_after_ground() -> void:
	for n: Node3D in [corporal, private, goldfish, shell_game]:
		_snap_to_ground(n)
	_setup_goldfish()
	_eel = EelSpeaker.new()
	_eel.name = "EelSpeaker"
	_eel.area = self
	_eel.fish = goldfish.model
	goldfish.add_child(_eel)
	_add_burnt_bonfire()
	gold_shell.setup(_ground_y)
	for n: NPC in [corporal, private, goldfish]:
		n.rest()
	if flags.get("paid_fine", false):
		_soldiers_aside(true)
	_hold_shell(flags.get("goldfish_has_shell", false) and not flags.get("won_shell_game", false) \
			and not flags.get("bought_gold_shell", false))
	_build_walls()
	_add_townsfolk()
	if flags.get("built_moat", false):
		_build_moat()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--area-capture="):
			add_child(load("res://scripts/area_capture.gd").new())


# ------------------------------------------------------------ townsfolk

## Beachgoers (see AreaNPCs). Names are placeholders: Tenzin names them in
## dialogue/beach_day.txt and here (the name plate = the speaker name there).
const TOWNSFOLK := [
	# sitting on the edge of the lifeguard tower's deck, watching the swimmers
	{"id": "sea-lion", "name": "Lifeguard", "x": 13.5, "z": -1.3, "look": [13.5, -9.0], "anim": "lookout",
		"talk_anim": "ledge", "turn": false, "at_y": 1.39},
	# fishing from the beached rowboat's bench
	{"id": "pelican", "name": "Fisherman", "x": -12.74, "z": -3.75, "look": [-12.74, -10.0], "anim": "fish",
		"talk_anim": "fish", "turn": false, "at_y": 0.63},
	# behind his stand (built in _add_townsfolk), wiping the counter
	{"id": "walrus", "name": "Snack Vendor", "x": -10.5, "z": 9.0, "look": [-5.0, 6.0], "anim": "sweep"},
	# sat by the sandcastle, patting it into shape
	{"id": "penguin", "name": "Beach Kid", "x": -0.5, "z": -1.2, "look": [-1.6, -1.2], "anim": "dig",
		"talk_anim": "sit"},
	# the volleyball pair: placed by the Volleyball node (see _add_townsfolk)
	{"id": "flamingo", "name": "Spiker", "x": 2.0, "z": 9.0, "anim": "idle"},
	{"id": "kangaroo", "name": "Surfer", "x": 6.0, "z": 9.0, "anim": "idle"},
	# wading in the shallows right where the fish are, scaring them off (and
	# eating any that come close). The jawbreaker gets him out of the water.
	{"id": "stork", "name": "Stork", "x": STORK_WADING.x, "z": STORK_WADING.z,
		"look": [STORK_WADING.x - 0.5, STORK_WADING.z - 5.0], "anim": "watch"},
]
## The stork: in the water before the jawbreaker, on the sand after it.
const STORK_WADING := Vector3(-9.2, 0, -6.9)
const STORK_ASHORE := Vector3(-8.4, 0, -0.6)
## Middle of the volleyball net. The court runs east-west between the shell's
## trail and the cliff.
const VOLLEYBALL_AT := Vector3(4.2, 0, 9.0)


func _add_townsfolk() -> void:
	var folk := AreaNPCs.spawn(self, TOWNSFOLK)
	LoneCoveFolk.give_rod(folk[1], SEA_Y)
	var v := folk[2].global_position
	var f := Vector3(TOWNSFOLK[2].look[0], 0, TOWNSFOLK[2].look[1]) - Vector3(v.x, 0, v.z)
	LoneCoveFolk.snack_stand(self, v + f.normalized() * 0.3, f)
	var vb := Volleyball.new()
	vb.name = "Volleyball"
	add_child(vb)
	vb.global_position = Vector3(VOLLEYBALL_AT.x, _ground_y(VOLLEYBALL_AT), VOLLEYBALL_AT.z)
	vb.setup(self, folk[4], folk[5])
	_stork = folk[6]
	if flags.get("gave_jawbreaker", false):
		_place_stork_ashore()


## Screenshot tour for scripts/area_capture.gd (dev only).
func capture_plan() -> Dictionary:
	return {
		"cams": [
			["cam_volleyball", Vector3(4.2, 3.2, 1.5), Vector3(4.2, 1.2, 9.0)],
			["cam_lifeguard", Vector3(16.0, 2.2, -3.4), Vector3(13.5, 1.3, -1.6)],
			["cam_fisherman", Vector3(-10.0, 1.7, -2.6), Vector3(-12.7, 0.8, -4.0)],
			["cam_fisherman_side", Vector3(-9.8, 1.2, -5.0), Vector3(-12.7, 0.8, -4.0)],
			["cam_beach_kid", Vector3(0.9, 1.2, -2.8), Vector3(-0.7, 0.3, -1.2)],
			["cam_snack_stand", Vector3(-6.8, 2.0, 7.0), Vector3(-10.3, 1.0, 8.8)],
			["cam_beach_west", Vector3(2, 5, -3), Vector3(-10, 0.5, 3)],
			["cam_beach_east", Vector3(4, 4, 2), Vector3(13, 0.5, -2)],
		],
		"views": [],
	}


func _start() -> void:
	if flags.get("woke_day", false) or OS.get_cmdline_user_args().has("--skip-intro"):
		flags["woke_day"] = true
		fade.color.a = 0.0
		player.frozen = false
		return
	# morning: comes up from black on the beach chair
	fade.color.a = 1.0
	player.frozen = true
	if dialogue.blocks.has("morning"):
		await play_block("morning")
	flags["woke_day"] = true
	if fade.color.a > 0.0:
		var t := create_tween()
		t.tween_property(fade, "color:a", 0.0, 1.0)
		await t.finished


## The item close-up from "@ get_gold_shell" stays up until the conversation ends.
func play_block(block_name: String) -> void:
	await super(block_name)
	showcase.hide()


func _ground_y(p: Vector3) -> float:
	var from := Vector3(p.x, 20, p.z)
	var ex: Array[RID] = [player.get_rid()]
	for b in shell_game.find_children("*", "CollisionObject3D", true, false):
		ex.append(b.get_rid())
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 40, 1, ex)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position.y if hit else p.y


# ------------------------------------------------------------ the soldiers

## Walking up to the stairs the first time: the soldiers stop him.
func _on_checkpoint(body: Node3D) -> void:
	if body != player or busy or flags.get("paid_fine", false) or flags.get("fined", false):
		return
	if not dialogue.blocks.has("soldiers_stop"):
		return
	player.velocity = Vector3.ZERO
	corporal.attend(player)
	private.attend(player)
	player.face_towards(corporal.global_position)
	rig.frame_conversation(player, corporal)
	await play_block("soldiers_stop")
	flags["fined"] = true
	rig.end_conversation()
	corporal.rest()
	private.rest()


## Sneaking round behind the soldiers to the foot of the stairs: until the
## fine is paid they stop him (the first time, with the whole fine talk) and
## send him back out in front of them. The StairBlock wall on the bottom steps
## catches anything this misses.
func _on_stair_foot(body: Node3D) -> void:
	if body != player or busy or flags.get("paid_fine", false):
		return
	busy = true
	player.frozen = true
	player.velocity = Vector3.ZERO
	corporal.attend(player)
	private.attend(player)
	player.face_towards(corporal.global_position)
	busy = false
	if not flags.get("fined", false) and dialogue.blocks.has("soldiers_stop"):
		await play_block("soldiers_stop")
		flags["fined"] = true
	elif dialogue.blocks.has("soldiers_sneak"):
		await play_block("soldiers_sneak")
	busy = true
	player.frozen = true
	await _walk_player_to(STAIRS_FRONT)
	player.face_towards(corporal.global_position)
	corporal.rest()
	private.rest()
	busy = false
	player.frozen = false


## The front gate (the fog on the cliff top) stays shut until the fine is paid,
## however he got up there.
func _on_city_exit(body: Node3D) -> void:
	if body == player and not busy and not flags.get("paid_fine", false):
		player.global_position = Vector3(STAIRS_FRONT.x, _ground_y(STAIRS_FRONT) + 0.6, STAIRS_FRONT.z)
		player.velocity = Vector3.ZERO
		if dialogue.blocks.has("soldiers_sneak"):
			await play_block("soldiers_sneak")
		return
	super(body)


## "@ soldiers_step_aside": they move off the stairs and let him through.
func cue_soldiers_step_aside(_args: Array) -> void:
	flags["paid_fine"] = true
	await _soldiers_aside(false)


func _soldiers_aside(instant: bool) -> void:
	$StairBlock.queue_free()
	var moves := [[corporal, CORPORAL_ASIDE], [private, PRIVATE_ASIDE]]
	if instant:
		for m in moves:
			var n: NPC = m[0]
			n.global_position = Vector3(m[1].x, _ground_y(m[1]), m[1].z)
			n.model.rotation.y = 0.0
		return
	var froms: Array[Vector3] = [corporal.global_position, private.global_position]
	for i in 2:
		var n: NPC = moves[i][0]
		var to: Vector3 = moves[i][1]
		n.model.rotation.y = atan2(to.x - froms[i].x, to.z - froms[i].z) - n.rotation.y
		n.model.play_anim("walk")
	var steps := 12
	for s in range(1, steps + 1):
		for i in 2:
			var n: NPC = moves[i][0]
			var p := froms[i].lerp(moves[i][1], float(s) / steps)
			p.y = _ground_y(p)
			n.global_position = p
		await get_tree().create_timer(0.1, false).timeout
	for i in 2:
		var n: NPC = moves[i][0]
		n.face_towards(player.global_position)
		n.model.play_anim("idle")
	await get_tree().create_timer(0.3, false).timeout


# ------------------------------------------------------------ the goldfish

func _setup_goldfish() -> void:
	for mi: MeshInstance3D in goldfish.find_children("*", "MeshInstance3D", true, false):
		if mi.name.begins_with("HeadBowl") or mi.name.begins_with("HeadWaterBack"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mesh := mi.mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			if m and m.resource_name.begins_with("EelFace"):
				m = m.duplicate()
				mi.set_surface_override_material(i, m)
				_eel_mats.append(m)
	for e in ["neutral", "happy", "angry", "surprised"]:
		var p := "res://assets/characters/goldfish/eel_faces/eel_face_%s.png" % e
		if ResourceLoader.exists(p):
			_eel_faces[e] = load(p)
	# the shell he holds in his right eel's mouth
	var skel := goldfish.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel and skel.find_bone("handeel_r_2") >= 0:
		var att := BoneAttachment3D.new()
		skel.add_child(att)
		att.bone_name = "handeel_r_2"
		_held_shell = GoldShell.make(0.9)
		att.add_child(_held_shell)
		_held_shell.position = Vector3(0, 0.07, 0.02)
		_held_shell.rotation = Vector3(deg_to_rad(80), 0, 0)
	else:
		_held_shell = GoldShell.make(0.9)
		goldfish.add_child(_held_shell)
		_held_shell.position = Vector3(0.36, 0.42, 0.3)


func _hold_shell(on: bool) -> void:
	if _held_shell:
		_held_shell.visible = on


func set_eel_faces(e: String) -> void:
	if not _eel_faces.has(e):
		return
	for m in _eel_mats:
		m.set_shader_parameter("albedo_tex", _eel_faces[e])
		m.set_shader_parameter("has_albedo_tex", true)


## The last hop: the shell pops up at the goldfish's feet and an eel snaps it up.
func _on_shell_reached_goldfish() -> void:
	busy = true
	player.frozen = true
	var fwd := goldfish.model.global_basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	var at := goldfish.global_position + fwd * 0.75 + fwd.cross(Vector3.UP) * -0.35
	at.y = _ground_y(at)
	player.face_towards(goldfish.global_position)
	await gold_shell.surface_at(at)
	# Joshpyn chases after it, up to the goldfish's crate
	await _walk_player_to(shell_game.global_transform * Vector3(-0.9, 0, 0.9))
	rig.frame_conversation(player, goldfish)
	await get_tree().create_timer(0.5, false).timeout
	set_eel_faces("happy")
	Sound.play("shell_pop", 0.0, 2.0)
	gold_shell._gone()
	_hold_shell(true)
	flags["goldfish_has_shell"] = true
	await get_tree().create_timer(0.4, false).timeout
	set_eel_faces("neutral")
	busy = false
	if dialogue.blocks.has("shell_reaches_goldfish"):
		await play_block("shell_reaches_goldfish")
	else:
		player.frozen = false
	rig.end_conversation()


## Joshpyn hop-walks to `to` by himself (cutscenes).
func _walk_player_to(to: Vector3) -> void:
	var from := player.global_position
	var d := to - from
	d.y = 0
	var steps := int(d.length() / 0.14)
	if steps < 1:
		return
	player.face_towards(to)
	player.model.hold_pose = true
	player.model.play_anim("walk")
	for i in range(1, steps + 1):
		var p := from.lerp(to, float(i) / steps)
		p.y = _ground_y(p) + 0.05
		player.global_position = p
		await get_tree().create_timer(1.0 / 30.0, false).timeout
	player.model.hold_pose = false
	player.model.play_anim("idle")
	player.velocity = Vector3.ZERO


## "@ shell_game": the goldfish puts the shell on the crate and the game runs.
## Switches on won_shell_game if Joshpyn got three in a row.
func cue_shell_game(_args: Array) -> void:
	# Joshpyn steps up to the left end of the crate (out of the game camera's way)
	var spot := shell_game.global_transform * Vector3(-0.85, 0, 0.15)
	spot.y = _ground_y(spot) + 0.05
	player.global_position = spot
	player.velocity = Vector3.ZERO
	player.face_towards(shell_game.global_position)
	goldfish.face_towards(shell_game.global_transform * Vector3(0, 0, 2))
	_hold_shell(false)
	var won := await shell_game.play()
	flags["won_shell_game"] = won
	_hold_shell(not won)


## "@ eel_face happy": the eels' faces (neutral, happy, angry, surprised). The
## dialogue box stays open for it, so it can go between an eel's lines.
func cue_eel_face(args: Array) -> void:
	set_eel_faces(args[0] if args.size() else "neutral")


## "@ eel_shock": the eels zap Joshpyn.
func cue_eel_shock(_args: Array) -> void:
	set_eel_faces("happy")
	var bolts := MeshInstance3D.new()
	var im := ImmediateMesh.new()
	bolts.mesh = im
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.95, 0.45)
	mat.no_depth_test = true
	bolts.material_override = mat
	add_child(bolts)
	var skel := goldfish.find_child("Skeleton3D", true, false) as Skeleton3D
	var body: Node3D = player.model.get_child(0)
	var home := body.position
	player.model.set_expression("surprised")
	player.model.play_anim("fight")
	Sound.play("zap")
	for f in 24:
		var tips: Array[Vector3] = []
		for b in ["handeel_l_2", "handeel_r_2"]:
			var i := skel.find_bone(b) if skel else -1
			if i >= 0:
				tips.append(skel.global_transform * skel.get_bone_global_pose(i).origin)
			else:
				tips.append(goldfish.global_position + Vector3(0, 0.45, 0))
		var target := player.global_position + Vector3(0, 0.55, 0)
		im.clear_surfaces()
		im.surface_begin(Mesh.PRIMITIVE_LINES)
		for tip in tips:
			_bolt(im, tip, target)
			_bolt(im, tip, target + Vector3(randf_range(-0.2, 0.2), randf_range(-0.2, 0.3), randf_range(-0.2, 0.2)))
		im.surface_end()
		bolts.visible = f % 3 != 2
		_flash.color.a = 0.55 if f % 4 < 2 else 0.0
		body.position = home + Vector3(randf_range(-0.04, 0.04), randf_range(0.0, 0.05), randf_range(-0.04, 0.04))
		if f == 12:
			Sound.play("zap", 0.1)
		await get_tree().create_timer(1.0 / 15.0, false).timeout
	bolts.queue_free()
	_flash.color.a = 0.0
	body.position = home
	player.model.play_anim("idle")
	set_eel_faces("neutral")
	await get_tree().create_timer(0.3, false).timeout


func _bolt(im: ImmediateMesh, a: Vector3, b: Vector3) -> void:
	var prev := a
	var n := 7
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / n)
		if i < n:
			p += Vector3(randf_range(-0.09, 0.09), randf_range(-0.09, 0.09), randf_range(-0.09, 0.09))
		for o in [Vector3.ZERO, Vector3(0, 0.012, 0), Vector3(0.01, 0, 0.01)]:   # chunkier lines
			im.surface_add_vertex(prev + o)
			im.surface_add_vertex(p + o)
		prev = p


## "@ get_gold_shell": the goldfish hands it over; it goes in Joshpyn's items.
func cue_get_gold_shell(_args: Array) -> void:
	_hold_shell(false)
	var model := Node3D.new()
	var mesh := GoldShell.make(1.0)
	model.add_child(mesh)
	showcase.show_item(model, Vector3(deg_to_rad(50), 0, 0))
	model.free()
	Sound.play("pickup")
	inventory.append({"name": SHELL_ITEM, "description": SHELL_DESC, "icon": SHELL_ICON})
	_update_items()
	flags["has_gold_shell"] = true
	await get_tree().create_timer(0.6, false).timeout


# ------------------------------------------------------------ the Beach Kid's moat

## The middle of her sandcastle (castle_base in the beach model).
const SANDCASTLE_AT := Vector3(-1.6, 0, -1.2)
const PINK_SHELL_ITEM := "Pink Shell"
const PINK_SHELL_DESC := "(PLACEHOLDER) A little pink shell from the Beach Kid, for digging her moat. The walrus at the snack stand has his eye on it."
const PINK_SHELL_ICON := preload("res://assets/props/pink_shell/icon_pink_shell.png")


var _moat_auto_failed := false   # dev autopilot only

## "@ moat_game": the moat game (scripts/moat_game.gd). Switches on won_moat if
## all three rounds are done. A retry carries on from the round that went wrong.
func cue_moat_game(_args: Array) -> void:
	var g := MoatGame.new()
	g.name = "MoatGame"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--moat-auto="):   # dev autopilot: --moat-auto=speed[,fail_round]
			var v := a.get_slice("=", 1).split(",")
			g.auto_speed = float(v[0])
			if v.size() > 1 and not _moat_auto_failed:
				g.auto_fail_round = int(v[1]) - 1   # only on the first go
				_moat_auto_failed = true
	add_child(g)
	var done: int = await g.play(int(flags.get("moat_round", 0)))
	g.queue_free()
	var won := done >= MoatGame.ROUNDS
	flags["won_moat"] = won
	flags["moat_round"] = 0 if won else done
	if won and not flags.get("built_moat", false):
		flags["built_moat"] = true
		_build_moat()


## "@ get_pink_shell": her prize goes into Joshpyn's items (has_pink_shell).
func cue_get_pink_shell(_args: Array) -> void:
	var model := Node3D.new()
	model.add_child(GoldShell.make(1.0, GoldShell.PINK))
	showcase.show_item(model, Vector3(deg_to_rad(50), 0, 0))
	model.free()
	Sound.play("pickup")
	inventory.append({"name": PINK_SHELL_ITEM, "description": PINK_SHELL_DESC, "icon": PINK_SHELL_ICON})
	_update_items()
	flags["has_pink_shell"] = true
	await get_tree().create_timer(0.6, false).timeout


## The finished moat round her sandcastle: a ring of dark wet sand with sea
## water in it, following the ground.
func _build_moat() -> void:
	if has_node("Moat"):
		return
	var root := Node3D.new()
	root.name = "Moat"
	add_child(root)
	var c := SANDCASTLE_AT
	# [radius x, radius z, width, height above the sand, colour]
	for layer in [[0.7, 0.6, 0.24, 0.012, Color(0.6, 0.47, 0.32)], [0.7, 0.6, 0.13, 0.022, Color(0.32, 0.62, 0.78)]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 32
		var ring: Array[Vector3] = []
		for i in n + 1:
			var a := TAU * i / n
			var d := Vector3(cos(a) * layer[0], 0, sin(a) * layer[1])
			var k := d.normalized()
			for side in [-0.5, 0.5]:
				var p: Vector3 = c + d + k * layer[2] * side
				p.y = _ground_y(p) + layer[3]
				ring.append(p)
		for i in n:
			var a0 := ring[i * 2]
			var a1 := ring[i * 2 + 1]
			var b0 := ring[i * 2 + 2]
			var b1 := ring[i * 2 + 3]
			for v in [a0, b0, a1, a1, b0, b1]:
				st.add_vertex(v)
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := ShaderMaterial.new()
		m.shader = PS1Materials.CUTOUT   # two-sided
		m.set_shader_parameter("albedo_color", layer[4])
		if layer[3] > 0.02:
			m.set_shader_parameter("emission_color", Color(0.2, 0.45, 0.6))
			m.set_shader_parameter("emission_energy", 0.3)
		mi.material_override = m
		root.add_child(mi)


# ------------------------------------------------------------ last night's bonfire

## Where Tenturong's bonfire was on the night beach (FireLight in main.tscn).
const BONFIRE_AT := Vector3(-0.4, 0, 0.2)

## What's left of last night's fire: a patch of grey ash, charred logs that
## have collapsed inward, the ring of stones, a few embers and a thin wisp of smoke.
func _add_burnt_bonfire() -> void:
	var root := Node3D.new()
	root.name = "BurntBonfire"
	add_child(root)
	root.global_position = Vector3(BONFIRE_AT.x, _ground_y(BONFIRE_AT), BONFIRE_AT.z)
	var mat := func(c: Color, emit := 0.0) -> ShaderMaterial:
		var m := ShaderMaterial.new()
		m.shader = PS1Materials.OPAQUE
		m.set_shader_parameter("albedo_color", c)
		if emit > 0.0:
			m.set_shader_parameter("emission_color", c)
			m.set_shader_parameter("emission_energy", emit)
		return m
	# ash: a low, wide, many-sided disc, darker in the middle
	for k in 2:
		var ash := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.5 - k * 0.22
		cy.bottom_radius = cy.top_radius + 0.04
		cy.height = 0.03
		cy.radial_segments = 9
		cy.rings = 1
		ash.mesh = cy
		ash.position.y = 0.012 + k * 0.012
		ash.material_override = mat.call(Color(0.44, 0.42, 0.4) if k == 0 else Color(0.2, 0.19, 0.18))
		root.add_child(ash)
	# charred logs, burnt short and slumped into the middle
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for k in 4:
		var log := MeshInstance3D.new()
		var lc := CylinderMesh.new()
		lc.top_radius = 0.05
		lc.bottom_radius = 0.065
		lc.height = rng.randf_range(0.42, 0.6)
		lc.radial_segments = 5
		lc.rings = 1
		log.mesh = lc
		var a := k * PI / 2.0 + rng.randf_range(-0.3, 0.3)
		log.position = Vector3(cos(a) * 0.17, 0.07, sin(a) * 0.17)
		log.rotation = Vector3(0, -a, deg_to_rad(80))   # lying down, pointing at the middle
		log.material_override = mat.call(Color(0.13, 0.1, 0.09))
		root.add_child(log)
		# the burnt-white tip of each log
		var tip := MeshInstance3D.new()
		var tc := CylinderMesh.new()
		tc.top_radius = 0.045
		tc.bottom_radius = 0.05
		tc.height = 0.06
		tc.radial_segments = 5
		tc.rings = 1
		tip.mesh = tc
		tip.position = Vector3(0, -lc.height / 2.0, 0)
		tip.material_override = mat.call(Color(0.62, 0.6, 0.56))
		log.add_child(tip)
	# the stone ring (same spot as the night's fire stones)
	for k in 7:
		var st := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = rng.randf_range(0.09, 0.13)
		sm.height = sm.radius * 1.3
		sm.radial_segments = 6
		sm.rings = 3
		st.mesh = sm
		var a := k * TAU / 7.0
		st.position = Vector3(cos(a) * 0.58, 0.04, sin(a) * 0.58)
		st.rotation.y = rng.randf() * TAU
		st.material_override = mat.call(Color(0.42, 0.4, 0.38).lerp(Color(0.25, 0.23, 0.22), rng.randf() * 0.5))
		root.add_child(st)
	# a few embers still glowing in the ash
	for k in 4:
		var em := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.035, 0.02, 0.035)
		em.mesh = b
		em.position = Vector3(rng.randf_range(-0.12, 0.12), 0.035, rng.randf_range(-0.12, 0.12))
		em.material_override = mat.call(Color(1.0, 0.45, 0.15), 1.5)
		root.add_child(em)
	# a thin grey wisp of smoke drifting up
	var smoke := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.1, 0.1)
	var sm_mat := StandardMaterial3D.new()
	sm_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm_mat.vertex_color_use_as_albedo = true
	q.material = sm_mat
	smoke.mesh = q
	smoke.amount = 10
	smoke.lifetime = 3.0
	smoke.direction = Vector3.UP
	smoke.spread = 8.0
	smoke.initial_velocity_min = 0.25
	smoke.initial_velocity_max = 0.4
	smoke.gravity = Vector3(0.08, 0.05, 0.02)
	smoke.scale_amount_min = 0.8
	smoke.scale_amount_max = 1.6
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.75, 0.75, 0.75, 0.0), Color(0.75, 0.75, 0.75, 0.5), Color(0.85, 0.85, 0.85, 0.0)])
	g.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	smoke.color_ramp = g
	smoke.position.y = 0.1
	root.add_child(smoke)
	# you walk round it, like the fire at night
	var body := StaticBody3D.new()
	body.collision_layer = 2
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.62
	shape.height = 0.5
	cs.shape = shape
	cs.position.y = 0.25
	body.add_child(cs)
	root.add_child(body)


# ------------------------------------------------------------ the stork and the fishing

## Where Joshpyn stands to fish: the sand by the rowboat, just short of the water
## (the sea starts around z -6.5 here). He casts out to sea (-z).
const FISH_SPOT := Vector3(-10.3, 0, -5.6)
const FISH_DIR := Vector3(0.12, 0, -1)
## How Joshpyn holds the rod (model space, +Z = in front of him): out over the water.
const ROD_DIR := Vector3(0.05, 0.4, 1.0)

var _stork: NPC
var _stork_candy: Node3D


func _place_stork_ashore() -> void:
	var p := STORK_ASHORE
	p.y = _ground_y(p)
	_stork.global_position = p
	var look := _stork.get_node_or_null(_stork.rest_facing) as Node3D
	if look:
		look.global_position = p + Vector3(-1.5, 0, -2.0)
	_stork.rest_anim = "idle"
	_stork.rest()
	_give_stork_candy()


## The jawbreaker, held in his open beak (StorkBeak cuts his beak in two and
## hinges the bottom half open round it). It rides on his head bone, so it
## stays in his beak whatever his head is doing.
const STORK_CANDY_R := 0.06
var _stork_beak: StorkBeak

func _give_stork_candy(animate := false) -> void:
	if _stork_candy and is_instance_valid(_stork_candy):
		if _stork_beak and not animate:
			_stork_beak.set_open()
		return
	_stork_candy = MeshInstance3D.new()
	_stork_candy.name = "StorkJawbreaker"
	var sm := SphereMesh.new()
	sm.radius = STORK_CANDY_R
	sm.height = STORK_CANDY_R * 2.0
	sm.radial_segments = 8
	sm.rings = 4
	_stork_candy.mesh = sm
	var img := Image.create(4, 4, false, Image.FORMAT_RGB8)
	var cols := [Color8(240, 80, 110), Color8(255, 200, 70), Color8(90, 190, 240), Color8(130, 220, 120)]
	for y in 4:
		for x in 4:
			img.set_pixel(x, y, cols[(x + y) % 4])
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_stork_candy.material_override = m
	_stork.add_child(_stork_candy)
	PS1Materials.apply(_stork_candy)
	_stork_beak = StorkBeak.fit(_stork.model, _stork_candy, STORK_CANDY_R)
	if _stork_beak == null:
		push_warning("stork: couldn't find his beak; the jawbreaker floats in front of his face")
		_stork_candy.top_level = true
		var cm := _stork.model as CharacterModel
		_stork_candy.global_position = cm.face_point() + cm.face_forward() * 0.24 + Vector3(0, -0.16, 0)
	elif animate:
		await _stork_beak.open()
	else:
		_stork_beak.set_open()


## "@ stork_leaves": with the jawbreaker in his beak he wades out of the water
## and stands on the sand, out of the fish's way.
func cue_stork_leaves(_args: Array) -> void:
	# he opens his beak, the jawbreaker goes in, a moment to enjoy it
	await _give_stork_candy(true)
	Sound.play("pickup", 0.0, -6.0)
	await get_tree().create_timer(0.6, false).timeout
	if not is_inside_tree():
		return
	var from := _stork.global_position
	var to := STORK_ASHORE
	to.y = _ground_y(to)
	_stork.face_towards(to)
	_stork.model.play_anim("walk")
	var steps := int(from.distance_to(to) / 0.06)
	for i in range(1, steps + 1):
		if not is_inside_tree():
			return
		var p := from.lerp(to, float(i) / steps)
		p.y = _ground_y(p)
		_stork.global_position = p
		await get_tree().create_timer(1.0 / 30.0, false).timeout
	_place_stork_ashore()
	await get_tree().create_timer(0.3, false).timeout


var _fish_auto_done := false   # dev autopilot only

## "@ fishing": Joshpyn takes the fisherman's spare rod to the water's edge and
## fishes (scripts/fishing_game.gd) until he puts it down. Every catch is paid
## for in beads straight away. Sets caught_fish if he caught anything this go.
func cue_fishing(_args: Array) -> void:
	var spot := FISH_SPOT
	spot.y = _ground_y(spot) + 0.05
	player.global_position = spot
	player.velocity = Vector3.ZERO
	player.face_towards(spot + FISH_DIR)
	var m := player.model
	NpcPoses.add_to(m)
	m.hold_pose = true
	m.play_anim("rod")
	var tip := LoneCoveFolk.attach_rod(m, "rod", ROD_DIR)
	var line := FishingLine.new()
	line.name = "JoshpynLine"
	add_child(line)
	line.setup(tip, spot + FISH_DIR * 3.0)
	line.cast_out = false
	# a camera over his shoulder, looking out to sea (the meter goes on the right)
	var prev := get_viewport().get_camera_3d()
	var cam := Camera3D.new()
	cam.fov = 55.0
	add_child(cam)
	var side := Vector3(-FISH_DIR.z, 0, FISH_DIR.x).normalized()   # his right
	var back := -FISH_DIR.normalized()
	cam.global_position = spot + back * 2.7 + side * 3.0 + Vector3(0, 1.8, 0)
	cam.look_at(spot + FISH_DIR.normalized() * 5.5 + side * 1.6 + Vector3(0, -0.2, 0))
	cam.current = true
	var g := FishingGame.new()
	g.name = "FishingGame"
	g.line = line
	g.cast_from = spot
	g.cast_dir = FISH_DIR.normalized()
	g.sea_y = SEA_Y
	g.cam = cam
	g.head = player
	g.model = m
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--fish-auto=") and not _fish_auto_done:   # dev autopilot: --fish-auto=skill[,fish_id]
			var v := a.get_slice("=", 1).split(",")
			g.auto_skill = float(v[0])
			if v.size() > 1:
				g.auto_fish = v[1]
			_fish_auto_done = true
	add_child(g)
	var caught: Array[String] = await g.play()
	g.queue_free()
	flags["caught_fish"] = not caught.is_empty()
	# put the rod back
	line.queue_free()
	var hand := m.find_child("RodHand", true, false)
	if hand:
		hand.queue_free()
	if prev:
		prev.current = true
	cam.queue_free()
	m.hold_pose = false
	m.play_anim("idle")
