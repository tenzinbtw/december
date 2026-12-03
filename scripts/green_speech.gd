class_name GreenSpeech
extends Node
## The Green District's opening cutscene (Tenzin, 2026-12-02): the first time
## Joshpyn arrives, the turtle general stands on a stack of crates by the
## fountain and declares victory over the rebels (the militia believes it killed
## them all; it didn't, they're lying low on their roof). Only the district's own
## townsfolk come to listen, and they don't cheer. Plays once (flag heard_speech).
## (v.0043: no rebels on screen, victory speech, soldiers march in down the main
## street from the north, crowd = the Green District's own folk, uneasy.)
##
## The speech itself, and when each camera shot and bit of acting happens, is
## the block "green_speech" in dialogue/green_district.txt, so Tenzin can
## rewrite it and move the shots around without code. The stage directions it
## can use (city_area.gd passes them on to this script):
##
##   @ crowd_gathers        the townsfolk walk up and the soldiers march in, four files
##                          down the main street from the north, wheel round the
##                          fountain, halt and face her
##                          (starts them off; the lines after it carry on meanwhile)
##   @ wait_for_crowd       wait until they're all in place
##   @ shot NAME            cut the camera to one of SHOTS below (it drifts slowly)
##   @ general_pose NAME    what the general does: orate, rally, salute, idle
##   @ soldiers_salute      the ranks stamp to attention and salute
##   @ soldiers_cheer       the ranks punch the air and roar; the townsfolk don't join in
##   @ crowd_disperses      fade out, everyone goes back to what they were doing, and
##                          Joshpyn is free to walk (also happens after the last line)
##
## Hold E / Space / Enter for a second to skip it.
##
## Layout (Godot x, z): the fountain + big tree at (0, -52). The general's crates on
## its east side at PODIUM, facing east down the cross street toward her camp. The
## soldiers in three rows of four in front of her; the townsfolk either side. The
## rebels (and their roof camp) are hidden for the whole scene.

const FLAG := "heard_speech"

const PODIUM := Vector2(4.7, -52.0)
const PODIUM_H := 0.72
const PODIUM_SIZE := Vector2(1.6, 2.2)   # x (depth toward the ranks), z (width)

## Soldier slots: files along z, ranks along x (front rank nearest the general).
const FILES := [-50.3, -52.0, -53.7]
const RANKS := [8.0, 9.5, 11.0, 12.5]
## They march in down the main street from the north (Tenzin, v.0043: a different street
## from the camp's): one column per rank, in lanes on the road, south to WHEEL_Z, across
## the top of the plaza (clear of the fountain and the general's flags) to their rank's
## line, then down it to their place. The column's leader goes to the south-most file.
const MARCH_LANES := [0.5, 1.9, 3.3, 4.7]
const MARCH_FROM := -69.0      # z of each column's leader at the start
const WHEEL_Z := -60.0
const WHEEL_TO_Z := -58.5
const MARCH_SPACING := 1.7
const MARCH_SPEED := 1.6
## Which soldier stands where: one sergeant at the front of the middle file, scouts at the back.
const SOLDIER_IDS := [
	["gasmask-trooper", "gasmask-trooper", "gasmask-trooper", "gasmask-scout"],
	["gasmask-sergeant", "gasmask-trooper", "gasmask-trooper", "gasmask-scout"],
	["gasmask-trooper", "gasmask-trooper", "gasmask-scout", "gasmask-trooper"],
]

## The Green District's own townsfolk come to listen (Tenzin, v.0043: nobody from other
## areas), by their name plate: where they stand, where they walk in from, and how they
## take the soldiers' cheering (nobody cheers: mope = head down, crossed = arms folded,
## watch = staring). They're put back at their jobs afterwards.
const CROWD := [
	{"name": "Gardener", "at": [8.6, -47.2], "from": [8.4, -40.5], "react": "mope"},
	{"name": "Painter", "at": [10.1, -47.5], "from": [10.2, -40.8], "react": "crossed"},
	{"name": "Librarian", "at": [8.5, -56.9], "from": [8.0, -63.5], "react": "crossed"},
	{"name": "Plant Collector", "at": [10.0, -56.5], "from": [10.5, -63.0], "react": "mope"},
]
## Joshpyn at the back of the crowd, south-east corner.
const JOSHPYN_AT := Vector2(13.6, -47.4)

