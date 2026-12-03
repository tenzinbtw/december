extends Node3D
## Third-person follow camera with a fixed, slightly high PS1-style angle.
## The mouse (or the right stick, or the arrow keys) swings it around Joshpyn
## and tilts it up/down a little. A SpringArm keeps it from going through rocks
## and palms.

@export var target: Node3D
@export var follow_speed := 6.0
@export var turn_speed := 2.2
@export var height_offset := 0.9
@export var mouse_sensitivity := 0.004
## how far the mouse may tilt the camera from its normal angle (degrees)
@export var pitch_up_limit := 10.0
@export var pitch_down_limit := 30.0

@onready var arm: SpringArm3D = $SpringArm3D


var _base_pitch := 0.0
var _pitch := 0.0   # offset from the normal angle, radians (+ = looking more down)


func _ready() -> void:
	_base_pitch = arm.rotation.x
	_base_length = arm.spring_length
	if target is CollisionObject3D:
		arm.add_excluded_object(target.get_rid())
	if target:
		global_position = target.global_position + Vector3(0, height_offset, 0)


## Conversation framing: while set, the camera looks side-on at both people.
var _talk_a: Node3D
var _talk_b: Node3D
var _talk_yaw := 0.0
var _saved_yaw := 0.0
var _base_length := 4.4


func frame_conversation(a: Node3D, b: Node3D) -> void:
	_talk_a = a
	_talk_b = b
	_saved_yaw = rotation.y
	var d := b.global_position - a.global_position
	var best := INF
	for side in [1.0, -1.0]:
		var f: Vector3 = Vector3(d.z, 0, -d.x) * side   # camera forward, side-on to the pair
		var yaw: float = atan2(-f.x, -f.z)
		var diff: float = absf(angle_difference(rotation.y, yaw))
		if diff < best:
			best = diff
			_talk_yaw = yaw


func end_conversation() -> void:
	_talk_a = null
	_talk_b = null


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not _talk_a:
		if get_tree().current_scene.get("busy"):
			return
		var m: Vector2 = event.screen_relative
		rotation.y -= m.x * mouse_sensitivity
		_pitch = clampf(_pitch + m.y * mouse_sensitivity, -deg_to_rad(pitch_up_limit), deg_to_rad(pitch_down_limit))
		arm.rotation.x = _base_pitch + PITCH_SIGN * _pitch


const PITCH_SIGN := -1.0


func _process(delta: float) -> void:
	if target == null:
		return
	var follow := follow_speed
	if target is CharacterBody3D:
		# keep up when he's going fast (the Shift spin is 5x walking speed):
		# the lag behind him stays about the same instead of growing with speed
		var v := Vector2(target.velocity.x, target.velocity.z).length()
		follow *= maxf(1.0, v / 4.0)
	var k: float = clamp(follow * delta, 0.0, 1.0)
	if _talk_a:
		var mid := (_talk_a.global_position + _talk_b.global_position) * 0.5
		global_position = global_position.lerp(mid + Vector3(0, height_offset, 0), k * 0.6)
		rotation.y = lerp_angle(rotation.y, _talk_yaw, k * 0.6)
		arm.spring_length = lerp(arm.spring_length, 3.0, k * 0.6)
		return
	arm.spring_length = lerp(arm.spring_length, _base_length, k)
	var goal := target.global_position + Vector3(0, height_offset, 0)
	global_position = global_position.lerp(goal, k)
	var turn := 0.0 if get_tree().current_scene.get("busy") else Input.get_axis("cam_left", "cam_right")
	rotation.y -= turn * turn_speed * delta
