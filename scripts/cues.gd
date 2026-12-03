class_name Cues
extends Node
## Stage directions for cutscenes. A line like "@ startle" in a dialogue file
## calls run("startle"). Add new ones to the match in run().
##
##   @ wait 1.5            pause (seconds)
##   @ fade_in 2 / @ fade_out 1
##   @ open_eyes           first-person wake-up blinks
##   @ blink
##   @ look_around         first person: look down from the sky to the sea and moon
##   @ tenturong_leans_in  Tenturong comes over and leans into view
##   @ startle             both jump: camera jolts, Joshpyn sits up, Tenturong hops back fists up
##   @ tenturong_calms 1  fists come down a bit, stops bouncing
##   @ tenturong_calms 2  arms down, back to a normal stance
##   @ stand_up            fade out, switch to the normal third-person game, fade in
##   @ phone_screen_up     Joshpyn holds his phone up: a black screen fills the middle
##   @ phone_reflection_shows  his face slowly appears, reflected in the black glass
##   @ phone_face surprised    change the reflected face (any expression; box stays open)
##   @ phone_screen_down   put the phone away
##   @ head_fog_clears     the black fog over Joshpyn's head blows away
##   @ tenturong_leaves    Tenturong walks off toward the stairs and is gone
##   @ sleep_until_morning fade out on the beach chair, wake up in Lone Cove the next morning
##   @ take_item Gold Sea Shell   remove an item from Joshpyn's items (by its name)
##   @ buy Kelp Chips      pay beads for a snack (scripts/snacks.gd): sets the flag
##   @ pay 50              pay that many beads (for anything, e.g. Guppo's shell):
##                         sets "bought" if he could pay, "cant_afford" if not
##   @ trade Jawbreaker    swap an item for it (Snacks.TRADES): sets traded / cant_trade
##                         "bought" if he could pay, "cant_afford" if not
##   @ music green_speech_march   start a piece of music (assets/audio/music/, see MUSIC)
##   @ music_stop 2        fade the music out (seconds)
##   @ earn_beads 25       Joshpyn is paid beads (a reward)
##
## An area script can add its own: "@ eel_shock" calls cue_eel_shock(args) on the
## area if it has one (see beach_day_area.gd: shell_game, eel_shock,
## get_gold_shell, soldiers_step_aside).

## Cues that happen instantly between lines; the dialogue box stays open for them.
const INSTANT := ["tenturong_calms", "phone_face", "take_item", "eel_face", "buy", "pay", "trade", "shot", "general_pose",
	"music", "music_stop", "earn_beads"]

## Music for "@ music NAME": volume (dB), and where it loops (seconds: from, to; -1 = plays once).
const MUSIC := {
	# the general's speech: the fanfare once, then the march round and round (tools/make_speech_music.py)
	"green_speech_march": {"db": -3.0, "loop": [4.286, 51.429]},
}

@onready var game: Node3D = get_parent()

var fp_cam: Camera3D
var _lids: Array[ColorRect] = []
var _fp_active := false
var _tent_home: Transform3D
var _tent_model_rot := Vector3.ZERO
var phone_view: PhoneReflection


func _ready() -> void:
	fp_cam = Camera3D.new()
	fp_cam.name = "FirstPersonCam"
	fp_cam.fov = 70.0
	fp_cam.near = 0.05
	game.add_child.call_deferred(fp_cam)
	# a little warm "firelight" so faces read in the close first-person shots
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.7, 0.45)
	lamp.light_energy = 0.9
	lamp.omni_range = 2.6
	lamp.position = Vector3(0.3, 0.2, 0.2)
	lamp.name = "FaceLight"
	fp_cam.add_child(lamp)
	# eyelids: two black bars that close over the screen
	for i in 2:
		var r := ColorRect.new()
		r.color = Color.BLACK
		r.size = Vector2(480, 136)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.hide()
		game.get_node("UI").add_child.call_deferred(r)
		game.get_node("UI").move_child.call_deferred(r, 0)
		_lids.append(r)
	# the phone reflection overlay, under the dialogue box
	phone_view = PhoneReflection.new()
	var ui: Node = game.get_node("UI")
	ui.add_child.call_deferred(phone_view)
	ui.move_child.call_deferred(phone_view, ui.get_node("DialogueBox").get_index())


