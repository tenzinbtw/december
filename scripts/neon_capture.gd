extends Node
## Dev-only autopilot for Downtown Vancouver: walks a short tour and saves screenshots.
## Runs only with  -- --neon-capture=<dir>  (see neon_area.gd). Not used in play.

var out_dir := ""
var game: Node3D
var n := 0


func _ready() -> void:
	game = get_parent()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--neon-capture="):
			out_dir = a.trim_prefix("--neon-capture=")
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run()


func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	n += 1
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("%02d_%s.png" % [n, label]))
	if OS.get_cmdline_user_args().has("--refl-dump"):
		game._refl_vp.get_texture().get_image().save_png(out_dir.path_join("%02d_%s_refl.png" % [n, label]))
	print("shot ", label, " at ", game.player.global_position)


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Stand Joshpyn at (x, z) facing yaw (degrees, 0 = looking north/-Z) and take a shot.
func view(label: String, x: float, z: float, yaw_deg: float, pitch_deg := 4.0) -> void:
	game.player.global_position = Vector3(x, 1.0, z)
	game.player.velocity = Vector3.ZERO
	game.rig.rotation.y = deg_to_rad(yaw_deg)
	game.rig.rotation.x = deg_to_rad(pitch_deg)
	game.player.face_towards(game.player.global_position + Vector3(-sin(deg_to_rad(yaw_deg)), 0, -cos(deg_to_rad(yaw_deg))))
	await wait(0.8)
	await shot(label)


func closeup(label: String, eye: Vector3, at: Vector3) -> void:
	var c := Camera3D.new()
	c.fov = 55
	c.far = 300
	game.add_child(c)
	c.global_position = eye
	c.look_at(at)
	c.make_current()
	await wait(0.4)
	await shot(label)
	c.queue_free()


func _run() -> void:
	await wait(1.5)
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="): only = a.trim_prefix("--only=")
	var views := [
		["arrival", 0, 3, 0],
		["avenue_south", 0, -10, 0],
		["alley_west", -3, -19.2, 90],
		["alley_west_in", -8, -19.2, 90, 0],
		["square_from_south", 0, -36, 0],
		["square_pylon", 3, -44, 20],
		["square_carts", -2, -50, 200],
		["cross_west", -10, -48, 90],
		["cross_east", 10, -48, -90],
		["alley_north", 25.2, -51, 0],
		["avenue_north", 0, -58, 0],
		["casino_approach", -1, -70, -30],
		["casino_front", -2, -80, -90, 0],
		["avenue_far_north", 0, -92, 0],
		["back_south", 0, -90, 180],
		["looking_up", 0, -25, 0, -9],
	]
	var cams := [
		["cam_aerial", Vector3(30, 45, 10), Vector3(0, 0, -50)],
		["cam_casino", Vector3(-3, 3, -72), Vector3(8, 6, -80)],
	]
	for c in cams:
		if only == "" or String(c[0]).contains(only):
			await closeup(c[0], c[1], c[2])
	for v in views:
		if only != "" and not String(v[0]).contains(only):
			continue
		await view(v[0], v[1], v[2], v[3], v[4] if v.size() > 4 else 4.0)
	get_tree().quit()
