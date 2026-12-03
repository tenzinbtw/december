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
	n = DirAccess.get_files_at(out_dir).size()   # keep numbering across area changes
	_run()


func shot(label: String) -> void:
	print("shot ", label, " player at ", game.player.global_position)
	await RenderingServer.frame_post_draw
	n += 1
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_dir.path_join("%02d_%s.png" % [n, label]))


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func tap(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	Input.action_press(action)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(action)
	var r := InputEventAction.new()
	r.action = action
	r.pressed = false
	Input.parse_input_event(r)
	await get_tree().process_frame


func closeup(label: String, eye: Vector3, at: Vector3) -> void:
	var c := Camera3D.new()
	c.fov = 50
	game.add_child(c)
	c.global_position = eye
	c.look_at(at)
	var prev := get_viewport().get_camera_3d()
	c.make_current()
	await get_tree().create_timer(0.1, true, false, true).timeout
	await shot(label)
	prev.make_current()
	c.queue_free()


func box_open() -> bool:
	return game.box.visible and not game.box._typing


func press_interact() -> void:
	var act := "advance" if game.busy else "interact"
	var e := InputEventAction.new()
	e.action = act
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	var r := InputEventAction.new()
	r.action = act
	r.pressed = false
	Input.parse_input_event(r)
	await get_tree().process_frame


func finish_dialogue(shot_at := -1, label := "") -> void:
	var box: DialogueBox = game.box
	var i := 0
	while game.busy:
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


func _sweep() -> void:
	# dev: turn the camera in small steps to look for flicker
	await wait(1.0)
	var step := 4.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sweep-step="): step = float(a.trim_prefix("--sweep-step="))
		if a.begins_with("--at="):   # --at=x,z : start the sweep from there
			var p := a.trim_prefix("--at=").split(",")
			game.player.global_position = Vector3(float(p[0]), 1.0, float(p[1]))
			await wait(1.0)
	for i in 16:
		game.rig.rotation.y += deg_to_rad(step)
		await wait(0.15)
		await shot("sweep")
	get_tree().quit()


func _tour() -> void:
	# dev: the bigger beach, the cliff stairs, wading and kicking the ball
	await wait(1.0)
	var pl: Player = game.player
	await closeup("overview", Vector3(4, 9, -16), Vector3(-2, 0.5, 6))
	await closeup("cliff", Vector3(-1, 2.2, 3), Vector3(-5, 2.0, 12.5))
	await closeup("end_right", Vector3(24, 3, -2), Vector3(33, 1, 3))
	await closeup("fog_from_beach", Vector3(-3, 4.5, 2), Vector3(-5, 4.5, 20))
	await closeup("east_fog_from_beach", Vector3(4, 2.5, 6), Vector3(10, 4.5, 15))
	await closeup("west_fog_from_beach", Vector3(-14, 2.5, 6), Vector3(-20, 4.5, 15))
	await closeup("lifeguard", Vector3(9, 2.2, -5), Vector3(13.5, 1.2, -0.5))
	await closeup("boat", Vector3(-9, 1.8, -1), Vector3(-13, 0.2, -4.2))
	await closeup("tidepool", Vector3(9.0, 1.6, -3.4), Vector3(10.5, 0, -5.3))
	var ball: Node3D = null
	for c in game.get_children():
		if c is BeachBall: ball = c
	print("ball at ", ball.global_position)
	await walk_to(ball.global_position + Vector3(0, 0, -1.2))
	await walk_to(ball.global_position + Vector3(0, 0, 1.5), 1.5)
	await wait(0.25)
	await shot("kick")
	await wait(1.2)
	print("ball after kick ", ball.global_position)
	await shot("after_kick")
	# wade out to sea as far as allowed
	await walk_to(pl.global_position + Vector3(0, 0, -14), 6.0)
	print("stopped wading at ", pl.global_position)
	await shot("wading")
	await closeup("wading_side", pl.global_position + Vector3(2.5, 1.2, 1.5), pl.global_position + Vector3(0, 0.3, 0))
	# up the stairs
	await walk_to(Vector3(-3.5, 0, -3.0), 6.0)
	await walk_to(Vector3(-3.5, 0, 6.0), 6.0)
	await walk_to(Vector3(-5, 0, 10.8), 6.0)
	await walk_to(Vector3(-5, 0, 19.6), 8.0)
	print("after stairs ", pl.global_position)
	await shot("cliff_top")
	await closeup("fog_close", pl.global_position + Vector3(4, 1.5, -3), pl.global_position + Vector3(0, 1, 4))
	await walk_to(Vector3(-25, 0, 16.5), 6.0)
	print("west stop ", pl.global_position)
	await shot("west_edge")
	await walk_to(Vector3(-5, 0, 16.5), 6.0)
	await walk_to(Vector3(15, 0, 16.5), 8.0)
	print("east stop ", pl.global_position)
	await shot("east_edge")
	await closeup("fog_overview", Vector3(-5, 10, 2), Vector3(-5, 3.6, 17))
	await walk_to(Vector3(-5, 0, 14.6), 3.0)
	game.rig.rotation.y = PI
	await wait(0.5)
	await shot("view_from_top")
	get_tree().quit()


## Every line of the current conversation, a screenshot of each.
func shoot_dialogue(label: String) -> void:
	var k := 0
	while game.busy:
		await wait(0.9)
		if game.box.visible or game.cues.phone_view.visible:
			k += 1
			await shot("%s_%02d" % [label, k])
		await press_interact()
		await wait(0.2)


func _phone_scene() -> void:
	# dev: Lone Cove after the opening: phone hidden until Tenturong, the
	# reflection in the phone, Tenturong leaves, fog blocked, sleep on the chair
	await wait(1.0)
	var pl: Player = game.player
	if not game.scene_file_path.ends_with("main.tscn"):
		await wait(1.5)
		await shot("next_morning")
		print("arrived in ", game.scene_file_path, " flags ", GameState.flags)
		get_tree().quit()
		return
	var phone: PickupItem = game.get_node("Phone")
	var tent: NPC = game.get_node("Tenturong")
	print("phone visible before talking: ", phone.visible)
	var h := pl.global_position + Vector3(0, 0.6, 0)
	await shot("fog_follow_cam")
	await closeup("fog_front", h + Vector3(0.3, 0.3, -2.0), h)
	await closeup("fog_side", h + Vector3(2.0, 0.2, 0.2), h)
	await closeup("fog_back", h + Vector3(-0.3, 0.5, 2.0), h)
	pl.global_position = tent.global_position + Vector3(0.6, 0.2, -0.6)
	await wait(0.5)
	print("nearest ", pl.nearest, " frozen ", pl.frozen, " busy ", game.busy)
	await press_interact()
	await shoot_dialogue("first_talk")
	print("phone visible after talking: ", phone.visible, " flags ", GameState.flags)
	await shot("phone_appears")
	pl.global_position = phone.global_position + Vector3(0.4, 0.3, 0.2)
	await wait(0.5)
	await press_interact()
	await shoot_dialogue("phone")
	print("saw_reflection ", GameState.flags.get("saw_reflection", false))
	h = pl.global_position + Vector3(0, 0.6, 0)
	await closeup("nofog_front", h + Vector3(0.3, 0.3, -2.0), h)
	pl.global_position = tent.global_position + Vector3(0.6, 0.2, -0.6)
	await wait(0.5)
	await press_interact()
	await shoot_dialogue("what_happened")
	print("tenturong visible ", tent.visible, " flags ", GameState.flags)
	await shot("tenturong_gone")
	pl.global_position = Vector3(-5, 4.2, 19.6)
	await wait(0.3)
	await walk_to(Vector3(-5, 0, 21.5), 2.0)
	await shoot_dialogue("fog")
	print("after fog at ", pl.global_position, " changing ", GameState.changing)
	var spot: Node3D = game.get_node("SleepSpot")
	print("sleep spot at ", spot.global_position, " visible ", spot.visible)
	pl.global_position = spot.global_position + Vector3(0, 0.6, -0.8)
	await wait(0.6)
	await shot("chair_prompt")
	await press_interact()
	await shoot_dialogue("sleep")
	# the next area's capture node takes over after the loading screen


func _city_trip() -> void:
	# dev: beach fog -> loading screen -> Green District tour -> back to the beach
	await wait(1.0)
	var pl: Player = game.player
	if game.scene_file_path.ends_with("main.tscn"):
		if GameState.flags.get("_toured_city", false):
			await wait(1.0)
			await shot("back_on_beach")
			get_tree().quit()
			return
		pl.global_position = Vector3(-5, 4.2, 17.5)
		await wait(0.5)
		await walk_to(Vector3(-5, 0, 23.0), 1.6)
		await shot("loading_to_city")
		return
	# in the city
	await wait(1.0)
	await shot("arrive")
	await closeup("entrance", Vector3(0, 2.2, 4), Vector3(0, 3.5, -30))
	await closeup("street", Vector3(-3, 1.7, -18), Vector3(2, 4.5, -48))
	await closeup("plaza", Vector3(9, 2.2, -36), Vector3(0, 5, -52))
	await closeup("cross_west", Vector3(-11, 2.0, -54), Vector3(-40, 4, -50))
	await closeup("cross_east", Vector3(11, 2.0, -50), Vector3(40, 4, -54))
	await closeup("north", Vector3(0, 2.0, -70), Vector3(0, 9, -120))
	await closeup("overview", Vector3(30, 34, 18), Vector3(0, 0, -48))
	await closeup("leaves_close", pl.global_position + Vector3(2, 1.5, 2), pl.global_position + Vector3(0, 2.5, -3))
	await closeup("fog_south", Vector3(0, 2.0, -12), Vector3(0, 2.0, 10))
	await walk_to(Vector3(0, 0, -20), 8.0)
	await shot("walked_in")
	for i in 8:
		game.rig.rotation.y += deg_to_rad(45)
		await wait(0.2)
		await shot("look_%d" % i)
	await walk_to(Vector3(-6.5, 0, -30), 6.0)
	print("west pavement ", pl.global_position)
	GameState.flags["_toured_city"] = true
	await walk_to(Vector3(1.5, 0, -20), 6.0)
	await walk_to(Vector3(1.5, 0, -6), 8.0)
	print("near south fog ", pl.global_position)
	await walk_to(Vector3(0, 0, 9), 4.5)


func _neon_trip() -> void:
	# dev: overgrown north fog -> loading screen -> Downtown Vancouver walk -> back to the city
	await wait(1.0)
	var pl: Player = game.player
	if game.scene_file_path.ends_with("overgrown_1.tscn"):
		if GameState.flags.get("_toured_neon", false):
			await wait(1.0)
			print("back in the city at ", pl.global_position)
			await shot("back_in_city")
			get_tree().quit()
			return
		pl.global_position = Vector3(0, 0.5, -92)
		await wait(0.5)
		await walk_to(Vector3(0, 0, -106), 4.0)
		await shot("loading_to_neon")
		return
	# in Downtown Vancouver
	await wait(1.0)
	print("arrived in neon at ", pl.global_position)
	await shot("neon_arrive")
	await walk_to(Vector3(0, 0, -30), 12.0)
	print("avenue ", pl.global_position)
	await walk_to(Vector3(-1, 0, -19.2), 4.0)
	await walk_to(Vector3(-13, 0, -19.2), 6.0)
	print("alley end ", pl.global_position)
	await shot("neon_alley")
	await walk_to(Vector3(-1, 0, -19.2), 6.0)
	await walk_to(Vector3(2, 0, -44), 10.0)
	print("square ", pl.global_position, " y=", pl.global_position.y)
	await walk_to(Vector3(0, 0, -64), 10.0)
	await walk_to(Vector3(4, 0, -80), 8.0)
	print("casino forecourt ", pl.global_position)
	await walk_to(Vector3(9, 0, -80), 3.0)
	print("pushed toward casino door ", pl.global_position)
	await shot("neon_casino")
	await walk_to(Vector3(4, 0, -88), 4.0)
	await walk_to(Vector3(0, 0, -96), 8.0)
	print("north fog ", pl.global_position)
	await walk_to(Vector3(-2, 0, -48), 16.0)
	await walk_to(Vector3(-31, 0, -48), 12.0)
	print("west fog ", pl.global_position)
	await walk_to(Vector3(24.5, 0, -48), 20.0)
	await walk_to(Vector3(25.2, 0, -62), 8.0)
	print("north alley end ", pl.global_position)
	await walk_to(Vector3(25.2, 0, -48), 8.0)
	await walk_to(Vector3(31, 0, -48), 8.0)
	print("east fog ", pl.global_position)
	GameState.flags["_toured_neon"] = true
	await walk_to(Vector3(0, 0, -48), 12.0)
	await walk_to(Vector3(0, 0, 12), 22.0)


func _step_test() -> void:
	# dev: stepping up kerbs and the plaza edge, and the jump lean
	await wait(1.0)
	var pl: Player = game.player
	pl.global_position = Vector3(0, 0.5, -34)
	await wait(0.5)
	await walk_to(Vector3(0, 0, -43), 5.0)
	print("plaza step: y=", pl.global_position.y, " z=", pl.global_position.z)
	await walk_to(Vector3(0, 0, -30), 5.0)
	await walk_to(Vector3(6.5, 0, -30), 5.0)
	print("kerb step: y=", pl.global_position.y, " x=", pl.global_position.x)
	for k in 4:
		Input.action_press("move_forward")
		await wait(0.25 + 0.17 * k)
		await tap("jump")
		await wait(0.2)
		await closeup("jump_%d" % k, pl.global_position + game.rig.global_basis.z * 2.5 + Vector3(0, 0.6, 0), pl.global_position + Vector3(0, 0.5, 0))
		Input.action_release("move_forward")
		await wait(0.6)
	get_tree().quit()


func _jump_test() -> void:
	# dev: frame-by-frame look at a running jump and a standing jump
	await wait(1.0)
	var pl: Player = game.player
	pl.global_position = Vector3(0, 0.5, -20)
	await wait(0.6)
	Input.action_press("move_forward")
	await wait(0.7)
	await tap("jump")
	for i in 18:
		await shot("run_jump")
		await wait(0.05)
	Input.action_release("move_forward")
	await wait(0.8)
	await tap("jump")
	for i in 14:
		await shot("stand_jump")
		await wait(0.05)
	await wait(0.8)
	for k in 2:
		await tap("jump")
		await wait(0.22)
		Engine.time_scale = 0.0
		var c: Vector3 = game.rig.global_basis.x
		await closeup("jump_side_%d" % k, pl.global_position + c * 2.2 + Vector3(0, 0.5, 0), pl.global_position + Vector3(0, 0.45, 0))
		await closeup("jump_back_%d" % k, pl.global_position + game.rig.global_basis.z * 2.2 + Vector3(0, 0.6, 0), pl.global_position + Vector3(0, 0.45, 0))
		Engine.time_scale = 1.0
		await wait(1.0)
	get_tree().quit()


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--looks="):
			# dev: --looks="ex,ey,ez,ax,ay,az;..." one screenshot from each eye toward each point
			await wait(1.0)
			var i := 0
			for l in a.trim_prefix("--looks=").split(";"):
				var v := l.split_floats(",")
				i += 1
				await closeup("look_%d" % i, Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]))
			get_tree().quit()
			return
		if a == "--spin":
			# dev: hold Shift: curl, rev up to top speed, steer, hop, uncurl.
			await wait(1.5)
			var pl: Player = game.player
			if pl.model.has_node("HeadFog"):
				pl.model.get_node("HeadFog").free()   # show the ball itself
			await wait(1.5)
			if game.busy:
				await finish_dialogue()
			pl.frozen = false
			game.busy = false
			await wait(0.3)
			var side_cam := Camera3D.new()
			side_cam.fov = 45
			game.add_child(side_cam)
			await shot("spin_0_stand")
			Input.action_press("spin")
			Input.action_press("move_forward")
			var t := 0.0
			var start := pl.global_position
			var shots := {0.1: "spin_1_curl", 0.5: "spin_2_rev", 1.2: "spin_3_top", 1.9: "spin_5_turning"}
			var side_shots := {0.3: "spin_side_a", 1.0: "spin_side_b"}
			var bonks := [0]
			pl.bonked.connect(func(): bonks[0] += 1; print("  BONK at t=%.2f" % t))
			while t < 3.2:
				await get_tree().physics_frame
				t += get_physics_process_delta_time()
				if absf(t - 1.5) < 0.009:
					Input.action_press("move_left")   # steer while flat out
				if absf(t - 2.4) < 0.009:
					Input.action_release("move_left")
					await tap("jump")
				if int(t * 60) % 15 == 0:
					print("t=%.2f v=%.2f pos=%s floor=%s" % [t, Vector3(pl.velocity.x, 0, pl.velocity.z).length(), pl.global_position, pl.is_on_floor()])
				for k: float in shots:
					if absf(t - k) < 0.009:
						await shot(shots[k])
				for k: float in side_shots:
					if absf(t - k) < 0.009:
						var fwd := Vector3(pl.velocity.x, 0, pl.velocity.z).normalized()
						var sd := fwd.cross(Vector3.UP).normalized()
						side_cam.global_position = pl.global_position + sd * 1.6 + Vector3.UP * 0.5
						side_cam.look_at(pl.global_position + Vector3.UP * 0.3)
						side_cam.make_current()
						await shot(side_shots[k])
						(game.rig.get_node("SpringArm3D/Camera3D") as Camera3D).make_current()
			print("rolled %.2f m in 3.2 s, bonks=%d" % [(pl.global_position - start).length(), bonks[0]])
			Input.action_release("spin")
			Input.action_release("move_forward")
			await wait(0.05)
			await shot("spin_7_uncurl")
			await wait(0.5)
			print("after uncurl v=%.2f spinning=%s" % [Vector3(pl.velocity.x, 0, pl.velocity.z).length(), pl.spinning])
			await shot("spin_8_after")
			get_tree().quit()
			return
		if a == "--dive":
			# dev: jump, dive, belly flop, slide; side-on shots of each stage
			await wait(1.5)
			var pl: Player = game.player
			pl.frozen = false
			game.busy = false
			await wait(0.3)
			var cam := Camera3D.new()
			cam.fov = 45
			game.add_child(cam)
			cam.make_current()
			var fwd := Vector3(sin(pl.model.rotation.y), 0, cos(pl.model.rotation.y))
			var side := fwd.cross(Vector3.UP).normalized()
			var follow := func():
				cam.global_position = pl.global_position + side * 3.2 + Vector3.UP * 0.9 + fwd * 0.6
				cam.look_at(pl.global_position + Vector3.UP * 0.45 + fwd * 0.6)
			follow.call()
			await shot("dive_0_stand")
			Input.action_press("jump")
			await get_tree().physics_frame
			await get_tree().physics_frame
			Input.action_release("jump")
			await wait(0.18)
			Input.action_press("jump")
			await get_tree().physics_frame
			await get_tree().physics_frame
			Input.action_release("jump")
			var start := pl.global_position
			var t := 0.0
			var last := -1
			while t < 2.2:
				await get_tree().physics_frame
				t += get_physics_process_delta_time()
				follow.call()
				if pl.dive != last:
					print("t=%.2f dive=%d pos=%s travelled=%.2f" % [t, pl.dive, pl.global_position, (pl.global_position - start).length()])
					last = pl.dive
					if pl.dive != 0:
						await shot("dive_%d" % pl.dive)
				if pl.dive == Player.Dive.SLIDE and int(t * 10) % 2 == 0:
					print("  slide v=%.2f" % Vector3(pl.velocity.x, 0, pl.velocity.z).length())
			print("end pos=%s travelled=%.2f" % [pl.global_position, (pl.global_position - start).length()])
			await shot("dive_9_after")
			get_tree().quit()
			return
		if a.begins_with("--heights="):
			# dev: --heights=x0,x1,z0,z1 (in half metres) prints the ground height in half metres (layer 1 only)
			await wait(1.0)
			var hr := a.trim_prefix("--heights=").split_floats(",")
			var hspace := game.get_world_3d().direct_space_state
			for z in range(int(hr[3]), int(hr[2]) - 1, -1):
				var row := "%5.1f " % (z * 0.5)
				for x in range(int(hr[0]), int(hr[1]) + 1):
					var q := PhysicsRayQueryParameters3D.create(Vector3(x, 30, z) * 0.5, Vector3(x, -40, z) * 0.5, 1, [game.player.get_rid()])
					var hit := hspace.intersect_ray(q)
					row += ("%2d" % roundi(hit.position.y * 2.0)) if hit else " ?"
				print(row)
			get_tree().quit()
			return
		if a.begins_with("--probe="):
			# dev: --probe=x0,x1,z0,z1 prints a map of what's underfoot (. sand, # rock, | other)
			await wait(1.0)
			var r := a.trim_prefix("--probe=").split_floats(",")
			var space := game.get_world_3d().direct_space_state
			for z in range(int(r[3]), int(r[2]) - 1, -1):
				var row := "%4d " % z
				for x in range(int(r[0]), int(r[1]) + 1):
					var q := PhysicsRayQueryParameters3D.create(Vector3(x, 20, z), Vector3(x, -20, z), 1, [game.player.get_rid()])
					var hit := space.intersect_ray(q)
					var nm: String = String(hit.collider.get_parent().name) if hit else ""
					row += "." if nm.begins_with("sand") or nm.begins_with("wet") else ("#" if nm.contains("rock") else ("~" if hit and hit.position.y < -0.3 else "|"))
				print(row)
			get_tree().quit()
			return
	if OS.get_cmdline_user_args().has("--sneak-test"):
		await _sneak_test()
		return
	if OS.get_cmdline_user_args().has("--early-shell"):
		await _early_shell()
		return
	if OS.get_cmdline_user_args().has("--shell-quest"):
		await _shell_quest()
		return
	if OS.get_cmdline_user_args().has("--buy-shell"):
		await _buy_shell()
		return
	if OS.get_cmdline_user_args().has("--moat-test"):
		await _moat_test()
		return
	if OS.get_cmdline_user_args().has("--fish-test"):
		await _fish_test()
		return
	if OS.get_cmdline_user_args().has("--shop-test"):
		await _shop_test()
		return
	if OS.get_cmdline_user_args().has("--phone-scene"):
		await _phone_scene()
		return
	if OS.get_cmdline_user_args().has("--jump-test"):
		await _jump_test()
		return
	if OS.get_cmdline_user_args().has("--step-test"):
		await _step_test()
		return
	if OS.get_cmdline_user_args().has("--neon-trip"):
		await _neon_trip()
		return
	if OS.get_cmdline_user_args().has("--city-trip"):
		await _city_trip()
		return
	if OS.get_cmdline_user_args().has("--tour"):
		await _tour()
		return
	if OS.get_cmdline_user_args().has("--sweep"):
		await _sweep()
		return
	await wait(0.5)
	var k := 0
	while game.busy:
		if box_open():
			await wait(1.0)
			k += 1
			await shot("intro_%02d" % k)
			await press_interact()
		await wait(0.2)
	await wait(0.5)
	await shot("beach_start")
	var npc: Node3D = game.get_node("Tenturong")
	await wait(0.4)
	await closeup("tent_warm", npc.global_position + Vector3(1.3, 0.9, 1.0), npc.global_position + Vector3(0, 0.45, 0))
	await closeup("tent_warm_side", npc.global_position + Vector3(-1.4, 0.8, 0.3), npc.global_position + Vector3(0.3, 0.45, -0.3))
	# mouse look: swing right and tilt down a bit
	for i in 10:
		var m := InputEventMouseMotion.new()
		m.relative = Vector2(14, 5)
		m.screen_relative = Vector2(14, 5)
		Input.parse_input_event(m)
		await get_tree().process_frame
	await wait(0.2)
	await shot("mouse_look")
	for i in 10:
		var m := InputEventMouseMotion.new()
		m.relative = Vector2(-14, -12)
		m.screen_relative = Vector2(-14, -12)
		Input.parse_input_event(m)
		await get_tree().process_frame
	await wait(0.2)
	await shot("mouse_look_up")
	await walk_to(Vector3(-0.6, 0, -2.6))
	await tap("jump")
	await wait(0.22)
	await shot("jump")
	await wait(0.6)
	await shot("footprints")
	await walk_to(Vector3(-1.6, 0, -1.6))
	await walk_to(Vector3(-2.3, 0, 0.5))
	await shot("near_tenturong")
	game.player.nearest = npc
	await press_interact()
	await finish_dialogue(1, "talk_tenturong")
	var phone: Node3D = game.get_node("Phone")
	await walk_to(phone.global_position + Vector3(0.7, 0, 0.4))
	await shot("found_phone")
	await closeup("phone_close", phone.global_position + Vector3(0.5, 0.6, 0.5), phone.global_position)
	await closeup("chair_close", Vector3(7.2, 1.6, 3.6), Vector3(5.4, 0.7, 2.0))
	await closeup("prints_close", game.player.global_position + Vector3(1.2, 1.4, 1.6), game.player.global_position + Vector3(0.6, 0, 1.0))
	await press_interact()
	await finish_dialogue(1, "pickup_phone")
	await tap("inventory")
	await wait(0.5)
	await shot("inventory")
	await tap("inventory")
	await wait(0.3)
	await walk_to(Vector3(-2.3, 0, 0.4))
	await press_interact()
	await finish_dialogue(2, "show_phone")
	await wait(0.5)
	await wait(0.3)
	get_tree().quit()


