class_name Volleyball
extends Node3D
## Two Lone Cove townsfolk knocking a volleyball back and forth over a net on the
## daytime beach. Built in code: net, posts, ball, a 3D "bump" sound. The ball
## flies in a high arc; whoever it's coming to shuffles under it, hops and hits
## it back (arms up = the rig's "cheer" pose). The rally pauses while Joshpyn is
## talking to either player and starts again afterwards.
##
## Place this node at the middle of the net. The net runs along local Z; the
## players stand on local -X and +X.

## Half the court's length (centre of the net to each player's home spot), metres.
@export var half_length := 2.6
@export var net_width := 3.6
@export var net_height := 1.7
## Seconds the ball takes to cross the net.
@export var flight_time := 1.35
@export var apex := 3.4

var game: Node3D
var players: Array[NPC] = []
var _ball: MeshInstance3D
var _sfx: AudioStreamPlayer3D
var _home: Array[Vector3] = []   # local home spots (feet)
var _turn := 0                   # who hits next
var _running := false


func setup(g: Node3D, a: NPC, b: NPC) -> void:
	game = g
	players = [a, b]
	_build_net()
	_build_ball()
	_sfx = AudioStreamPlayer3D.new()
	_sfx.stream = load("res://assets/audio/sfx/kick.wav")
	_sfx.bus = "Effects"
	_sfx.unit_size = 4.0
	_sfx.max_distance = 30.0
	_sfx.volume_db = -4.0
	add_child(_sfx)
	_home = [Vector3(-half_length, 0, 0), Vector3(half_length, 0, 0)]
	for i in 2:
		var p := players[i]
		p.global_position = to_global(_home[i])
		if game.has_method("_ground_y"):
			p.global_position.y = game._ground_y(p.global_position)
		p.rest_anim = "idle"
		# face the other side of the net when nobody is talking to them
		var look := Marker3D.new()
		look.name = "Look%d" % i
		add_child(look)
		look.position = Vector3(-_home[i].x, 0, 0)
		p.rest_facing = p.get_path_to(look)
		p.rest.call_deferred()
	_running = true
	_rally.call_deferred()


## Leaving Lone Cove takes the court out of the tree a moment before it's freed.
## The rally must stop right there: out of the tree there's no frame to wait for,
## so a ball in mid-air would loop forever and freeze the game (the Green District
## "crash", v.0027).
func _exit_tree() -> void:
	_running = false


func _alive() -> bool:
	return _running and is_inside_tree()


func _process(_delta: float) -> void:
	if _ball:
		_ball.rotate_object_local(Vector3(1, 0.3, 0).normalized(), _delta * 7.0)


func _build_net() -> void:
	# two posts
	var post_mat := _mat(Color(0.86, 0.84, 0.8), null)
	for s in [-1, 1]:
		var post := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.05
		cm.bottom_radius = 0.05
		cm.height = net_height + 0.9
		cm.radial_segments = 6
		post.mesh = cm
		post.position = Vector3(0, cm.height / 2.0 - 0.15, s * net_width / 2.0)
		post.material_override = post_mat
		add_child(post)
	# the net: a see-through mesh grid with a white band along the top
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for i in 32:
		for j in 32:
			if i % 6 == 0 or j % 6 == 0:
				img.set_pixel(i, j, Color(0.12, 0.12, 0.14))
	for i in 32:
		for j in 4:
			img.set_pixel(i, j, Color(0.95, 0.95, 0.92))
	var tex := ImageTexture.create_from_image(img)
	var net := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(net_width, 0.9)
	net.mesh = q
	net.rotation.y = PI / 2
	var m := _mat(Color.WHITE, tex)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.uv1_scale = Vector3(net_width / 0.9, 1, 1)
	net.material_override = m
	add_child(net)
	net.position.y = net_height - 0.45   # top of the net at net_height
	# you can't walk through the net or the posts
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(0.15, net_height + 0.4, net_width + 0.1)
	cs.shape = bx
	cs.position.y = (net_height + 0.4) / 2.0
	body.add_child(cs)
	add_child(body)
	PS1Materials.apply(self)


