class_name HoppingShell
extends Node3D
## The gold sea shell on the daytime beach that won't be picked up: press [E]
## and it pops into the sand and comes up again a bit further along. The
## children of `trail` (Marker3Ds, in order) are where it surfaces; after the
## last one it pops up at the goldfish's feet and he takes it.
##
## Each hop sets the flag shell_hop_1, shell_hop_2... and plays the dialogue
## block with the same name if there is one. Reaching the goldfish sets
## goldfish_has_shell and plays "shell_reaches_goldfish".

signal reached_goldfish

@export var trail: NodePath
@export var prompt := "Pick up"
## Flags (like needs: in the dialogue file). Until they match the shell is hidden.
@export var needs := ""

var spots: Array[Vector3] = []
var hops := 0
var _shell: MeshInstance3D
var _sparkle: Sprite3D
var _t := 0.0
var _moving := false


func _ready() -> void:
	add_to_group("interactable")
	_shell = GoldShell.make(1.9)
	_shell.rotation.y = 0.6
	add_child(_shell)
	_sparkle = Sprite3D.new()
	_sparkle.texture = load("res://assets/sparkle.png")
	_sparkle.pixel_size = 0.03
	_sparkle.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_sparkle.shaded = false
	_sparkle.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_sparkle.position = Vector3(0, 0.3, 0)
	add_child(_sparkle)


## Called by the area once the ground exists: where it surfaces, snapped to the sand.
func setup(ground: Callable) -> void:
	var t := get_node_or_null(trail)
	if t:
		for m: Node3D in t.get_children():
			var p := m.global_position
			p.y = ground.call(p)
			spots.append(p)
	while hops < spots.size() and GameState.flags.get("shell_hop_%d" % (hops + 1), false):
		hops += 1
	if GameState.flags.get("goldfish_has_shell", false) or hops >= spots.size():
		_gone()
		return
	global_position = spots[hops]


func _process(delta: float) -> void:
	if is_in_group("interactable"):
		visible = DialogueScript.needs_met(DialogueScript.split_flags(needs), GameState.flags)
	if not visible or _moving:
		_sparkle.visible = false
		return
	_t += delta
	_sparkle.visible = fmod(_t, 1.4) < 0.3 or fmod(_t + 0.2, 1.4) < 0.1
	_sparkle.rotation.z = floor(_t * 4.0) * PI / 4.0
	# a little stepped wobble, like it's about to run off
	_shell.rotation.z = (0.12 if fmod(floor(_t * 6.0), 8.0) == 0.0 else 0.0)


func interact(_player: Node3D) -> void:
	var game := get_tree().current_scene
	if game.busy or _moving:
		return
	game.busy = true
	game.player.frozen = true
	game.player.face_towards(global_position)
	_moving = true
	await _pop_down()
	hops += 1
	GameState.flags["shell_hop_%d" % hops] = true
	if hops >= spots.size():
		# the last hop: out it comes in front of the goldfish
		_moving = false
		game.busy = false
		reached_goldfish.emit()
		return
	global_position = spots[hops]
	await _pop_up()
	_moving = false
	game.busy = false
	game.player.frozen = false
	var block := "shell_hop_%d" % hops
	if game.dialogue.blocks.has(block):
		await game.play_block(block)


## Pop out of the sand at `at` (used for the last hop, at the goldfish's feet).
func surface_at(at: Vector3) -> void:
	_moving = true
	global_position = at
	await _pop_up()


func _gone() -> void:
	remove_from_group("interactable")
	hide()
	set_process(false)


## Jumps up out of reach, spins, and dives into the sand with a puff.
func _pop_down() -> void:
	Sound.play("shell_pop", 0.06)
	var y0 := _shell.position.y
	var steps := [0.18, 0.3, 0.34, 0.3, 0.18, 0.0, -0.06, -0.1]
	for i in steps.size():
		_shell.position.y = y0 + steps[i]
		_shell.rotation.x = deg_to_rad(-90 + i * 45) if i < 5 else deg_to_rad(80)
		_shell.rotation.y += 0.7
		if i == 5:
			Sound.play("shell_dig", 0.05)
			_puff(global_position)
		await get_tree().create_timer(1.0 / 15.0, false).timeout
	_shell.visible = false
	_shell.position.y = y0
	_shell.rotation = Vector3(0, 0.6, 0)
	await get_tree().create_timer(0.35, false).timeout


func _pop_up() -> void:
	_puff(global_position)
	Sound.play("shell_dig", 0.05, -3.0)
	await get_tree().create_timer(0.25, false).timeout
	_shell.visible = true
	Sound.play("shell_pop", 0.06, -2.0)
	var y0 := _shell.position.y
	for h in [-0.06, 0.12, 0.2, 0.12, 0.03, 0.0]:
		_shell.position.y = y0 + h
		await get_tree().create_timer(1.0 / 15.0, false).timeout


## A chunky little burst of sand.
func _puff(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.06, 0.06)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(0.93, 0.85, 0.66)
	q.material = m
	p.mesh = q
	p.amount = 14
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 0.6
	p.direction = Vector3.UP
	p.spread = 55.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 2.0
	p.gravity = Vector3(0, -7, 0)
	get_parent().add_child(p)
	p.global_position = at + Vector3(0, 0.05, 0)
	p.emitting = true
	get_tree().create_timer(1.2, false).timeout.connect(p.queue_free)