func run(cue: String, args: Array) -> void:
	match cue:
		"wait": await _wait(float(args[0]) if args.size() else 1.0)
		"fade_in": await _fade(0.0, float(args[0]) if args.size() else 1.5)
		"fade_out": await _fade(1.0, float(args[0]) if args.size() else 1.0)
		"open_eyes": await _open_eyes()
		"blink": await _blink()
		"look_around": await _look_around()
		"tenturong_leans_in": await _tenturong_leans_in()
		"startle": await _startle()
		"stand_up": await _stand_up()
		"tenturong_calms": _tenturong_calms(int(args[0]) if args.size() else 2)
		"phone_screen_up":
			game.showcase.hide()
			await phone_view.raise(game, game.player.model)
		"phone_reflection_shows": await phone_view.show_face()
		"phone_face": phone_view.set_face(args[0] if args.size() else "surprised")
		"phone_screen_down": await phone_view.lower()
		"head_fog_clears":
			var fog := game.player.model.get_node_or_null("HeadFog") as HeadFog
			if fog:
				await fog.clear()
				await _wait(0.3)
		"tenturong_leaves": await _tenturong_leaves()
		"sleep_until_morning": await _sleep_until_morning()
		"take_item":
			var item_name := " ".join(args)
			for i in range(game.inventory.size() - 1, -1, -1):
				if game.inventory[i].name == item_name:
					game.inventory.remove_at(i)
					break
			game._update_items()
		"buy": _buy(" ".join(args))
		"pay": _pay(int(args[0]) if args.size() else 0)
		"snack_shop": await _snack_shop()
		"trade": _trade(" ".join(args))
		"music":
			var m: Dictionary = MUSIC.get(args[0] if args.size() else "", {})
			var lp: Array = m.get("loop", [-1.0, -1.0])
			Sound.music(args[0] if args.size() else "", m.get("db", 0.0), 0.4, lp[0], lp[1])
		"music_stop": Sound.stop_music(float(args[0]) if args.size() else 1.5)
		"earn_beads":
			GameState.earn_beads(int(args[0]) if args.size() else 1)
			Sound.play("bead_10")
		_:
			if game.has_method("cue_" + cue):
				await game.call("cue_" + cue, args)
			else:
				push_warning("Unknown cue '@ %s' in dialogue file" % cue)


## "@ snack_shop": the walrus's shop screen (scripts/snack_shop.gd). Sets
## "bought" if anything was bought, "cant_afford" if the last try was too dear.
func _snack_shop() -> void:
	var shop := SnackShop.new()
	shop.name = "SnackShop"
	game.add_child(shop)
	await shop.open(game.inventory, game._update_items)
	game.flags["bought"] = shop.bought_any
	game.flags["cant_afford"] = not shop.bought_any and shop._flash_bad
	shop.queue_free()


## "@ buy <snack>": pay for it in beads and put it in his items.
func _buy(item_name: String) -> void:
	var s: Dictionary = Snacks.MENU.get(item_name, {})
	if s.is_empty():
		push_warning("@ buy: nothing called '%s' in scripts/snacks.gd" % item_name)
		return
	var ok := GameState.spend_beads(int(s.price))
	game.flags["bought"] = ok
	game.flags["cant_afford"] = not ok
	if ok:
		Sound.play("pickup")
		game.inventory.append({"name": item_name, "description": s.description, "icon": s.icon})
		game._update_items()


## "@ pay <beads>": pay that many beads for something that isn't a snack (the
## dialogue gives the thing, e.g. "@ get_gold_shell"). Sets "bought" / "cant_afford".
func _pay(price: int) -> void:
	var ok := GameState.spend_beads(price)
	game.flags["bought"] = ok
	game.flags["cant_afford"] = not ok
	if ok:
		Sound.play("pickup")


## "@ trade <item>": swap the item Snacks.TRADES asks for, for this one.
func _trade(item_name: String) -> void:
	var t: Dictionary = Snacks.TRADES.get(item_name, {})
	if t.is_empty():
		push_warning("@ trade: nothing called '%s' in Snacks.TRADES" % item_name)
		return
	var idx := -1
	for i in game.inventory.size():
		if game.inventory[i].name == t["for"]:
			idx = i
			break
	game.flags["traded"] = idx >= 0
	game.flags["cant_trade"] = idx < 0
	if idx < 0:
		return
	game.inventory.remove_at(idx)
	game.flags[Snacks.flag_for(t["for"])] = false
	game.flags[Snacks.flag_for(item_name)] = true
	Sound.play("pickup")
	game.inventory.append({"name": item_name, "description": t.description, "icon": t.icon})
	game._update_items()


