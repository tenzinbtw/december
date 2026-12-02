extends Node
## Dev-only: climbs every ladder in the area and checks Joshpyn ends up on the
## roof, then climbs back down one. Also tries the gun stockpile.
## Run:  godot res://scenes/overgrown_1.tscn -- --ladder-test [--shots=<dir>]

var game: Node3D
var shots := ""


func _ready() -> void:
	game = get_parent()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.trim_prefix("--shots=")
			DirAccess.make_dir_recursive_absolute(shots)
	_run()


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func shot(label: String) -> void:
	if shots == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(shots.path_join(label + ".png"))


func _run() -> void:
	await wait(1.0)
	var p: Player = game.player
	print("ladders: ", p.ladders.size())
	var ok := 0
	for i in p.ladders.size():
		var l: Ladder = p.ladders[i]
		# stand in front of it facing the wall, camera behind
		p.global_position = l.foot + l.out * 1.2 + Vector3.UP * 0.1
		p.velocity = Vector3.ZERO
		game.rig.rotation.y = atan2(l.out.x, l.out.z)
		await wait(0.5)
		Input.action_press("move_forward")
		var t := 0.0
		var was_on := false
		while t < (l.top - l.foot.y) / p.climb_speed + 3.0:
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			was_on = was_on or p.ladder != null
			if was_on and p.ladder == null and not p._ladder_hop:
				break
			if i == 0 and shots != "" and p.ladder and p.global_position.y > l.foot.y + 1.5 and p.global_position.y < l.foot.y + 1.6:
				await shot("climbing")
				await wait(0.17)
				await shot("climbing_b")
		Input.action_release("move_forward")
		await wait(0.6)
		var on_roof := p.ladder == null and absf(p.global_position.y - l.top) < 0.4 and p.is_on_floor()
		print("ladder %d foot %s top %.2f -> pos %s on_roof=%s" % [i, l.foot, l.top, p.global_position, on_roof])
		if on_roof:
			ok += 1
		if i == 0:
			await shot("on_roof")
			# and back down: walk to the edge, grab, climb down
			Input.action_press("move_back")
			await wait(0.5)
			Input.action_release("move_back")
			print("  grabbed from the top: ", p.ladder != null)
			Input.action_press("move_back")
			await wait((l.top - l.foot.y) / p.climb_speed + 1.5)
			Input.action_release("move_back")
			await wait(0.5)
			print("  back down at ", p.global_position, " on ladder: ", p.ladder != null)
	print("LADDERS OK %d / %d" % [ok, p.ladders.size()])
	# the stockpile: try to take a gun, mash through the dialogue
	p.ladder = null
	var sp: Node3D = game.get_node("Stockpile")
	p.global_position = sp.global_position + Vector3(0, 0, 1.0)
	await wait(0.6)
	sp.interact(p)
	for k in 60:
		await wait(0.25)
		for on in [true, false]:
			var e := InputEventAction.new()
			e.action = "advance"
			e.pressed = on
			Input.parse_input_event(e)
			await get_tree().process_frame
		if k == 18:
			await shot("apprehended")
		if not game.busy and k > 4:
			break
	await wait(1.0)
	print("after stealing: flags=", GameState.flags, " pos=", p.global_position)
	await shot("thrown_out")
	get_tree().quit()