## Drives a conversation that may include the shell game. wrong = pick wrong.
func _play_through(label: String, wrong := false, every := 1, picks: Array = []) -> void:
	var sg: ShellGame = game.get_node_or_null("ShellGame")
	var k := 0
	var shot_game := 0
	while game.busy:
		await wait(0.25)
		if game.box._choosing:
			# choose the option containing picks[0] (or the first option if none left)
			await wait(0.3)
			k += 1
			await shot("%s_%02d_choice" % [label, k])
			if not picks.is_empty():
				var want: String = picks.pop_front()
				for i in game.box._option_labels.size():
					if want in game.box._option_labels[i].text:
						game.box._sel = i
				game.box._paint_options()
			await press_interact()
			continue
		if sg and sg.picking:
			await wait(0.3)
			await shot("%s_pick_%d" % [label, shot_game])
			shot_game += 1
			var a := sg.answer()
			sg.pick((a + 1) % 3 if wrong else a)
			await wait(0.6)
			await shot("%s_reveal_%d" % [label, shot_game])
			continue
		if game.box.visible:
			await wait(0.7)
			k += 1
			if k % every == 0:
				await shot("%s_%02d" % [label, k])
			await press_interact()
		elif sg and sg._layer.visible and shot_game == 0:
			await wait(1.2)
			await shot("%s_shuffle" % label)
			shot_game = -10
		elif game.cues and game.get("_flash") and game._flash.color.a > 0.0:
			await shot("%s_zap" % label)


