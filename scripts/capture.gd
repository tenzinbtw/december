extends Node
## Dev-only autopilot used to take screenshots / a clip without a person at
## the keyboard. Runs only when the game is started with  -- --capture=<dir>
## (add --write-movie <file.avi> before -- to record a clip). Not used in play.

var out_dir := ""
var game: Node3D
var n := 0


func _ready() -> void:
	game = get_parent()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--capture="):
			out_dir = a.trim_prefix("--capture=")
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run()


func shot(label: String) -> void:
	print("shot ", label, " player at ", game.player.global_position)
	await RenderingServer.frame_post_draw
	n += 1
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join("%02d_%s.png" % [n, label]))


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func press_interact() -> void:
	var e := InputEventAction.new()
	e.action = "interact"
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	var r := InputEventAction.new()
	r.action = "interact"
	r.pressed = false
	Input.parse_input_event(r)
	await get_tree().process_frame


func finish_dialogue(shot_at := -1, label := "") -> void:
	var box: DialogueBox = game.box
	var i := 0
	while box.visible:
		await wait(1.1)
		if i == shot_at:
			await shot(label)
		if box._choosing:
			await shot(label + "_choice")
		await press_interact()
		await wait(0.25)
		i += 1


## Walk with the real controls toward a point, swinging the camera behind.
func walk_to(p: Vector3, max_time := 8.0) -> void:
	var pl: Player = game.player
	var rig: Node3D = game.rig
	var t := 0.0
	while t < max_time:
		var d := p - pl.global_position
		d.y = 0
		if d.length() < 0.25:
			break
		var want_yaw := atan2(-d.x, -d.z)
		rig.rotation.y = lerp_angle(rig.rotation.y, want_yaw, 0.04)
		var local := Basis(Vector3.UP, -rig.rotation.y) * d.normalized()
		for a in ["move_left", "move_right", "move_forward", "move_back"]:
			Input.action_release(a)
		if local.x < 0: Input.action_press("move_left", -local.x)
		else: Input.action_press("move_right", local.x)
		if local.z < 0: Input.action_press("move_forward", -local.z)
		else: Input.action_press("move_back", local.z)
		await get_tree().process_frame
		t += get_process_delta_time()
	for a in ["move_left", "move_right", "move_forward", "move_back"]:
		Input.action_release(a)
	await wait(0.3)


func _run() -> void:
	await wait(4.2)
	await shot("wake_intro")
	await finish_dialogue()
	await wait(0.5)
	await shot("beach_start")
	var npc: Node3D = game.get_node("Tinturong")
	await walk_to(Vector3(-1.6, 0, -1.6))
	await walk_to(Vector3(-2.3, 0, 0.5))
	await shot("near_tinturong")
	game.player.nearest = npc
	await press_interact()
	await finish_dialogue(1, "talk_tinturong")
	var phone: Node3D = game.get_node("Phone")
	await walk_to(phone.global_position + Vector3(0.7, 0, 0.4))
	await shot("found_phone")
	await press_interact()
	await finish_dialogue(1, "pickup_phone")
	await walk_to(Vector3(-2.3, 0, 0.4))
	await press_interact()
	await finish_dialogue(2, "show_phone")
	await wait(0.5)
	get_tree().quit()