## Camera shots: name -> [eye, look at, drift (moved over DRIFT_TIME), fov].
const DRIFT_TIME := 12.0
const SHOTS := {
	"wide": [Vector3(25.0, 7.0, -50.0), Vector3(6.0, 0.6, -52.0), Vector3(-3.0, -1.0, -1.0), 55.0],
	"march": [Vector3(-0.6, 0.7, -57.4), Vector3(4.0, 1.0, -68.0), Vector3(0.8, 0.0, 0.3), 60.0],
	"general_low": [Vector3(7.4, 0.55, -50.9), Vector3(4.7, 1.55, -52.0), Vector3(0.0, 0.0, -0.6), 50.0],
	"general_close": [Vector3(6.25, 1.58, -51.55), Vector3(4.75, 1.5, -52.0), Vector3(-0.25, 0.0, 0.0), 45.0],
	"over_general": [Vector3(2.7, 2.6, -52.9), Vector3(11.0, 0.7, -51.6), Vector3(0.0, 0.0, 1.0), 55.0],
	"soldiers": [Vector3(6.8, 1.2, -47.8), Vector3(10.5, 1.0, -52.6), Vector3(0.6, 0.0, 0.0), 55.0],
	"front_rank": [Vector3(6.6, 1.0, -49.2), Vector3(8.0, 1.0, -55.0), Vector3(0.0, 0.0, -1.0), 50.0],
	"townsfolk": [Vector3(5.4, 1.3, -49.6), Vector3(9.5, 0.9, -47.2), Vector3(0.0, 0.0, 0.5), 55.0],
	"townsfolk_north": [Vector3(5.4, 1.3, -54.4), Vector3(9.5, 0.9, -56.8), Vector3(0.0, 0.0, -0.5), 55.0],
	"veteran": [Vector3(3.4, 0.7, -47.6), Vector3(2.3, 0.5, -49.2), Vector3(0.0, 0.3, 0.0), 50.0],
	"joshpyn": [Vector3(11.4, 1.0, -46.1), Vector3(13.6, 0.75, -47.4), Vector3(0.0, 0.0, 0.4), 50.0],
	"tree": [Vector3(15.0, 2.0, -60.0), Vector3(0.0, 4.5, -52.0), Vector3(0.0, 1.5, 2.0), 60.0],
}

const SKIP_HOLD := 1.0

var game: Node3D   # the Green District (city_area.gd)
var cam: Camera3D
var _root: Node3D          # podium, flags (freed at the end)
var _people: Array[NPC] = []   # soldiers + crowd spawned for the speech (freed at the end)
var _soldiers: Array[NPC] = []
var _crowd: Array[NPC] = []
var _reacts: Array[String] = []
var _walkers: Array[Dictionary] = []   # {npc, pts: Array[Vector2], i, speed, anim, look}
var _hidden: Array[Node3D] = []        # patrolling soldiers + the rebels kept out of sight
var _moved: Array = []                 # [npc, global position, model yaw] to put back
var _drift: Tween
var _ray := PhysicsRayQueryParameters3D.new()
var _bars: Array[ColorRect] = []
var _skip_label: Label
var _skip_bar: ColorRect
var _hold := 0.0
var active := false
var _finished := false


static func should_play() -> bool:
	return not GameState.flags.get(FLAG, false)


func _init(g: Node3D) -> void:
	game = g
	name = "GreenSpeech"
	_ray.collision_mask = 1 | 8


# ------------------------------------------------------------------ the whole scene