func _buy_shell() -> void:
	# dev: buy the gold shell off Bubbly Guppo: first too poor, then with 60 beads
	await wait(0.6)
	for f in ["woke_up", "met_tenturong", "has_phone", "saw_reflection", "tenturong_left", "slept",
			"woke_day", "fined", "shell_hop_1", "shell_hop_2", "shell_hop_3", "shell_hop_4",
			"goldfish_has_shell", "asked_goldfish"]:
		GameState.flags[f] = true
	await _play_through("morning")
	var pl: Player = game.player
	var gf: Node3D = game.get_node("Goldfish")
	var g := gf.global_position
	GameState.beads = 20
	pl.global_position = g + Vector3(-1.25, 0.3, 0.75)
	await wait(0.5)
	await press_interact()
	await _play_through("poor", false, 1, ["buy", "Pay", "Bye"])
	print("too poor: beads ", GameState.beads, " bought_gold_shell=", GameState.flags.get("bought_gold_shell"),
			" cant_afford=", GameState.flags.get("cant_afford"))
	GameState.beads = 60
	await press_interact()
	await _play_through("rich", false, 1, ["buy", "Pay"])
	print("bought: beads ", GameState.beads, " bought_gold_shell=", GameState.flags.get("bought_gold_shell"),
			" has_gold_shell=", GameState.flags.get("has_gold_shell"), " items ", GameState.inventory.map(func(i): return i.name),
			" held shell visible=", game._held_shell.visible if game._held_shell else null)
	await closeup("guppo_after_buy", g + Vector3(-1.4, 1.1, 0.6), g + Vector3(0, 0.8, 0))
	await press_interact()
	await _play_through("after", false, 1, ["Bye"])
	get_tree().quit()


