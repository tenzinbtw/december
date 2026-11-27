class_name Player
extends CharacterBody3D
## Joshpyn. Walks relative to the camera, turns to face where he walks,
## bobs while moving (no rig yet). Space/Enter/A talks or picks things up.

@export var speed := 3.0
@export var turn_speed := 12.0
@export var interact_range := 1.7

var frozen := true   # the intro unfreezes him
var camera_rig: Node3D
var nearest: Node3D   # closest interactable in range, or null

@onready var model: CharacterModel = $Model

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _physics_process(delta: float) -> void:
	var input := Vector2.ZERO
	if not frozen:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var yaw := camera_rig.global_rotation.y if camera_rig else 0.0
	var dir := (Basis(Vector3.UP, yaw) * Vector3(input.x, 0, input.y))
	if dir.length() > 1.0:
		dir = dir.normalized()
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = -0.5
	move_and_slide()

	if dir.length() > 0.1:
		face_towards(global_position + dir, delta)
	var moving: float = clamp(Vector2(velocity.x, velocity.z).length() / speed, 0.0, 1.0)
	model.animate_walk(delta, moving)
	_find_nearest()


func face_towards(p: Vector3, delta := -1.0) -> void:
	var d := p - global_position
	d.y = 0
	if d.length() < 0.01:
		return
	var target := atan2(d.x, d.z)
	if delta < 0:
		model.rotation.y = target
	else:
		model.rotation.y = lerp_angle(model.rotation.y, target, clamp(turn_speed * delta, 0.0, 1.0))


func _find_nearest() -> void:
	nearest = null
	if frozen:
		return
	var best := interact_range
	for n: Node3D in get_tree().get_nodes_in_group("interactable"):
		if not n.visible:
			continue
		var d := Vector2(n.global_position.x - global_position.x, n.global_position.z - global_position.z).length()
		if d < best:
			best = d
			nearest = n


func _unhandled_input(event: InputEvent) -> void:
	if frozen or nearest == null:
		return
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		nearest.interact(self)