# ------------------------------------------------------------ first person

func _eye_pos() -> Vector3:
	return game.player.global_position + Vector3(0, 0.16, 0)


func begin_first_person() -> void:
	_fp_active = true
	game.busy = true
	game.player.frozen = true
	game.help_label.hide()
	game.player.model.visible = false   # no paws or snout in view: he doesn't know yet
	fp_cam.global_position = _eye_pos()
	fp_cam.rotation = Vector3(deg_to_rad(82), deg_to_rad(10), 0)   # flat on his back, staring at the sky
	fp_cam.make_current()
	game.fade.color.a = 1.0
	for i in 2:
		_lids[i].position = Vector2(0, 0 if i == 0 else 135)
		_lids[i].show()
	var tent: NPC = game.get_node("Tenturong")
	_tent_home = tent.global_transform
	_tent_model_rot = tent.model.rotation


func end_first_person() -> void:
	if not _fp_active:
		return
	_fp_active = false
	for l in _lids:
		l.hide()
	fp_cam.get_node("FaceLight").visible = false
	game.player.model.visible = true
	game.rig.get_node("SpringArm3D/Camera3D").make_current()
	var tent: NPC = game.get_node("Tenturong")
	tent.global_transform = _tent_home
	tent.model.rotation = _tent_model_rot
	tent.model.get_child(0).rotation = Vector3.ZERO
	tent.model.get_child(0).position = Vector3.ZERO
	game.fade.color.a = 0.0