func _shell_quest() -> void:
	# dev: Lone Cove the next morning: wake up, the soldiers' fine, the gold
	# shell hopping to the goldfish, a lost and a won shell game, paying the fine
	await wait(0.6)
	if not game.scene_file_path.ends_with("beach_day.tscn"):
		print("arrived in ", game.scene_file_path)
		await wait(1.0)
		await shot("arrived")
		get_tree().quit()
		return
	var pl: Player = game.player
	if not GameState.flags.get("slept", false):
		# started straight in the morning scene: pretend the night's story happened
		for f in ["woke_up", "met_tenturong", "has_phone", "saw_reflection", "tenturong_left", "slept"]:
			GameState.flags[f] = true
		var fog := pl.model.get_node_or_null("HeadFog")
		if fog:
			fog.queue_free()
	await _play_through("morning")
	await shot("morning")
	await closeup("overview", Vector3(4, 9, -16), Vector3(4, 0.5, 4))
	await closeup("soldiers", Vector3(-4.2, 1.6, 6.8), Vector3(-5, 0.8, 10.3))
	var gf: Node3D = game.get_node("Goldfish")
	var g := gf.global_position
	await closeup("goldfish", g + Vector3(-3.2, 1.4, 0.8), g + Vector3(0, 0.8, 0))
	await closeup("goldfish_close", g + Vector3(-1.3, 1.3, 0.3), g + Vector3(0, 1.1, 0))
	await walk_to(Vector3(-5, 0, 7.5), 8.0)
	await walk_to(Vector3(-5, 0, 10.0), 3.0)
	await _play_through("fine")
	print("flags after fine ", GameState.flags)
	await walk_to(Vector3(-5, 0, 13.0), 2.5)
	print("tried the stairs, stopped at ", pl.global_position)
	await shot("blocked")
	var shell: HoppingShell = game.get_node("GoldShell")
	for i in 4:
		pl.global_position = shell.global_position + Vector3(-0.7, 0.3, 0.5)
		await wait(0.5)
		pl.face_towards(shell.global_position)
		await shot("shell_%d" % i)
		print("shell ", i, " at ", shell.global_position, " nearest ", pl.nearest)
		await press_interact()
		await wait(0.35)
		await shot("shell_%d_pop" % i)
		await wait(1.4)
		await _play_through("hop_%d" % i)
	await wait(0.5)
	print("flags after hops ", GameState.flags)
	await closeup("goldfish_has_shell", g + Vector3(-1.4, 1.1, 0.6), g + Vector3(0, 0.8, 0))
	pl.global_position = gf.global_position + Vector3(-1.25, 0.3, 0.75)
	await wait(0.5)
	await press_interact()
	await _play_through("ask", true, 1, ["play"])
	print("after losing: won=", GameState.flags.get("won_shell_game"), " pos ", pl.global_position)
	await press_interact()
	await _play_through("again", false, 1, ["play"])
	print("after winning: flags ", GameState.flags, " items ", GameState.inventory.map(func(i): return i.name))
	await closeup("goldfish_after", g + Vector3(-1.4, 1.1, 0.6), g + Vector3(0, 0.8, 0))
	await press_interact()
	await _play_through("chat", false, 1, ["Where", "charge", "gun", "Bye"])
	print("after chatting: eel_wants_gun=", GameState.flags.get("eel_wants_gun"))
	game.cue_eel_shock([])   # once more, just for a look at the zap
	await wait(0.45)
	await shot("zap_a")
	await wait(0.2)
	await shot("zap_b")
	await wait(1.4)
	var corp: Node3D = game.get_node("Corporal")
	pl.global_position = corp.global_position + Vector3(0.3, 0.3, -1.2)
	await wait(0.5)
	await press_interact()
	await _play_through("pay")
	print("after paying: flags ", GameState.flags, " items ", GameState.inventory.map(func(i): return i.name))
	await shot("stairs_open")
	await walk_to(Vector3(-5, 0, 13.0), 3.0)
	await walk_to(Vector3(-5, 0, 19.6), 8.0)
	print("after stairs ", pl.global_position)
	await shot("top_of_stairs")
	get_tree().quit()