## Sets the stage in the black of the loading screen, plays the speech block,
## then hands Joshpyn back.
func play() -> void:
	active = true
	game.busy = true
	game.player.frozen = true
	game.fade.color.a = 1.0
	_set_stage()
	# let the loading screen finish lifting before anything moves
	while GameState.changing:
		if not is_inside_tree():
			return
		await get_tree().process_frame
	await game.play_block("green_speech")
	await finish()


func _set_stage() -> void:
	_ray.exclude = [game.player.get_rid()]
	_root = Node3D.new()
	_root.name = "SpeechStage"
	game.add_child(_root)
	_podium()
	# the general up on her crates, facing the cross street
	var gen: NPC = game.general
	_moved.append([gen, gen.global_position, gen.model.rotation.y])
	NpcPoses.add_to(gen.model)
	gen.global_position = Vector3(PODIUM.x - 0.15, _ground(PODIUM) + PODIUM_H, PODIUM.y)
	_face(gen, gen.global_position + Vector3.RIGHT)
	gen.model.play_anim("idle")
	# the patrols stand down for it (they'd be frozen mid-step in the shots)
	# (the veteran stays sat against the fountain, at her feet)
	# the rebels are nowhere to be seen (the militia thinks they're dead): they and
	# their roof camp are hidden until it's over
	var by_name := {}
	for n: NPC in get_tree().get_nodes_in_group("npc"):
		if n.display_name.begins_with("Rebel") or n.display_name in ["Tagger", "Reporter"] \
				or n.has_node("Patrol") and n.display_name != "Plant Collector":
			n.hide()
			_hidden.append(n)
		else:
			by_name[n.display_name] = n
	var camp := game.get_node_or_null("GreenDistrictLife/RebelCamp") as Node3D
	if camp and camp.visible:
		camp.hide()
		_hidden.append(camp)
	# soldiers in their columns out in the cross street, ready to march in
	# (one column per rank; the f-th soldier in a column ends up in file f)
	var list := []
	for f in FILES.size():
		for r in RANKS.size():
			var start := Vector2(MARCH_LANES[r], MARCH_FROM - f * MARCH_SPACING)
			list.append({"id": SOLDIER_IDS[f][r], "name": "Soldier", "x": start.x, "z": start.y,
				"look": [start.x, start.y + 1.0], "anim": "idle", "y": 3.0})
	_soldiers = _spawn(list)
	var k := 0
	for f in FILES.size():
		for r in RANKS.size():
			var s := _soldiers[k]
			k += 1
			var pts: Array[Vector2] = [Vector2(MARCH_LANES[r], WHEEL_Z), Vector2(RANKS[r], WHEEL_TO_Z),
				Vector2(RANKS[r], FILES[f])]
			_walkers.append({"npc": s, "pts": pts, "i": 0, "speed": MARCH_SPEED, "anim": "march",
				"look": Vector3(PODIUM.x, 0, FILES[f]), "end_anim": "idle"})
	# the district's townsfolk leave their jobs and wait at the edges of the plaza
	for c: Dictionary in CROWD:
		var n: NPC = by_name.get(c.name)
		if n == null:
			continue
		_moved.append([n, n.global_position, n.model.rotation.y])
		NpcPoses.add_to(n.model)
		n.global_position = _on_ground(Vector2(c.from[0], c.from[1]))
		_face(n, Vector3(c.at[0], 0, c.at[1]))
		n.model.play_anim("idle")
		_crowd.append(n)
		_reacts.append(c.react)
		_walkers.append({"npc": n, "pts": [Vector2(c.at[0], c.at[1])], "i": 0,
			"speed": randf_range(0.9, 1.1), "anim": "walk",
			"look": Vector3(PODIUM.x, 0, PODIUM.y), "end_anim": "idle", "delay": randf_range(0.0, 1.4)})
	# Joshpyn at the back
	var p: Player = game.player
	p.global_position = _on_ground(JOSHPYN_AT) + Vector3.UP * 0.05
	p.velocity = Vector3.ZERO
	p.face_towards(Vector3(PODIUM.x, p.global_position.y, PODIUM.y))
	# the cutscene camera, letterbox, HUD away
	cam = Camera3D.new()
	cam.name = "SpeechCam"
	cam.far = 900.0
	game.add_child(cam)
	cam.make_current()
	cut("wide")
	_ui(true)


