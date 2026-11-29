extends Node
## Dev-only autopilot for the newer areas (Kart Park, Bangboo City, Mount Muji): a screenshot
## tour, or a walk test. Runs only with  -- --area-capture=<dir>  [--walk-test] [--only=name].
## The area script provides capture_plan() -> {"cams": [[label, eye, at]],
## "views": [[label, x, z, yaw_deg, pitch_deg, y]], "walks": [[label, x, z, yaw_deg, secs, y]]}.

var out_dir := ""
var game: Node3D
var n := 0


func _ready() -> void:
	game = get_parent()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--area-capture="):
			out_dir = a.trim_prefix("--area-capture=")
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run()


func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	n += 1
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("%02d_%s.png" % [n, label]))
	print("shot ", label, " at ", game.player.global_position)


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func view(label: String, x: float, z: float, yaw_deg: float, pitch_deg := 4.0, y := 1.0) -> void:
	game.player.global_position = Vector3(x, y, z)
	game.player.velocity = Vector3.ZERO
	game.rig.rotation.y = deg_to_rad(yaw_deg)
	game.rig.rotation.x = deg_to_rad(pitch_deg)
	game.player.face_towards(game.player.global_position + Vector3(-sin(deg_to_rad(yaw_deg)), 0, -cos(deg_to_rad(yaw_deg))))
	await wait(0.9)
	await shot(label)


func closeup(label: String, eye: Vector3, at: Vector3) -> void:
	var c := Camera3D.new()
	c.fov = 55
	c.far = 7000
	game.add_child(c)
	c.global_position = eye
	c.look_at(at)
	c.make_current()
	await wait(0.5)
	await shot(label)
	c.queue_free()


func walk(label: String, x: float, z: float, yaw_deg: float, secs: float, y := 1.0) -> void:
	game.player.global_position = Vector3(x, y, z)
	game.player.velocity = Vector3.ZERO
	game.rig.rotation.y = deg_to_rad(yaw_deg)
	game.rig.rotation.x = deg_to_rad(6)
	await wait(0.4)
	Input.action_press("move_forward")
	await wait(secs)
	Input.action_release("move_forward")
	await wait(0.3)
	print("walk ", label, " ended at ", game.player.global_position)
	await shot("walk_" + label)


func _run() -> void:
	await wait(1.5)
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="): only = a.trim_prefix("--only=")
	if "--npc-check" in OS.get_cmdline_user_args():
		# every townsperson: a portrait from the front and a wider look at where they stand
		await wait(1.0)
		for npc: NPC in get_tree().get_nodes_in_group("npc"):
			var f := Vector3(sin(npc.model.rotation.y), 0, cos(npc.model.rotation.y))
			var p := npc.global_position
			print("npc ", npc.display_name, " at ", p)
			await closeup("npc_" + npc.npc_id.replace(" ", "_"), p + f * 3.2 + Vector3(0, 1.3, 0), p + Vector3(0, 0.8, 0))
			await closeup("npc_wide_" + npc.npc_id.replace(" ", "_"), p + f.rotated(Vector3.UP, 0.6) * 9.0 + Vector3(0, 4.0, 0), p + Vector3(0, 0.6, 0))
		get_tree().quit()
		return
	var plan: Dictionary = game.capture_plan()
	if "--walk-test" in OS.get_cmdline_user_args():
		for w in plan.get("walks", []):
			if only == "" or String(w[0]).contains(only):
				await walk(w[0], w[1], w[2], w[3], w[4], w[5] if w.size() > 5 else 1.0)
		get_tree().quit()
		return
	for c in plan.get("cams", []):
		if only == "" or String(c[0]).contains(only):
			await closeup(c[0], c[1], c[2])
	for v in plan.get("views", []):
		if only != "" and not String(v[0]).contains(only):
			continue
		await view(v[0], v[1], v[2], v[3], v[4] if v.size() > 4 else 4.0, v[5] if v.size() > 5 else 1.0)
	get_tree().quit()
