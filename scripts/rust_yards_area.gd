extends Game
## Industry Island, area 1 ("the Stilts"): stilt shacks over murky water, joined by
## wooden and steel walkways on the water and across the roofs. Smoggy dusk:
## haze, smoke from the stacks, drifting smog around Joshpyn. Fall in the water
## and you're put back on the last walkway you stood on.
## The raccoon tinkerer's workshop is on the pier to the north (Marker
## "WorkshopSpot" in front of its shutter door is where he'll stand).

@onready var yards: Node3D = $Yards
@onready var smog: CPUParticles3D = $Smog

## Water surface height (Godot Y). Below this, Joshpyn has fallen in.
const WATER_Y := -1.4
## Big surfaces that get the mipmapped PS1 shader (no sparkle in the distance).
const MIPMAPPED := ["deck", "deck_dark", "grating", "concrete", "quay_wall", "tar_roof", "brick", "ground_far"]
## Flat decals floating on the water, drawn a little toward the camera so they never flicker.
const DECALS := {"scum": 0.06, "oil": 0.06}
## Laundry flaps in the breeze; the top (on the line) stays put.
const SWAY := {"laundry": [0.05, 1.0]}
const WATER_SHADER := preload("res://shaders/murky_water.gdshader")
const PUFF := preload("res://assets/env/rust-yards-1/smoke_puff.png")
const PUFF_SHADER := preload("res://shaders/smoke_puff.gdshader")

var _safe: Array[Vector3] = []
var _safe_t := 0.0
var _falling := false


func _area_setup() -> void:
	# low, weak sun setting in the west behind the smog
	$Sun.basis = Basis.looking_at(Vector3(0.75, -0.35, 0.2).normalized())
	PS1Materials.apply(yards)
	for mi: MeshInstance3D in yards.find_children("*", "MeshInstance3D", true, false):
		var inv := mi.name.begins_with("inv_")
		if mi.name.begins_with("col_") or inv:
			mi.create_trimesh_collision()
			# the invisible deck_dark ramps are the wooden stairs up to the roofs
			Surfaces.tag(mi, {}, "stairs_wood" if mi.name.begins_with("inv_deck") else "")
		if inv:
			# stair ramps and railing walls: walked on / bumped into, never seen,
			# and on the wall layer so the camera doesn't bump into them
			mi.visible = false
			for b: StaticBody3D in mi.find_children("*", "StaticBody3D", false, false):
				b.collision_layer = WALL_LAYER
				for c: CollisionShape3D in b.find_children("*", "CollisionShape3D", false, false):
					(c.shape as ConcavePolygonShape3D).backface_collision = true
		if mi.name.begins_with("far_") or mi.name in ["deco_scum", "deco_oil", "deco_water"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			if m == null:
				continue
			var n := m.resource_name
			if n == "water":
				var w := ShaderMaterial.new()
				w.shader = WATER_SHADER
				w.resource_name = "water"
				w.set_shader_parameter("albedo_tex", m.get_shader_parameter("albedo_tex"))
				w.set_shader_parameter("has_albedo_tex", true)
				mi.set_surface_override_material(i, w)
			elif n in MIPMAPPED and m.shader != PS1Materials.WATER:
				var c := m.duplicate() as ShaderMaterial
				c.shader = PS1Materials.WATER
				mi.set_surface_override_material(i, c)
			elif DECALS.has(n):
				m.set_shader_parameter("depth_pull", DECALS[n])
			elif SWAY.has(n):
				m.set_shader_parameter("sway", SWAY[n][0])
				m.set_shader_parameter("sway_anchor", SWAY[n][1])
	_add_smoke()
	$CityExit.body_entered.connect(_on_city_exit)


## Smoke columns on every chimney top (empties named smoke_* in the .glb) and
## flames in the oil drum on the market deck.
func _add_smoke() -> void:
	for n: Node3D in yards.find_children("smoke_*", "Node3D", true, false):
		var far := n.name.begins_with("smoke_far")
		var p := CPUParticles3D.new()
		p.amount = 14 if far else 22
		p.lifetime = 14.0 if far else 11.0
		p.preprocess = p.lifetime
		p.local_coords = false
		p.mesh = _puff_mesh(Color(0.36, 0.33, 0.3) if not far else Color(0.42, 0.39, 0.35), 2.0 if far else 1.4)
		p.direction = Vector3(0, 1, 0)
		p.spread = 12.0
		p.gravity = Vector3(0.35, 0.18, 0.08)   # rises, then the breeze leans it east
		p.initial_velocity_min = 0.8
		p.initial_velocity_max = 1.3
		p.damping_min = 0.05
		p.damping_max = 0.12
		p.angle_min = -180.0
		p.angle_max = 180.0
		p.scale_amount_min = 0.8
		p.scale_amount_max = 1.2
		p.scale_amount_curve = _curve([Vector2(0, 0.5), Vector2(1, 3.2)])
		p.color_ramp = _fade_ramp(0.85)
		# placed before it joins the tree: the preprocessed puffs start from here, not the origin
		p.position = n.global_position
		add_child(p)
	var drum := yards.find_child("fire_drum", true, false) as Node3D
	if drum:
		var f := CPUParticles3D.new()
		f.amount = 16
		f.lifetime = 0.7
		f.local_coords = false
		var q := QuadMesh.new()
		q.size = Vector2(0.18, 0.18)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		q.material = m
		f.mesh = q
		f.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		f.emission_sphere_radius = 0.18
		f.direction = Vector3.UP
		f.spread = 15.0
		f.gravity = Vector3(0, 1.2, 0)
		f.initial_velocity_min = 0.4
		f.initial_velocity_max = 0.9
		f.scale_amount_curve = _curve([Vector2(0, 1.0), Vector2(1, 0.2)])
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 0.85, 0.4), Color(1, 0.45, 0.15), Color(0.5, 0.15, 0.08)])
		g.offsets = PackedFloat32Array([0, 0.5, 1])
		f.color_ramp = g
		f.position = drum.global_position + Vector3(0, -0.1, 0)
		add_child(f)
		$DrumLight.global_position = drum.global_position + Vector3(0, 0.5, 0)
	var spot := yards.find_child("spot_workshop", true, false) as Node3D
	if spot:
		$WorkshopSpot.global_position = spot.global_position