## The general's soapbox: two rows of olive ammo crates with a canvas cover and the
## militia's olive-and-red flag on a pole either side.
func _podium() -> void:
	var y := _ground(PODIUM)
	var olive := _mat("#5d6136")
	var olive_dark := _mat("#474a29")
	var canvas := _mat("#8a7f58")
	var red := _mat("#9b2a22")
	var pole := _mat("#4a3a28")
	var c := Vector3(PODIUM.x, y, PODIUM.y)
	var d := PODIUM_SIZE.x
	var w := PODIUM_SIZE.y
	# crates: 2 x 2, each a box with a darker band
	for i in 2:
		for j in 2:
			var at := c + Vector3((i - 0.5) * d * 0.5, PODIUM_H * 0.5, (j - 0.5) * w * 0.5)
			_box(Vector3(d * 0.5 - 0.03, PODIUM_H, w * 0.5 - 0.03), at, olive if (i + j) % 2 == 0 else olive_dark, true)
	# canvas sheet on top, hanging down the front
	_box(Vector3(d + 0.04, 0.03, w + 0.04), c + Vector3(0, PODIUM_H + 0.015, 0), canvas)
	_box(Vector3(0.03, PODIUM_H * 0.55, w * 0.7), c + Vector3(d * 0.5 + 0.03, PODIUM_H * 0.72, 0), canvas)
	_box(Vector3(0.035, 0.09, w * 0.7), c + Vector3(d * 0.5 + 0.035, PODIUM_H * 0.6, 0), red)
	# flags either side
	for s in [-1.0, 1.0]:
		var base := c + Vector3(d * 0.5 - 0.1, 0, s * (w * 0.5 + 0.35))
		_box(Vector3(0.06, 2.6, 0.06), base + Vector3(0, 1.3, 0), pole, true)
		_box(Vector3(0.02, 0.62, 0.9), base + Vector3(0, 2.25, -s * 0.48), olive)
		_box(Vector3(0.025, 0.14, 0.9), base + Vector3(0, 2.25, -s * 0.48), red)
	PS1Materials.apply(_root)


# ------------------------------------------------------------------ stage directions

## "@ crowd_gathers": everyone sets off for their places.
func crowd_gathers() -> void:
	for w: Dictionary in _walkers:
		w.started = false
	_walking = true


## "@ wait_for_crowd": returns once everyone's in place (or skipped).
func wait_for_crowd() -> void:
	var t := 0.0
	while _walking and t < 25.0 and not game.skipping:
		if not is_inside_tree():
			return
		await get_tree().process_frame
		t += get_process_delta_time()
	if _walking:
		_snap_walkers()
	await beat(0.4)

var _walking := false


## "@ shot NAME": cut to a camera shot, which then drifts slowly.
func cut(shot: String) -> void:
	if not SHOTS.has(shot):
		push_warning("No speech camera shot '%s' (see SHOTS in green_speech.gd)" % shot)
		return
	var s: Array = SHOTS[shot]
	var eye: Vector3 = s[0]
	var at: Vector3 = s[1]
	var drift: Vector3 = s[2]
	cam.fov = s[3]
	cam.global_position = eye
	cam.look_at(at)
	if _drift:
		_drift.kill()
	_drift = create_tween()
	_drift.tween_method(func(k: float):
		cam.global_position = eye + drift * k
		cam.look_at(at), 0.0, 1.0, DRIFT_TIME)


## "@ general_pose orate": what the general's doing (orate, rally, salute, idle...).
func general_pose(anim: String) -> void:
	game.general.model.play_anim(anim)