func _early_shell() -> void:
	# dev: chase the gold shell to Bubbly Guppo BEFORE the soldiers fine Joshpyn
	await wait(0.6)
	for f in ["woke_up", "met_tenturong", "has_phone", "saw_reflection", "tenturong_left", "slept", "woke_day"]:
		GameState.flags[f] = true
	var pl: Player = game.player
	var fog := pl.model.get_node_or_null("HeadFog")
	if fog:
		fog.queue_free()
	await _play_through("morning")
	var shell: HoppingShell = game.get_node("GoldShell")
	for i in 4:
		pl.global_position = shell.global_position + Vector3(-0.7, 0.3, 0.5)
		await wait(0.5)
		await press_interact()
		await wait(1.8)
		await _play_through("early_hop_%d" % i)
	var gf: Node3D = game.get_node("Goldfish")
	pl.global_position = gf.global_position + Vector3(-1.25, 0.3, 0.75)
	await wait(0.5)
	await press_interact()
	await _play_through("mine", false, 1, ["Bye"])
	print("before fine: asked_goldfish=", GameState.flags.get("asked_goldfish"))
	pl.global_position = Vector3(-5, 0.5, 7.5)
	await wait(0.4)
	await walk_to(Vector3(-5, 0, 10.0), 3.0)
	await _play_through("fine_after_guppo")
	pl.global_position = gf.global_position + Vector3(-1.25, 0.3, 0.75)
	await wait(0.5)
	await press_interact()
	await _play_through("ask_after_fine", false, 1, ["Bye"])
	print("after fine: asked_goldfish=", GameState.flags.get("asked_goldfish"))
	get_tree().quit()