## A camera-facing smoke puff: chunky round pixel blob, faded with a fixed
## dither pattern (shaders/smoke_puff.gdshader) to match the dithered textures.
func _puff_mesh(col: Color, size: float) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var m := ShaderMaterial.new()
	m.shader = PUFF_SHADER
	m.set_shader_parameter("puff_tex", PUFF)
	m.set_shader_parameter("tint", col)
	q.material = m
	return q


func _fade_ramp(peak: float) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0, 0.12, 0.6, 1])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, peak), Color(1, 1, 1, peak * 0.6), Color(1, 1, 1, 0)])
	return g


func _curve(pts: Array) -> Curve:
	var c := Curve.new()
	c.max_value = 4.0
	for p: Vector2 in pts:
		c.add_point(p)
	return c


func _area_after_ground() -> void:
	smog.mesh = _puff_mesh(Color(0.6, 0.53, 0.44), 4.5)
	smog.color_ramp = _fade_ramp(0.16)
	# townsfolk at their jobs, the scrap robots, the walk-in workshop
	IndustryIsland.spawn(self)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--area-capture="):
			add_child(load("res://scripts/area_capture.gd").new())


## Screenshot tour for scripts/area_capture.gd (dev only).
## `-- --cams=<file.json>` swaps in another tour: {"cams": [[label, [eye], [at]]], "views": [...]}.
func capture_plan() -> Dictionary:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cams="):
			var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a.trim_prefix("--cams=")))
			for c: Array in d.get("cams", []):
				c[1] = Vector3(c[1][0], c[1][1], c[1][2])
				c[2] = Vector3(c[2][0], c[2][1], c[2][2])
			return d
	return {"cams": [["cam_yards", Vector3(-10, 25, 25), Vector3(-35, 0, -5)]], "views": []}


func _area_ambience() -> void:
	Sound.ambience("res://assets/audio/ambience/yards_loop.wav", -6.0)


