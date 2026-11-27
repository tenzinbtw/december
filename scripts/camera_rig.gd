extends Node3D
## Third-person follow camera with a fixed, slightly high PS1-style angle.
## Q / E (or the right stick) swing it around Joshpyn. A SpringArm keeps it
## from going through rocks and palms.

@export var target: Node3D
@export var follow_speed := 6.0
@export var turn_speed := 2.2
@export var height_offset := 0.9

@onready var arm: SpringArm3D = $SpringArm3D


func _ready() -> void:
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


func _process(delta: float) -> void:
	if target == null:
		return
	var k: float = clamp(follow_speed * delta, 0.0, 1.0)
	if _talk_a:
		var mid := (_talk_a.global_position + _talk_b.global_position) * 0.5
		global_position = global_position.lerp(mid + Vector3(0, height_offset, 0), k * 0.6)
		rotation.y = lerp_angle(rotation.y, _talk_yaw, k * 0.6)
		arm.spring_length = lerp(arm.spring_length, 3.0, k * 0.6)
		return
	arm.spring_length = lerp(arm.spring_length, _base_length, k)
	var goal := target.global_position + Vector3(0, height_offset, 0)
	global_position = global_position.lerp(goal, k)
	var turn := Input.get_axis("cam_left", "cam_right")
	rotation.y -= turn * turn_speed * delta