func _sneak_test() -> void:
	# dev: try to get past the soldiers without paying the fine
	await wait(0.6)
	for f in ["woke_up", "met_tenturong", "has_phone", "saw_reflection", "tenturong_left", "slept", "woke_day"]:
		GameState.flags[f] = true
	var pl: Player = game.player
	var fog := pl.model.get_node_or_null("HeadFog")
	if fog:
		fog.queue_free()
	await _play_through("morning")
	# round the east side of the soldiers (missing the checkpoint), then up the steps
	for leg in [[Vector3(-1.5, 0, 7.5), 0], [Vector3(-1.5, 0, 11.6), 1], [Vector3(-5, 0, 12.0), 2], [Vector3(-5, 0, 16.0), 3]]:
		await walk_to(leg[0], 5.0)
		await wait(0.2)
		if game.busy:
			await shot("sneak_%d" % leg[1])
			await _play_through("sneak_%d" % leg[1])
			await wait(0.6)
	print("sneak 1: pos=", pl.global_position, " fined=", GameState.flags.get("fined"))
	# again, now fined: round the west side
	for leg in [[Vector3(-8.5, 0, 9.0), 4], [Vector3(-8.5, 0, 11.8), 5], [Vector3(-5, 0, 12.2), 6], [Vector3(-5, 0, 16.0), 7]]:
		await walk_to(leg[0], 5.0)
		await wait(0.2)
		if game.busy:
			await _play_through("sneak_%d" % leg[1])
			await wait(0.6)
	print("sneak 2: pos=", pl.global_position)
	# dropped straight onto the stairs (past the foot trigger): the wall holds
	pl.global_position = Vector3(-5, 2.0, 13.8)
	await wait(0.3)
	await walk_to(Vector3(-5, 0, 22.0), 5.0)
	if game.busy:
		await _play_through("sneak_fog")
	await wait(0.3)
	print("on stairs: pos=", pl.global_position, " area=", get_tree().current_scene.scene_file_path)
	await shot("sneak_stairs")
	get_tree().quit()


