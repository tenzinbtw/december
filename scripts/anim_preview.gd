extends Node3D
## Dev-only: renders a character's walk/idle frames from several angles.
## godot --path . res://scenes/anim_preview.tscn -- --out=<dir> --glb=res://...glb

func _ready() -> void:
	var out := "/tmp/anim"
	var glb := "res://assets/characters/hedgehog/hedgehog.glb"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
		if a.begins_with("--glb="): glb = a.trim_prefix("--glb=")
	DirAccess.make_dir_recursive_absolute(out)
	var m: Node3D = load(glb).instantiate()
	add_child(m)
	PS1Materials.apply(m)
	RenderingServer.global_shader_parameter_set("ps1_snap", 0.0)
	var ap: AnimationPlayer = m.find_child("AnimationPlayer", true, false)
	for an in ap.get_animation_list():
		CharacterModel.make_stepped(ap.get_animation(an), CharacterModel.CLIP_FPS.get(an, 12.0))
	NpcPoses.add_to(m)   # the clips built in code (march, climb, ...: npc_poses.gd)
	print("anims: ", ap.get_animation_list())
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.5
	add_child(cam)
	var views := {"side": Vector3(3, 0.65, 0), "front": Vector3(0, 0.65, 3), "back34": Vector3(-2, 0.9, -2), "front34": Vector3(2, 0.9, 2)}
	var only := ["walk", "idle"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--anims="): only = Array(a.trim_prefix("--anims=").split(","))
	for anim in only:
		ap.play(anim)
		ap.pause()
		var n := 8 if anim in ["walk", "warm"] else (4 if anim != "peer" else 2)
		if NpcPoses.CLIPS.has(anim):
			n = NpcPoses.CLIPS[anim][2].size()
		var length := ap.get_animation(anim).length
		for v in views:
			cam.position = views[v]
			cam.look_at(Vector3(0, 0.62, 0))
			for f in n:
				ap.seek(length * f / n + 0.01, true)
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(out.path_join("%s_%s_%d.png" % [anim, v, f]))
	get_tree().quit()
