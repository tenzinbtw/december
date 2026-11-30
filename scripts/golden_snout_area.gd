extends Game
## Inside the Golden Snout, the pig boss's casino on the Downtown avenue (2026-11-30).
## The room is built in code (golden_snout_interior.gd). Walk back out through the doors
## (south wall) to the avenue. The boss herself isn't here yet: her entrance is a story moment.
## Her VIP stage at the back is roped off.

const Interior := preload("res://scripts/golden_snout_interior.gd")

## Patrons and staff (dialogue/golden_snout.txt). AreaNPCs format: models in assets/characters/<id>/.
## "seat" = stool top they sit on (slot / table stools 0.62, bar stools 0.78).
const PEOPLE := [
	# --- the staff, in the boss's red waistcoats
	{"id": "siamese-cat", "name": "Croupier", "x": 1.15, "z": -11.45, "look": [1.15, -10.0], "anim": "spin"},
	{"id": "greyhound", "name": "Dealer", "x": 6.35, "z": -7.5, "look": [5.0, -7.5], "anim": "deal"},
	{"id": "toucan", "name": "Bartender", "x": -2.0, "z": -22.65, "look": [-2.0, -20.0], "anim": "shake"},
	# --- roulette: the high roller and the big spender betting, the hot streak cheering at the end
	{"id": "cheetah", "name": "High Roller", "x": -0.7, "z": -8.6, "look": [-0.7, -10.0], "anim": "gesture"},
	{"id": "gorilla", "name": "Big Spender", "x": 0.55, "z": -8.45, "look": [0.6, -10.0], "anim": "crossed", "talk_anim": "idle"},
	{"id": "hyena", "name": "Hot Streak", "x": -2.25, "z": -10.0, "look": [0.0, -10.0], "anim": "cheer"},
	# --- blackjack: the card shark and the tiny lucky charm on stools
	{"id": "ferret", "name": "Card Shark", "x": 3.7, "z": -8.35, "look": [5.0, -7.5], "anim": "cards", "talk_anim": "cards", "turn": false, "seat": 0.62},
	{"id": "chinchilla", "name": "Lucky Charm", "x": 3.5, "z": -7.5, "look": [5.0, -7.5], "anim": "cards", "talk_anim": "cards", "turn": false, "seat": 0.62},
	# --- the slots: granny on her lucky machine, the tourist photographing the chandelier
	{"id": "panda", "name": "Slot Granny", "x": -7.15, "z": -6.8, "look": [-9.0, -6.8], "anim": "slots", "talk_anim": "sit", "turn": false, "seat": 0.62},
	{"id": "pug", "name": "Tourist", "x": -1.8, "z": -4.0, "look": [0.0, -5.0], "anim": "binoculars"},
	# --- the bar: the one who lost it all, and somebody's date waiting with a drink
	{"id": "donkey", "name": "Broke Gambler", "x": -3.6, "z": -20.65, "look": [-3.6, -23.0], "anim": "slump", "talk_anim": "slump", "turn": false, "seat": 0.62},
	{"id": "arctic-fox", "name": "Date Night", "x": 1.15, "z": -20.35, "look": [-1.0, -21.6], "anim": "sip"},
	# --- the waitress doing her rounds with a tray (route below)
	{"id": "brown-rabbit", "name": "Waitress", "x": -2.6, "z": -4.6, "look": [0.0, -4.6]},
]
const WAITRESS_ROUTE := [[-2.6, -4.6], [2.6, -4.6], [2.6, -16.6], [-2.6, -16.6]]

var _t := 0.0
var _reel_t := 0.0
var _reel_spin := [0.0, 0.0, 0.0]


func _area_setup() -> void:
	Interior.build(self)
	$Exit.body_entered.connect(_on_exit)


func _area_after_ground() -> void:
	var npcs := AreaNPCs.spawn(self, PEOPLE)
	for n in npcs:
		if n.display_name == "Waitress":
			Patrol.attach(n, self, WAITRESS_ROUTE, true, 0.9)


func _area_ambience() -> void:
	Sound.ambience("res://assets/audio/ambience/casino_loop.wav", -8.0)


func _area_process(delta: float) -> void:
	_t += delta
	# the roulette wheel turns, sometimes fast (just spun), mostly slow
	if Interior.wheel:
		var speed := 0.6 + 5.0 * maxf(0.0, 1.0 - fmod(_t, 9.0) / 4.0)
		Interior.wheel.rotate_y(delta * speed)
	# the slot reels: each screen rolls in 8 fps steps for a while, then stops on a symbol
	_reel_t -= delta
	if _reel_t <= 0.0:
		_reel_t = 0.125
		for i in Interior.reels.size():
			_reel_spin[i] -= 0.125
			if _reel_spin[i] > 0.0:
				var m := PS1Materials.to_ps1(Interior.reels[i])
				var o: Vector3 = m.get_shader_parameter("uv_offset")
				m.set_shader_parameter("uv_offset", Vector3(0, fmod(o.y + 0.125, 1.0), 0))
			elif _reel_spin[i] < -randf_range(1.5, 4.0):
				_reel_spin[i] = randf_range(1.0, 2.2)
	# the JACKPOT bar and the VIP lamp blink
	var on := int(_t * 3.0) % 2 == 0
	for m: StandardMaterial3D in Interior.blinkers:
		PS1Materials.to_ps1(m).set_shader_parameter("emission_energy", 0.9 if on else 0.3)


func _start() -> void:
	fade.color.a = 0.0
	player.frozen = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--area-capture="):
			add_child(load("res://scripts/area_capture.gd").new())
		if a.begins_with("--talk-test="):
			_talk_test(a.trim_prefix("--talk-test="))


## Dev only: talk to the waitress (on her rounds) and the slot granny, screenshot the dialogue box.
func _talk_test(dir: String) -> void:
	await get_tree().create_timer(1.5).timeout
	for who in ["waitress", "slot granny", "broke gambler"]:
		var n: NPC = null
		for x: NPC in get_tree().get_nodes_in_group("npc"):
			if x.npc_id == who:
				n = x
		player.global_position = n.global_position + Vector3(1.2, 0.2, 0.6)
		var before := n.global_position
		talk_to(n, player)
		await get_tree().create_timer(1.2).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dir.path_join("talk_%s.png" % who.replace(" ", "_")))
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
		print("talked to ", who, " moved while talking: ", n.global_position.distance_to(before) > 0.3)
	print("flags ", flags)
	get_tree().quit()


## Back out through the doors onto the avenue, in front of the casino.
func _on_exit(body: Node3D) -> void:
	if body != player or busy:
		return
	player.frozen = true
	GameState.change_area("res://scenes/neon_1.tscn", "from_casino", "Downtown Vancouver")


## Screenshot tour for scripts/area_capture.gd (dev only): `-- --area-capture=DIR [--npc-check]`,
## `--cams=<file.json>` = {"cams": [[label, [eye], [at]]], "views": [[label, x, z, yaw, pitch]]}.
func capture_plan() -> Dictionary:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cams="):
			var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a.trim_prefix("--cams=")))
			for c: Array in d.get("cams", []):
				c[1] = Vector3(c[1][0], c[1][1], c[1][2])
				c[2] = Vector3(c[2][0], c[2][1], c[2][2])
			return d
	return {"cams": [["cam_room", Vector3(0, 5.2, -1.0), Vector3(0, 0.5, -12)]], "views": []}