## dev: the Beach Kid's moat game on daytime Lone Cove. Run with --skip-intro
## and --moat-auto=<px per second>,<round to fail on the first go> so the
## autopilot traces; then the retry, the pink shell and the walrus's trade.
func _moat_test() -> void:
	await wait(0.8)
	var kid: NPC = null
	var walrus: NPC = null
	for o in get_tree().get_nodes_in_group("npc"):
		if o.npc_id == "beach kid":
			kid = o
		elif o.npc_id == "snack vendor":
			walrus = o
	var pl: Player = game.player
	await closeup("castle_before", Vector3(0.9, 1.2, -2.8), Vector3(-1.2, 0.2, -1.2))
	pl.global_position = kid.global_position + Vector3(0.8, 0.3, 0.2)
	await wait(0.5)
	pl.nearest = kid
	await press_interact()
	await _moat_through("kid", ["Sure", "again"])
	print("after the moat: flags ", GameState.flags, " items ", game.inventory.map(func(i): return i.name))
	pl.global_position = kid.global_position + Vector3(2.5, 0.3, 2.0)
	await wait(0.4)
	await closeup("castle_moat", Vector3(-1.6, 1.4, -3.4), Vector3(-1.6, 0.1, -1.2))
	await closeup("castle_moat_top", Vector3(-1.6, 2.6, 0.2), Vector3(-1.6, 0.0, -1.2))
	pl.global_position = kid.global_position + Vector3(0.8, 0.3, 0.2)
	await wait(0.4)
	pl.nearest = kid
	await press_interact()
	await _moat_through("kid_after", [])
	pl.global_position = walrus.global_position + Vector3(2.2, 0.3, -1.0)
	await wait(0.5)
	pl.nearest = walrus
	await press_interact()
	await _moat_through("walrus", ["Swap"])
	print("after the trade: flags ", GameState.flags, " items ", game.inventory.map(func(i): return i.name))
	await tap("inventory")
	await wait(0.5)
	await shot("inventory")
	await tap("inventory")
	get_tree().quit()