func _build_ball() -> void:
	# white and yellow panels with blue seams: an original volleyball, nothing branded
	var img := Image.create(16, 8, false, Image.FORMAT_RGBA8)
	for i in 16:
		for j in 8:
			var c := Color(0.96, 0.95, 0.9)
			if (i / 4) % 2 == 1:
				c = Color(0.98, 0.82, 0.25)
			if i % 4 == 0:
				c = Color(0.2, 0.36, 0.7)
			img.set_pixel(i, j, c)
	var tex := ImageTexture.create_from_image(img)
	_ball = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.32
	sm.radial_segments = 8
	sm.rings = 5
	_ball.mesh = sm
	_ball.material_override = _mat(Color.WHITE, tex)
	add_child(_ball)
	PS1Materials.apply(_ball)


func _mat(c: Color, tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if tex:
		m.albedo_texture = tex
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return m


## Where the ball is hit from: above the hitter's head.
func _hit_point(i: int, feet: Vector3) -> Vector3:
	return feet + Vector3(0.0, 1.55 if i == 0 else 1.45, 0.0)


func _rally() -> void:
	var feet: Array[Vector3] = [_home[0], _home[1]]
	_ball.position = _hit_point(0, feet[0])
	while _alive():
		while game and game.get("busy") == true:
			if not _alive():
				return
			await get_tree().create_timer(0.3).timeout
		if not _alive():
			return
		var from := _turn
		var to := 1 - _turn
		# where it'll come down on the other side: a little off their home spot
		var land := _home[to] + Vector3(randf_range(-0.6, 0.5) * signf(_home[to].x), 0, randf_range(-1.2, 1.2))
		await _hit(from)
		if not _alive():
			return
		var a := _ball.position
		var b := _hit_point(to, land)
		# the receiver shuffles over while the ball is in the air
		_shuffle(to, land, flight_time * 0.7)
		var t := 0.0
		while t < flight_time:
			if not _alive():
				return
			t += get_process_delta_time()
			var k := clampf(t / flight_time, 0.0, 1.0)
			var p := a.lerp(b, k)
			p.y += sin(k * PI) * (apex - (a.y + b.y) * 0.5 + 1.2)
			_ball.position = p
			await get_tree().process_frame
		_turn = to
		# back towards home before the next return, so they don't drift off
		_shuffle(from, _home[from], 0.8)


## Hop + arms up (the rig's cheer pose) as the ball is struck.
func _hit(i: int) -> void:
	var p := players[i]
	p.model.play_anim("cheer")
	var tw := create_tween()
	tw.tween_property(p.model, "position:y", 0.22, 0.12).set_ease(Tween.EASE_OUT)
	tw.tween_property(p.model, "position:y", 0.0, 0.16).set_ease(Tween.EASE_IN)
	await get_tree().create_timer(0.12).timeout
	if not _alive():
		return
	_sfx.global_position = _ball.global_position
	_sfx.pitch_scale = randf_range(0.9, 1.15)
	_sfx.play()
	if not _alive():
		return
	await get_tree().create_timer(0.2).timeout
	if not _alive():
		return
	if not (game and game.get("busy") == true):
		p.model.play_anim("idle")


func _shuffle(i: int, to_local_feet: Vector3, secs: float) -> void:
	var p := players[i]
	var dest := to_global(to_local_feet)
	if game and game.has_method("_ground_y"):
		dest.y = game._ground_y(dest)
	if p.global_position.distance_to(dest) < 0.15:
		return
	p.model.play_anim("walk")
	var tw := create_tween()
	tw.tween_property(p, "global_position", dest, secs).set_trans(Tween.TRANS_SINE)
	await tw.finished
	if not _alive():
		return
	if not (game and game.get("busy") == true):
		p.model.play_anim("idle")