func _wait(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func _fade(to: float, s: float) -> void:
	var t := create_tween()
	t.tween_property(game.fade, "color:a", to, s)
	await t.finished


func _set_lids(open: float) -> void:
	# open 0 = shut, 1 = wide open. Stepped, no smooth easing.
	var gap := snappedf(open, 0.25) * 136.0
	_lids[0].position.y = -gap
	_lids[1].position.y = 135 + gap


func _open_eyes() -> void:
	_set_lids(0.0)
	await _fade(0.0, 0.01)
	for o in [0.25, 0.0, 0.5, 0.25, 0.0, 0.75, 1.0]:
		_set_lids(o)
		await _wait(0.18 if o > 0.0 else 0.3)
	await _wait(0.4)


func _blink() -> void:
	for o in [0.5, 0.0, 0.5, 1.0]:
		_set_lids(o)
		await _wait(0.08)


## Smoothly-ish turn the first-person camera (stepped at 15 fps, PS1 feel).
func _turn_to(target_basis: Basis, secs: float, pos := Vector3.INF) -> void:
	var q0 := fp_cam.global_basis.get_rotation_quaternion()
	var q1 := target_basis.get_rotation_quaternion()
	var p0 := fp_cam.global_position
	var steps := int(secs * 15.0)
	for i in range(1, steps + 1):
		var k := float(i) / steps
		k = k * k * (3.0 - 2.0 * k)
		fp_cam.global_basis = Basis(q0.slerp(q1, k))
		if pos != Vector3.INF:
			fp_cam.global_position = p0.lerp(pos, k)
		await _wait(1.0 / 15.0)


func _look_around() -> void:
	# tilt down from the stars toward the sea and the moon, then glance sideways
	await _turn_to(Basis.from_euler(Vector3(deg_to_rad(32), deg_to_rad(18), 0)), 1.6)
	await _wait(0.6)
	await _turn_to(Basis.from_euler(Vector3(deg_to_rad(28), deg_to_rad(-22), 0)), 1.0)
	await _wait(0.4)
	await _turn_to(Basis.from_euler(Vector3(deg_to_rad(55), deg_to_rad(5), 0)), 1.2)


func _tenturong_leans_in() -> void:
	var tent: NPC = game.get_node("Tenturong")
	var me: Vector3 = game.player.global_position
	# he walks up from the fire side (+Z) and stands just past Joshpyn's head
	var spot := me + Vector3(0.05, 0, 1.25)
	spot.y = _ground(spot)
	tent.global_position = spot + Vector3(0, 0, 1.6)
	tent.global_position.y = _ground(tent.global_position)
	tent.model.rotation = Vector3(0, PI, 0)   # facing Joshpyn (-Z)
	tent.model.set_expression("inquisitive")
	# footsteps: he hop-walks over, off screen at first
	tent.model.play_anim("walk")
	var from := tent.global_position
	for i in range(1, 9):
		var p := from.lerp(spot, i / 8.0)
		p.y = _ground(p) + (0.04 if i % 2 else 0.0)
		tent.global_position = p
		await _wait(0.12)
	# bend right over him and peer down into his face
	tent.model.play_anim("peer")
	var body: Node3D = tent.model.get_child(0)
	for a in [10.0, 20.0, 28.0]:
		body.rotation.x = deg_to_rad(a)
		await _wait(0.1)
	# Joshpyn's eyes swing over to the face looming above
	var face: Vector3 = tent.model.face_point()
	var look := Transform3D(Basis(), fp_cam.global_position).looking_at(face, Vector3.UP)
	await _turn_to(look.basis, 0.9)
	await _wait(0.3)


func _startle() -> void:
	var tent: NPC = game.get_node("Tenturong")
	tent.model.set_expression("surprised")
	Sound.play("startle_hit")
	var body: Node3D = tent.model.get_child(0)
	var start: Vector3 = fp_cam.global_position
	# Joshpyn jerks up to sitting and scoots back, Tenturong hops away
	var sit := start + Vector3(0, 0.42, -0.2)
	var tent_from := tent.global_position
	var tent_to := tent_from + Vector3(0, 0, 0.35)
	tent_to.y = _ground(tent_to)
	tent.model.play_anim("fight")   # fists up!
	for i in range(1, 7):
		var k := i / 6.0
		var shake := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.06 * (1.0 - k)
		fp_cam.global_position = start.lerp(sit, k) + shake
		var hop := sin(k * PI) * 0.35
		tent.global_position = tent_from.lerp(tent_to, k) + Vector3(0, hop, 0)
		body.rotation.x = deg_to_rad(lerp(28.0, -14.0, min(k * 2.0, 1.0)))
		await _wait(1.0 / 15.0)
	# settle: both stare at each other, camera roughly level
	body.rotation.x = 0.0
	var face: Vector3 = tent.model.face_point()
	var look := Transform3D(Basis(), fp_cam.global_position).looking_at(face, Vector3.UP)
	# a hard snap + two little aftershocks
	fp_cam.global_basis = look.basis
	for j in 4:
		fp_cam.rotation.z = deg_to_rad(6 if j % 2 == 0 else -4) * (1.0 - j / 4.0)
		await _wait(0.06)
	fp_cam.rotation.z = 0
	await _wait(0.2)


func _tenturong_calms(stage: int) -> void:
	var tent: NPC = game.get_node("Tenturong")
	tent.model.play_anim("guard" if stage <= 1 else "idle")


func _stand_up() -> void:
	await _fade(1.0, 0.8)
	end_first_person()
	game.fade.color.a = 1.0
	# Joshpyn stands where he lay, facing Tenturong at the fire
	var tent: NPC = game.get_node("Tenturong")
	game.player.face_towards(tent.global_position)
	game.rig.rotation.y = game.player.model.rotation.y + PI
	game.rig.global_position = game.player.global_position + Vector3(0, game.rig.height_offset, 0)
	tent.rest()   # back to warming his hands at the fire
	await _wait(0.3)
	await _fade(0.0, 1.0)


## Tenturong heads off toward the cliff stairs (to visit Liondon) and is gone.
func _tenturong_leaves() -> void:
	var tent: NPC = game.get_node("Tenturong")
	var from := tent.global_position
	var to := Vector3(-4.6, 0, 7.5)
	to.y = _ground(to)
	tent.model.rotation.y = atan2(to.x - from.x, to.z - from.z) - tent.rotation.y
	tent.model.play_anim("walk")
	var steps := 24
	for i in range(1, steps + 1):
		var p := from.lerp(to, float(i) / steps)
		p.y = _ground(p)
		tent.global_position = p
		await _wait(0.12)
	await _fade(1.0, 0.6)
	tent.vanish()
	game.flags["tenturong_left"] = true
	game.player.face_towards(to)
	await _wait(0.4)
	await _fade(0.0, 0.8)


## Joshpyn lies down on the beach chair; fade to black, then he wakes up in
## Lone Cove the next morning (scenes/beach_day.tscn).
func _sleep_until_morning() -> void:
	await _fade(1.0, 1.6)
	await _wait(1.0)
	game.flags["slept"] = true
	game.player.frozen = true
	GameState.change_area("res://scenes/beach_day.tscn", "morning", "Lone Cove", "The next morning...")


func _ground(p: Vector3) -> float:
	var from := Vector3(p.x, 20, p.z)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 40, 1, [game.player.get_rid()])
	var hit: Dictionary = game.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position.y if hit else p.y