## dev: the stork takes the jawbreaker, then the fisherman's fishing game.
## Run with --skip-intro and --fish-auto=<skill 0..1>[,<fish id>] so the first
## fish plays itself.
func _fish_test() -> void:
	await wait(0.8)
	var stork: NPC = null
	var fisher: NPC = null
	for o in get_tree().get_nodes_in_group("npc"):
		if o.npc_id == "stork":
			stork = o
		elif o.npc_id == "fisherman":
			fisher = o
	var pl: Player = game.player
	GameState.flags["has_jawbreaker"] = true
	game.inventory.append({"name": "Jawbreaker", "description": "test", "icon": Snacks.TRADES["Jawbreaker"].icon})
	await closeup("stork_wading", Vector3(-7.4, 1.3, -4.6), Vector3(-9.2, 0.4, -6.9))
	pl.global_position = stork.global_position + Vector3(1.0, 0.3, 0.8)
	await wait(0.5)
	pl.nearest = stork
	await press_interact()
	await _moat_through("stork", ["Jawbreaker"])
	print("after the stork: flags ", GameState.flags, " items ", game.inventory.map(func(i): return i.name))
	await closeup("stork_ashore", Vector3(-6.4, 1.2, 1.2), Vector3(-8.4, 0.6, -0.6))
	var sp := stork.global_position
	await closeup("stork_candy", sp + Vector3(-1.0, 1.3, -1.4), sp + Vector3(0, 1.1, 0))
	await closeup("stork_candy_side", sp + Vector3(1.4, 1.2, -1.0), sp + Vector3(0, 1.1, 0))
	var fw: Vector3 = (stork.model as CharacterModel).face_forward()
	var fp: Vector3 = (stork.model as CharacterModel).face_point()
	await closeup("stork_beak_profile", fp + fw.cross(Vector3.UP).normalized() * 0.9 + Vector3(0, 0.1, 0), fp + fw * 0.2)
	await closeup("stork_beak_front", fp + fw * 1.0 + fw.cross(Vector3.UP).normalized() * 0.4 + Vector3(0, 0.15, 0), fp + fw * 0.1)
	pl.global_position = fisher.global_position + Vector3(1.6, 0.3, 0.6)
	await wait(0.5)
	pl.nearest = fisher
	await press_interact()
	await _moat_through("fisher", ["How", "fish!", "Later"])
	print("after fishing: beads ", GameState.beads, " flags ", GameState.flags)
	get_tree().quit()


## The walrus's shop screen: buy what 12 beads will stretch to, then leave.
func _shop_test() -> void:
	await wait(0.8)
	var walrus: NPC = null
	for o in get_tree().get_nodes_in_group("npc"):
		if o.npc_id == "snack vendor":
			walrus = o
	GameState.earn_beads(12)
	game.flags["met_snack_vendor"] = true
	game.player.global_position = walrus.global_position + Vector3(1.0, 0.3, 0.8)
	await wait(0.5)
	game.player.nearest = walrus
	await press_interact()
	var k := 0
	while game.busy:
		await wait(0.25)
		var shop: SnackShop = game.get_node_or_null("SnackShop")
		if shop and shop.visible:
			await wait(0.4)
			await shot("shop_01_open")
			shop._move(1)
			await wait(0.3)
			await shot("shop_02_sea_pop")
			shop.buy(1)
			await wait(0.15)
			await shot("shop_03_bought")
			await wait(0.6)
			shop.buy(2)
			await wait(0.1)
			await shot("shop_04_too_dear")
			await wait(0.6)
			shop._point(shop._buy_rect(0).get_center())
			await wait(0.2)
			await shot("shop_05_hover_buy")
			shop.buy(0)
			await wait(0.6)
			await shot("shop_06_after")
			shop.close()
			continue
		if game.box._choosing:
			await wait(0.3)
			for i in game.box._option_labels.size():
				if "snacks" in game.box._option_labels[i].text:
					game.box._sel = i
			game.box._paint_options()
			k += 1
			await shot("shop_choice_%02d" % k)
			await press_interact()
			continue
		if game.box.visible:
			await wait(0.6)
			k += 1
			await shot("shop_talk_%02d" % k)
			await press_interact()
	print("shop: beads ", GameState.beads, " items ", game.inventory.map(func(i): return i.name), " bought ", game.flags.get("bought"))
	get_tree().quit()


func _moat_through(label: String, picks: Array) -> void:
	var k := 0
	var last_game_shot := -10.0
	var t := 0.0
	while game.busy:
		await wait(0.25)
		t += 0.25
		var fg: FishingGame = game.get_node_or_null("FishingGame")
		if fg and fg.visible:
			if fg._state == FishingGame.WAIT and not label.ends_with("+"):
				label += "+"
				var p: Vector3 = game.player.global_position
				await closeup("fishing_side", p + Vector3(2.4, 0.9, -0.9), p + Vector3(0, 0.7, -1.2))
				await closeup("fishing_front", p + Vector3(0.6, 1.0, -3.0), p + Vector3(0, 0.6, 0))
			if fg._state == FishingGame.BITE:
				k += 1
				await shot("%s_%02d_bite" % [label, k])
				await wait(0.5)
				continue
			if t - last_game_shot > 0.7:
				last_game_shot = t
				k += 1
				await shot("%s_%02d_fish" % [label, k])
			continue
		var mg: MoatGame = game.get_node_or_null("MoatGame")
		if mg and mg.visible:
			if t - last_game_shot > 0.9 or (mg._state == 3 and t - last_game_shot > 0.3):
				last_game_shot = t
				k += 1
				await shot("%s_%02d_moat" % [label, k])
			continue
		if game.box._choosing:
			await wait(0.3)
			k += 1
			await shot("%s_%02d_choice" % [label, k])
			if not picks.is_empty():
				var want: String = picks.pop_front()
				for i in game.box._option_labels.size():
					if want in game.box._option_labels[i].text:
						game.box._sel = i
				game.box._paint_options()
			await press_interact()
			continue
		if game.box.visible:
			await wait(0.7)
			k += 1
			await shot("%s_%02d" % [label, k])
			await press_interact()