## "@ soldiers_salute": stamp, salute.
func soldiers_salute() -> void:
	Sound.play("boot_stomp", 0.04, -2.0)
	for s in _soldiers:
		s.model.play_anim("salute")
	await beat(1.6)


## "@ soldiers_cheer": the ranks punch the air and roar; the townsfolk don't join in
## (they hang their heads, fold their arms).
func soldiers_cheer() -> void:
	Sound.play("crowd_cheer", 0.03, -3.0)
	for s in _soldiers:
		s.model.play_anim("rally")
	for i in _crowd.size():
		_crowd[i].model.play_anim(_reacts[i])
	await beat(2.4)


## The end, from "@ crowd_disperses" or after the last line (or a skip): fade out,
## put everything back as it was, fade in on Joshpyn and let him walk.
func finish() -> void:
	if _finished:
		return
	_finished = true
	active = false
	game.busy = true
	game.player.frozen = true
	game.box.close()
	Sound.stop_music(1.4)   # (the block stops it too; this covers a skip)
	if game.fade.color.a < 0.99:
		await game.cues.run("fade_out", ["0.7"])
	_clean_up()
	await game.cues.run("wait", ["0.3"])
	await game.cues.run("fade_in", ["0.8"])
	game.skipping = false
	game.busy = false
	game.player.frozen = false
	game.help_label.show()


func _clean_up() -> void:
	GameState.flags[FLAG] = true
	_walking = false
	_walkers.clear()
	if _drift:
		_drift.kill()
	for n in _people:
		if is_instance_valid(n) and is_instance_valid(n.get_parent()):
			n.get_parent().queue_free()   # each spawn's Townsfolk holder (with its look markers)
	_people.clear()
	_soldiers.clear()
	_crowd.clear()
	if _root:
		_root.queue_free()
	for n in _hidden:
		n.show()
	for m: Array in _moved:
		var n: NPC = m[0]
		n.global_position = m[1]
		n.model.rotation.y = m[2]
		n.rest()
	game._setup_camp()   # the general back at her map table
	# the camera back behind Joshpyn, looking where he looks (at where the crates were)
	var p: Player = game.player
	var to := Vector3(PODIUM.x, p.global_position.y, PODIUM.y) - p.global_position
	game.rig.global_position = p.global_position + Vector3(0, game.rig.height_offset, 0)
	game.rig.rotation.y = atan2(-to.x, -to.z)
	(game.rig.get_node("SpringArm3D/Camera3D") as Camera3D).make_current()
	if cam:
		cam.queue_free()
		cam = null
	_ui(false)


# ------------------------------------------------------------------ skipping

func _process(delta: float) -> void:
	if not active or game.skipping:
		return
	if Input.is_action_pressed("advance") and not get_tree().paused:
		_hold += delta
	else:
		_hold = maxf(0.0, _hold - delta * 3.0)
	if _skip_bar:
		_skip_bar.size.x = floorf(54.0 * clampf(_hold / SKIP_HOLD, 0.0, 1.0) / 2.0) * 2.0
	if _hold >= SKIP_HOLD:
		skip()


## Ends the speech now: the dialogue stops, and finish() tidies up.
func skip() -> void:
	active = false
	game.skipping = true
	_snap_walkers()
	if _drift:
		_drift.kill()
	if game.box.visible:
		game.box.line_done.emit()


## A pause in the action that a skip cuts short.
func beat(secs: float) -> void:
	var t := 0.0
	while t < secs and not game.skipping:
		if not is_inside_tree():
			return
		await get_tree().process_frame
		t += get_process_delta_time()


# ------------------------------------------------------------------ walking