func _area_process(delta: float) -> void:
	# the smog drifts all around Joshpyn wherever he goes
	smog.global_position = player.global_position + Vector3(0, 1.5, 0)
	if _falling or GameState.changing:
		return
	# remember where he last stood on something (a few, so we can step back from an edge)
	_safe_t += delta
	if _safe_t > 0.35 and player.is_on_floor() and player.global_position.y > WATER_Y + 0.6:
		_safe_t = 0.0
		_safe.append(player.global_position)
		if _safe.size() > 5:
			_safe.pop_front()
	if player.global_position.y < WATER_Y - 0.15:
		_fall_in()


## Splash! Fade out, put him back on the last walkway he stood on, fade in.
func _fall_in() -> void:
	_falling = true
	player.frozen = true
	Sound.play("splash", 0.08)
	_splash(player.global_position)
	var t := create_tween()
	t.tween_property(fade, "color:a", 1.0, 0.45)
	await t.finished
	var back: Vector3 = _safe[0] if _safe.size() > 0 else $Spawns/from_city.global_position
	player.global_position = back + Vector3.UP * 0.2
	player.velocity = Vector3.ZERO
	rig.global_position = player.global_position + Vector3(0, rig.height_offset, 0)
	_safe.clear()
	_safe.append(back)
	await get_tree().create_timer(0.2, false).timeout
	var t2 := create_tween()
	t2.tween_property(fade, "color:a", 0.0, 0.45)
	await t2.finished
	player.frozen = false
	_falling = false


func _splash(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 18
	p.lifetime = 0.8
	p.local_coords = false
	var q := QuadMesh.new()
	q.size = Vector2(0.14, 0.14)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.5, 0.52, 0.38)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	p.mesh = q
	p.direction = Vector3.UP
	p.spread = 35.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 3.5
	add_child(p)
	p.global_position = Vector3(at.x, WATER_Y + 0.05, at.z)
	p.emitting = true
	get_tree().create_timer(1.5, false).timeout.connect(p.queue_free)


func _start() -> void:
	fade.color.a = 0.0
	player.frozen = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--robot-check"):
			_robot_check()


## Dev only (`-- --robot-check[=DIR]`): where every robot is now and 10 s later (the
## working ones should have moved), a chat with a robot and the tinkerer (screenshots
## into DIR), then off to the Green District (their jobs mustn't hold the change up).
func _robot_check() -> void:
	var dir := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--robot-check="):
			dir = a.get_slice("=", 1)
			DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().create_timer(1.0).timeout
	var before := {}
	for n: NPC in get_tree().get_nodes_in_group("npc"):
		before[n] = n.global_position
	await get_tree().create_timer(10.0).timeout
	for n: NPC in before:
		print("%-12s %s -> %s %s" % [n.display_name, before[n], n.global_position, "job" if n.has_node("RobotTask") else ""])
	for who in ["stacker bot", "tinkerer"]:
		var n: NPC = null
		for x: NPC in get_tree().get_nodes_in_group("npc"):
			if x.npc_id == who:
				n = x
		player.global_position = n.global_position + n.model.global_basis.z.normalized() * 1.4 + Vector3(0, 0.2, 0)
		await get_tree().physics_frame
		var at := n.global_position
		talk_to(n, player)
		for k in 30:
			await get_tree().create_timer(0.5).timeout
			if k == 1 and dir != "":
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(dir.path_join("talk_%s.png" % who.replace(" ", "_")))
			for on in [true, false]:
				var e := InputEventAction.new()
				e.action = "advance"
				e.pressed = on
				Input.parse_input_event(e)
				await get_tree().process_frame
			if not busy:
				break
		print("talked to ", who, ": moved while talking: ", n.global_position.distance_to(at) > 0.2)
	var tree := get_tree()
	tree.create_timer(8.0).timeout.connect(func():
		print("scene now: ", tree.current_scene.name if tree.current_scene else "none")
		tree.quit())
	GameState.change_area("res://scenes/overgrown_1.tscn", "from_yards", "The Green District")


## The fog on the quay's east end leads back to the Green District.
func _on_city_exit(body: Node3D) -> void:
	if body != player or busy:
		return
	player.frozen = true
	GameState.change_area("res://scenes/overgrown_1.tscn", "from_yards", "The Green District")
