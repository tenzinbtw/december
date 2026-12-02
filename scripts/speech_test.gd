extends Node
## Dev only: plays the Green District speech by itself, pressing on through the
## lines, with a screenshot at every line (and a few during the march).
##   godot res://scenes/overgrown_1.tscn -- --speech-test=<dir>          watch it all
##   godot res://scenes/overgrown_1.tscn -- --speech-test=<dir> --skip   hold E halfway
## Prints where everyone ends up, and whether Joshpyn can walk afterwards.

var out := ""
var n := 0
var game: Node3D


func _ready() -> void:
	game = get_parent()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--speech-test="):
			out = a.trim_prefix("--speech-test=")
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	_run()


func shot(label: String) -> void:
	if out == "":
		return
	await RenderingServer.frame_post_draw
	n += 1
	get_viewport().get_texture().get_image().save_png(out.path_join("%02d_%s.png" % [n, label]))


func press(on: bool) -> void:
	var e := InputEventAction.new()
	e.action = "advance"
	e.pressed = on
	Input.parse_input_event(e)
	if on:
		Input.action_press("advance")
	else:
		Input.action_release("advance")


func _run() -> void:
	var tree := get_tree()
	var skip := "--skip" in OS.get_cmdline_user_args()
	if "--face" in OS.get_cmdline_user_args():
		var fog: Node = game.player.model.get_node_or_null("HeadFog")
		if fog:
			fog.queue_free()
		GameState.flags["saw_reflection"] = true
	await tree.create_timer(2.5).timeout
	await shot("gather_start")
	for k in 6:   # the march in
		await tree.create_timer(1.3).timeout
		if game.box.visible:
			break
		await shot("gather_%d" % k)
	var lines := 0
	var t := 0.0
	while is_inside_tree() and t < 120.0:
		var speech: GreenSpeech = game.speech
		if speech == null or speech._finished:
			break
		if game.box.visible:
			await tree.create_timer(1.6).timeout
			lines += 1
			await shot("line%02d" % lines)
			if skip and lines == 4:
				press(true)
				await tree.create_timer(1.4).timeout
				press(false)
				await shot("after_skip")
				continue
			press(true)
			await tree.process_frame
			press(false)
			await tree.process_frame
		else:
			await tree.create_timer(0.25).timeout
			t += 0.25
	await tree.create_timer(2.5).timeout
	await shot("after")
	print("speech over after %d lines; flag=%s busy=%s frozen=%s people left=%d" % [lines,
		GameState.flags.get(GreenSpeech.FLAG, false), game.busy, game.player.frozen,
		tree.get_nodes_in_group("npc").size()])
	print("general at ", game.general.global_position, " player at ", game.player.global_position)
	for x: NPC in tree.get_nodes_in_group("npc"):
		if x.display_name in ["Librarian", "Gardener", "Painter", "Plant Collector", "Rebel", "Rebel Leader"]:
			print("  ", x.display_name, " at ", x.global_position, " visible=", x.visible)
	var before: Vector3 = game.player.global_position
	Input.action_press("move_forward")
	await tree.create_timer(1.0).timeout
	Input.action_release("move_forward")
	print("walked: ", game.player.global_position.distance_to(before))
	await shot("walked")
	tree.quit()