func _physics_process(delta: float) -> void:
	if not _walking:
		return
	var moving := false
	for w: Dictionary in _walkers:
		if w.i >= w.pts.size():
			continue
		moving = true
		if w.has("delay") and w.delay > 0.0:
			w.delay -= delta
			continue
		var n: NPC = w.npc
		if not w.get("started", false):
			w.started = true
			n.model.play_anim(w.anim)
		var goal: Vector2 = w.pts[w.i]
		var p := n.global_position
		var to := Vector3(goal.x - p.x, 0, goal.y - p.z)
		if to.length() < 0.05:
			w.i += 1
			if w.i >= w.pts.size():
				_arrive(w)
			continue
		var d := to.normalized()
		var np := p + d * minf(w.speed * delta, to.length())
		np.y = _ground(Vector2(np.x, np.z), p.y + 1.2)
		n.global_position = np
		n.model.rotation.y = lerp_angle(n.model.rotation.y, atan2(d.x, d.z) - n.rotation.y, minf(1.0, delta * 10.0))
	if not moving:
		_walking = false


func _arrive(w: Dictionary) -> void:
	var n: NPC = w.npc
	n.model.play_anim(w.end_anim)
	_face(n, w.look)
	if w.anim == "march":
		Sound.step("concrete")


func _snap_walkers() -> void:
	for w: Dictionary in _walkers:
		if w.i < w.pts.size():
			var n: NPC = w.npc
			var g: Vector2 = w.pts[w.pts.size() - 1]
			n.global_position = _on_ground(g)
			w.i = w.pts.size()
			_arrive(w)
	_walking = false


# ------------------------------------------------------------------ helpers

func _spawn(list: Array) -> Array[NPC]:
	var out := AreaNPCs.spawn(game, list)
	for n in out:
		# extras: no talking to them, no portraits
		n.remove_from_group("interactable")
		n.remove_from_group("npc")
		_people.append(n)
	return out


func _face(n: NPC, at: Vector3) -> void:
	var d := at - n.global_position
	n.model.rotation.y = atan2(d.x, d.z) - n.rotation.y
	# and a turn tween of our own: one still running from rest() would turn them back
	n.face_towards(at)


func _ground(at: Vector2, from_y := 3.0) -> float:
	_ray.from = Vector3(at.x, from_y, at.y)
	_ray.to = Vector3(at.x, from_y - 8.0, at.y)
	var hit := game.get_world_3d().direct_space_state.intersect_ray(_ray)
	return hit.position.y if hit else 0.0


func _on_ground(at: Vector2) -> Vector3:
	return Vector3(at.x, _ground(at), at.y)


func _mat(hex: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	return m


func _box(size: Vector3, pos: Vector3, m: Material, solid := false) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = m
	mi.mesh = bm
	mi.position = pos
	_root.add_child(mi)
	if solid:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		sb.add_child(cs)
		mi.add_child(sb)
		sb.set_meta(Surfaces.META, "wood")


## Letterbox bars, the skip hint, and the usual HUD hidden (or the other way round).
func _ui(on: bool) -> void:
	game.items_label.visible = not on
	if game.bead_hud:
		game.bead_hud.visible = not on
	if on:
		game.help_label.hide()
		var ui: Node = game.get_node("UI")
		for top in [true, false]:
			var r := ColorRect.new()
			r.color = Color.BLACK
			r.size = Vector2(480, 22)
			r.position = Vector2(0, 0 if top else 270 - 22)
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ui.add_child(r)
			ui.move_child(r, game.box.get_index())   # under the dialogue box
			_bars.append(r)
		_skip_label = Label.new()
		_skip_label.text = "Hold E to skip"
		_skip_label.position = Vector2(6, 3)
		_skip_label.add_theme_font_override("font", DialogueBox.HUD_FONT)
		_skip_label.add_theme_font_size_override("font_size", 11)
		_skip_label.add_theme_color_override("font_color", Color(0.75, 0.74, 0.68))
		_skip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bars[0].add_child(_skip_label)
		_skip_bar = ColorRect.new()
		_skip_bar.color = Color(0.98, 0.78, 0.4)
		_skip_bar.position = Vector2(6, 17)
		_skip_bar.size = Vector2(0, 2)
		_bars[0].add_child(_skip_bar)
	else:
		for r in _bars:
			r.queue_free()
		_bars.clear()
		_skip_label = null
		_skip_bar = null
