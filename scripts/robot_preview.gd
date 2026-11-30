extends Node3D
## Dev-only: pictures of the scrap robot (characters/robot) from all sides, its
## paint jobs, eyes and poses, for checking the model.
## godot --path . res://scenes/robot_preview.tscn -- --out=<dir>

const RobotModelScript := preload("res://scripts/robot_model.gd")


func _make(variant: int, at: Vector3, yaw: float) -> RobotModel:
	var m := Node3D.new()
	m.set_script(RobotModelScript)
	m.variant = variant
	m.faces_dir = "res://assets/characters/robot/faces"
	m.add_child((load("res://assets/characters/robot/robot.glb") as PackedScene).instantiate())
	add_child(m)
	m.position = at
	m.rotation.y = yaw
	return m


func _shot(cam: Camera3D, out: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(name + ".png"))


func _ready() -> void:
	var out := "/tmp/robot"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.global_shader_parameter_set("ps1_snap", 0.0)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(20, 20)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.42, 0.4, 0.36)
	pm.material = fm
	floor_mi.mesh = pm
	add_child(floor_mi)
	var cam := Camera3D.new()
	cam.fov = 30
	add_child(cam)
	cam.make_current()
	var r := _make(1, Vector3.ZERO, 0.0)
	await get_tree().process_frame
	r.set_process(false)
	var views := {"front": Vector3(0, 0.7, 3.2), "three_quarter": Vector3(2.2, 1.2, 2.2), "side": Vector3(3.2, 0.7, 0),
			"back_three_quarter": Vector3(-2.2, 1.2, -2.2), "back": Vector3(0, 0.9, -3.2), "top": Vector3(0.4, 3.3, 1.2)}
	for v in views:
		cam.position = views[v]
		cam.look_at(Vector3(0, 0.6, 0))
		await _shot(cam, out, "view_" + v)
	# poses
	for p in ["drive", "carry", "sweep", "compact", "sleep", "tinker"]:
		r.play_anim(p)
		cam.position = Vector3(2.2, 1.2, 2.2)
		cam.look_at(Vector3(0, 0.6, 0))
		await _shot(cam, out, "pose_" + p)
	r.play_anim("idle")
	r.set_sleeping(false)
	# eyes close up
	for e in ["neutral", "happy", "sad", "angry", "surprised", "inquisitive"]:
		r.set_expression(e)
		cam.position = Vector3(0, 1.02, 1.5)
		cam.look_at(Vector3(0, 1.0, 0))
		await _shot(cam, out, "eyes_" + e)
	# the four paint jobs
	r.queue_free()
	for v in 4:
		var m := _make(v + 1, Vector3(-1.5 + v, 0, 0), 0.35)
		m.set_process(false)
	cam.position = Vector3(0, 1.6, 5.5)
	cam.look_at(Vector3(0, 0.6, 0))
	await _shot(cam, out, "lineup")
	get_tree().quit()
