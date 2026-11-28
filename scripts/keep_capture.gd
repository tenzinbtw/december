extends Node
## Dev-only autopilot for Valxendo Keep: a screenshot tour.
## Runs only with  -- --keep-capture=<dir>  (see keep_area.gd). Not used in play.

var out_dir := ""
var game: Node3D
var n := 0


func _ready() -> void:
	game = get_parent()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--keep-capture="):
			out_dir = a.trim_prefix("--keep-capture=")
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run()


func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	n += 1
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("%02d_%s.png" % [n, label]))
	print("shot ", label, " at ", game.player.global_position)


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Stand Joshpyn at (x, y, z) facing yaw (degrees, 0 = looking north/-Z) and take a shot.
func view(label: String, x: float, z: float, yaw_deg: float, pitch_deg := 4.0, y := 1.0) -> void:
	game.player.global_position = Vector3(x, y, z)
	game.player.velocity = Vector3.ZERO
	game.rig.rotation.y = deg_to_rad(yaw_deg)
	game.rig.rotation.x = deg_to_rad(pitch_deg)
	game.player.face_towards(game.player.global_position + Vector3(-sin(deg_to_rad(yaw_deg)), 0, -cos(deg_to_rad(yaw_deg))))
	await wait(0.8)
	await shot(label)


func closeup(label: String, eye: Vector3, at: Vector3) -> void:
	var c := Camera3D.new()
	c.fov = 55
	c.far = 7000
	game.add_child(c)
	c.global_position = eye
	c.look_at(at)
	c.make_current()
	await wait(0.4)
	await shot(label)
	c.queue_free()


## Walk Joshpyn forward from (x, z) facing yaw for some seconds; print where he ends up.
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
	if "--walk-test" in OS.get_cmdline_user_args():
		await walk("grand_stair", 0, 6, 0, 4.0)           # up the grand stair to the terrace (expect y ~4.5)
		await walk("wall_stairs_w", -38, 33.2, -90, 6.0)    # west wall stairs (expect y ~8 at the top)
		await walk("wall_stairs_e", 38, 33.2, 90, 6.0)      # east wall stairs
		await walk("moat_railing", 20, 54, 0, 3.0)         # the moat railing stops him (expect z ~50.5)
		await walk("drawbridge", 0, 56, 0, 8.0)            # over the bridge, through the gate
		get_tree().quit()
		return
	var cams := [
		["cam_castle_aerial", Vector3(48, 46, 30), Vector3(0, 6, -8)],
		["cam_castle_front", Vector3(0, 14, 78), Vector3(0, 10, 20)],
		["cam_meadow_aerial", Vector3(-40, 30, 125), Vector3(0, 0, 70)],
		["cam_keep", Vector3(-14, 9, 2), Vector3(0, 14, -26)],
	]
	var views := [
		["arrival", 0, 106, 0, 6],
		["road_north", 0, 90, 0, 4],
		["meadow", 2, 76, 20, 4],
		["castle_from_meadow", 22, 82, -20, 6],
		["approach", 0, 58, 0, 8],
		["drawbridge", 0, 47, 0, 10],
		["gate_inside", 0, 32, 0, 6],
		["courtyard", 0, 22, 0, 8],
		["training_yard", -14, 14, 70, 4],
		["pavilions", 14, 18, -60, 4],
		["fountain", -9, 14, -90, 8],
		["grand_stair", 0, -2, 0, 14],
		["keep_door", 0, -15, 0, 18, 5.5],
		["terrace_back", 0, -15, 180, 4, 5.5],
		["wall_stairs", -27, 22, 160, 10],
		["wall_walk", -18, 36, 90, 2, 9.0],
		["wall_walk_out", -26, 36, 180, 4, 9.0],
		["west_road", -40, 78, 90, 4],
	]
	for c in cams:
		if only == "" or String(c[0]).contains(only):
			await closeup(c[0], c[1], c[2])
	for v in views:
		if only != "" and not String(v[0]).contains(only):
			continue
		await view(v[0], v[1], v[2], v[3], v[4] if v.size() > 4 else 4.0, v[5] if v.size() > 5 else 1.0)
	get_tree().quit()
