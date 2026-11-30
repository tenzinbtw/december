class_name RobotModel
extends CharacterModel
## One of the Industry Island scrap robots (characters/robot/robot.glb, built in
## code: no skeleton). Its parts are moved here, in steps (8 a second) to stay as
## choppy as the rigged characters:
##   Body (bobs while driving) > Head (turns, tilts), Arm_L / Arm_R (lift), Lid (opens)
##   Treads: the tread texture flips between two frames while driving.
## The eyes are the Face decal, so expressions and the dialogue portrait work like
## everyone else's, plus a blink now and then.
##
## Modes (play_anim):
##   idle     looks around now and then, arms resting
##   drive    treads rolling, body bobbing
##   carry    driving with the arms up holding something (see hold)
##   hold     standing still, arms up holding something
##   sweep    driving slowly, arms swinging a broom side to side
##   compact  stands still, lid open, shaking as it crushes what's inside
##   sleep    head down, eyes shut, lid open (charging / switched off)
##   beep     talking: head tilting side to side, arms bobbing
##   tinker   arms working in front of it (passing tools, holding a part)

const STEP := 1.0 / 8.0
const PAINT_DIR := "res://assets/characters/robot/paint/"

## Paint job 1-4 (teal, orange, olive, blue).
@export var variant := 1

var mode := "idle"
var body: Node3D
var head: Node3D
var arm_l: Node3D
var arm_r: Node3D
var lid: Node3D
## Things being carried go here: between the pincers, follows the arms.
var hold: Node3D

var _tread_mats: Array[ShaderMaterial] = []
var _treads := [] as Array[Texture2D]
var _t := 0.0
var _frame := 0
var _look_t := 2.0
var _head_yaw := 0.0
var _blink_t := 3.0
var _blinking := false
var _body_y := 0.0
var _blink_tex: Texture2D


func _ready() -> void:
	super._ready()
	body = find_child("Body", true, false)
	head = find_child("Head", true, false)
	arm_l = find_child("Arm_L", true, false)
	arm_r = find_child("Arm_R", true, false)
	lid = find_child("Lid", true, false)
	_body_y = body.position.y
	_blink_tex = load("res://assets/characters/robot/faces/face_blink.png")
	_treads = [load(PAINT_DIR + "tread_a.png"), load(PAINT_DIR + "tread_b.png")]
	# own copies of the paint (per robot paint job) and the treads (they roll on their own)
	var paint: Texture2D = load(PAINT_DIR + "paint_%d.png" % variant)
	var front: Texture2D = load(PAINT_DIR + "front_%d.png" % variant)
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			if m == null:
				continue
			match m.resource_name:
				"paint", "front", "tread":
					var c := m.duplicate() as ShaderMaterial
					mi.set_surface_override_material(i, c)
					if m.resource_name == "paint":
						c.set_shader_parameter("albedo_tex", paint)
					elif m.resource_name == "front":
						c.set_shader_parameter("albedo_tex", front)
					else:
						_tread_mats.append(c)
	# the hold point between the pincers (child of the body, moved with the arms)
	hold = Node3D.new()
	hold.name = "Hold"
	body.add_child(hold)
	_t = randf() * STEP   # robots side by side don't step in sync
	_look_t = randf_range(0.5, 3.0)
	_pose()


func play_anim(a: String) -> void:
	if a == "walk":
		a = "drive"
	if a == mode:
		return
	mode = a
	_pose()


## Arm lift in degrees (+ = up) and lid opening for the current mode / frame.
func _pose() -> void:
	var lift := -12.0
	var lid_open := 0.0
	var head_pitch := 0.0
	var roll := 0.0
	var swing := 0.0
	var f := _frame
	match mode:
		"carry", "hold":
			lift = 22.0
		"sweep":
			lift = -38.0
			swing = [-14.0, -6.0, 6.0, 14.0, 6.0, -6.0][f % 6]
		"compact":
			lid_open = 105.0
			lift = -20.0
		"sleep":
			lid_open = 70.0
			lift = -30.0
			head_pitch = 22.0
		"beep":
			roll = [0.0, 10.0, 0.0, -10.0][f % 4]
			lift = [-8.0, 4.0, -8.0, 4.0][f % 4]
		"tinker":
			lift = 8.0 + [0.0, 10.0, 4.0, 14.0][f % 4]
	for arm: Node3D in [arm_l, arm_r]:
		var l := lift
		if mode == "tinker" and arm == arm_r:
			l = 8.0 + [12.0, 2.0, 14.0, 6.0][f % 4]
		arm.rotation = Vector3(-deg_to_rad(l), deg_to_rad(swing), 0)
	lid.rotation.x = -deg_to_rad(lid_open)
	head.rotation = Vector3(deg_to_rad(head_pitch), deg_to_rad(_head_yaw), deg_to_rad(roll))
	# hold point: between the pincer tips, where the arms point
	var pivot := Vector3(0, arm_l.position.y, arm_l.position.z)
	hold.position = pivot + Basis(Vector3.RIGHT, -deg_to_rad(lift)) * Vector3(0, -0.02, 0.36)
	hold.rotation.x = -deg_to_rad(lift)


func _process(delta: float) -> void:
	_t += delta
	if _t < STEP:
		return
	_t -= STEP
	_frame += 1
	var moving := mode in ["drive", "carry", "sweep"]
	if moving:
		for m in _tread_mats:
			m.set_shader_parameter("albedo_tex", _treads[_frame % 2])
		body.position.y = _body_y + (0.012 if _frame % 2 == 0 else 0.0)
	elif mode == "compact":
		body.position.y = _body_y + [0.0, 0.01, 0.0, -0.008][_frame % 4]
		body.rotation.z = deg_to_rad([0.0, 1.5, 0.0, -1.5][_frame % 4])
	else:
		body.position.y = _body_y
		body.rotation.z = 0.0
	if not moving and mode != "compact":
		body.rotation.z = 0.0
	# look around now and then (idle), straight ahead otherwise
	if mode in ["idle", "hold"]:
		_look_t -= STEP
		if _look_t <= 0.0:
			_look_t = randf_range(1.5, 4.0)
			_head_yaw = [0.0, 0.0, 30.0, -30.0, 15.0, -20.0].pick_random()
	elif mode != "beep":
		_head_yaw = 0.0
	# blink
	if mode != "sleep":
		_blink_t -= STEP
		if _blinking:
			_blinking = false
			set_expression(expression)
		elif _blink_t <= 0.0 and expression == "neutral":
			_blink_t = randf_range(2.5, 6.0)
			_blinking = true
			_face_mat.set_shader_parameter("albedo_tex", _blink_tex)
	_pose()


## Asleep / switched off: eyes shut (the blink face) until woken.
func set_sleeping(on: bool) -> void:
	if on:
		play_anim("sleep")
		_face_mat.set_shader_parameter("albedo_tex", _blink_tex)
	else:
		set_expression(expression)


## Robots have no walk bob; the treads do it (see _process).
func animate_walk(_delta: float, _amount: float) -> void:
	pass
