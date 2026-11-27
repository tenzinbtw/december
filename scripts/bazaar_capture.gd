extends Node
## Dev-only autopilot for the Dune Bazaar: walks a short tour and saves screenshots.
## Runs only with  -- --bazaar-capture=<dir>  (see bazaar_area.gd). Not used in play.

var out_dir := ""
var game: Node3D
var n := 0


func _ready() -> void:
	game = get_parent()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bazaar-capture="):
			out_dir = a.trim_prefix("--bazaar-capture=")
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run()


func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	n += 1
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("%02d_%s.png" % [n, label]))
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
	c.far = 7000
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
		["arrival", 64, 0, 90],
		["gate", 40, 2, 85],
		["souk_in", 25, 0, 90],
		["souk_mid", 12, 1, 90],
		["square_from_souk", -6, 0, 90],
		["square_hall", -29, -14, 0],
		["square_south_oasis", -29, 4, 180],
		["oasis", -20, 15, 160],
		["west_gate_out", -50, 0, 90],
		["colonnade", -66, 0, 90],
		["overlook", -106, 0, 90, 2],
		["overlook_wide", -100, 20, 75, 4],
		["back_to_town", -95, -4, -90],
		["east_zone_north", 50, 10, 0],
	]
	var cams := [
		["cam_sphinx_close", Vector3(-850, 60, 120), Vector3(-1250, 80, 0)],
		["cam_sphinx_front", Vector3(-700, 20, 0), Vector3(-1250, 100, 0)],
		["cam_town_aerial", Vector3(60, 60, 70), Vector3(-20, 0, 0)],
		["cam_town_west", Vector3(-160, 40, -60), Vector3(-30, 0, 0)],
	]
	for c in cams:
		if only == "" or String(c[0]).contains(only):
			await closeup(c[0], c[1], c[2])
	for v in views:
		if only != "" and not String(v[0]).contains(only):
			continue
		await view(v[0], v[1], v[2], v[3], v[4] if v.size() > 4 else 4.0)
	get_tree().quit()
