class_name Player
extends CharacterBody3D
## Joshpyn. Walks relative to the camera, turns to face where he walks,
## bobs while moving. Space jumps; Space again in mid-air dives into a belly
## flop that slides along the ground. E/Enter talks or picks things up.

@export var speed := 3.0
@export var turn_speed := 12.0
@export var interact_range := 1.7
@export var jump_speed := 3.4
## Seconds between footprints while walking (about one per hop of the walk cycle).
@export var step_time := 0.333
## Ledges up to this tall (kerbs, the plaza edge, roots, low rubble) are stepped
## straight up onto instead of blocking him.
@export var step_height := 0.35
## Space in mid-air: he throws himself forward, arms out, and belly-flops.
@export var dive_speed := 4.6       # forward speed when he launches the dive
@export var dive_lift := 1.3        # little upward kick so the dive arcs
@export var slide_friction := 9.0   # how fast the belly slide slows (m/s per s)
@export var flop_rest := 0.35       # lying flat for a moment before getting up
@export var getup_time := 0.16

signal jumped
signal dived
signal flopped   # belly hits the ground
signal kicked(ball: RigidBody3D)
signal landed
## What the foot ray sees: the world, invisible stair ramps (8) and surface patches.
const FOOT_MASK := 1 | 8 | Surfaces.PATCH_LAYER
signal stepped(pos: Vector3, normal: Vector3, yaw: float, left: bool, collider: Object)

var frozen := true   # the intro unfreezes him
# after dialogue/menus, Space must be let go before it can jump again (the press
# that closed the last line shouldn't also jump)
var _jump_lock := true
var camera_rig: Node3D
var nearest: Node3D   # closest interactable in range, or null

@onready var model: CharacterModel = $Model

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _step_t := 0.0
var _left_foot := true
var _was_on_floor := true
var _air_t := 0.0
## Dive state: NONE, AIR (flying, arms forward), SLIDE (on his belly, sliding),
## REST (lying still a moment), GETUP (pushing himself up).
enum Dive { NONE, AIR, SLIDE, REST, GETUP }
var dive := Dive.NONE
var _dive_dir := Vector3.FORWARD
var _dive_t := 0.0
var _slide_speed := 0.0


func _ready() -> void:
	floor_snap_length = 0.3   # stick to the bumpy sand when walking downhill


func _physics_process(delta: float) -> void:
	if frozen:
		_jump_lock = true
	elif _jump_lock and not Input.is_action_pressed("jump"):
		_jump_lock = false
	var input := Vector2.ZERO
	if not frozen:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var yaw := camera_rig.global_rotation.y if camera_rig else 0.0
	var dir := (Basis(Vector3.UP, yaw) * Vector3(input.x, 0, input.y))
	if dir.length() > 1.0:
		dir = dir.normalized()
	if frozen and dive != Dive.NONE:
		_end_dive()   # a cutscene or dialogue starts: stand him straight back up
	var space := not frozen and not _jump_lock and Input.is_action_just_pressed("jump")
	if dive != Dive.NONE:
		_dive_physics(delta, dir)
		return
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	if not is_on_floor():
		velocity.y -= _gravity * delta
		if space and _air_t > 0.05:
			_start_dive(dir)
			return
	elif space:
		velocity.y = jump_speed
		jumped.emit()
	else:
		velocity.y = -0.5
	var stepped_up := _try_step_up(delta)
	var keep := velocity
	if stepped_up:
		velocity.x = 0.0   # already moved forward onto the ledge this frame
		velocity.z = 0.0
	move_and_slide()
	if stepped_up:
		velocity.x = keep.x
		velocity.z = keep.z
	_kick_things()
	var on_floor := is_on_floor()
	if on_floor and not _was_on_floor:
		if _air_t > 0.12:
			landed.emit()
		_footprint(true)   # landing: both feet
		_footprint(true)
	_was_on_floor = on_floor
	_air_t = 0.0 if on_floor else _air_t + delta
	model.airborne = _air_t > 0.12   # ignore tiny bumps

	if dir.length() > 0.1:
		face_towards(global_position + dir, delta)
	var moving: float = clamp(Vector2(velocity.x, velocity.z).length() / speed, 0.0, 1.0)
	model.animate_walk(delta, moving)
	if on_floor and moving > 0.3:
		_step_t += delta
		if _step_t >= step_time:
			_step_t = 0.0
			_footprint(false)
	else:
		_step_t = step_time * 0.5
	_find_nearest()


func _start_dive(dir: Vector3) -> void:
	# dive the way he's steering, or the way he faces if no key is held
	if dir.length() > 0.1:
		_dive_dir = dir.normalized()
	else:
		var y := model.rotation.y
		_dive_dir = Vector3(sin(y), 0, cos(y))
	face_towards(global_position + _dive_dir)
	velocity.x = _dive_dir.x * dive_speed
	velocity.z = _dive_dir.z * dive_speed
	velocity.y = maxf(velocity.y, 0.0) + dive_lift
	dive = Dive.AIR
	_dive_t = 0.0
	model.set_dive(1)
	dived.emit()


func _dive_physics(delta: float, dir: Vector3) -> void:
	_dive_t += delta
	match dive:
		Dive.AIR:
			# a touch of steering mid-air, but he's committed
			if dir.length() > 0.1:
				_dive_dir = _dive_dir.slerp(dir.normalized(), clampf(delta * 1.5, 0.0, 1.0)).normalized()
				face_towards(global_position + _dive_dir, delta * 0.4)
			var flat := Vector3(velocity.x, 0, velocity.z).length()
			velocity.x = _dive_dir.x * flat
			velocity.z = _dive_dir.z * flat
			velocity.y -= _gravity * delta
			move_and_slide()
			if is_on_floor():
				dive = Dive.SLIDE
				_dive_t = 0.0
				_slide_speed = clampf(Vector3(velocity.x, 0, velocity.z).length(), 2.5, 3.6)
				model.set_dive(2)
				flopped.emit()
		Dive.SLIDE:
			_slide_speed = maxf(0.0, _slide_speed - slide_friction * delta)
			velocity.x = _dive_dir.x * _slide_speed
			velocity.z = _dive_dir.z * _slide_speed
			velocity.y = -0.5 if is_on_floor() else velocity.y - _gravity * delta
			move_and_slide()
			if _slide_speed <= 0.05 or get_slide_collision_count() > 0 and _hit_wall():
				dive = Dive.REST
				_dive_t = 0.0
		Dive.REST:
			velocity = Vector3(0, -0.5 if is_on_floor() else velocity.y - _gravity * delta, 0)
			move_and_slide()
			if _dive_t >= flop_rest:
				dive = Dive.GETUP
				_dive_t = 0.0
				model.set_dive(3)
		Dive.GETUP:
			velocity = Vector3(0, -0.5, 0)
			move_and_slide()
			if _dive_t >= getup_time:
				_end_dive()
	_was_on_floor = is_on_floor()
	_air_t = 0.0 if _was_on_floor else _air_t + delta
	_kick_things()
	_find_nearest()


func _hit_wall() -> bool:
	for i in get_slide_collision_count():
		if get_slide_collision(i).get_normal().y < 0.5:
			return true
	return false


func _end_dive() -> void:
	dive = Dive.NONE
	model.set_dive(0)
	_jump_lock = true   # don't hop straight up off the same press


## Walking into a low ledge: if there's room above it and floor on top, hop the
## body up onto it (capsules can't climb anything taller than a few centimetres).
func _try_step_up(delta: float) -> bool:
	if not is_on_floor() or velocity.y > 0.0:
		return false
	var h := Vector3(velocity.x, 0, velocity.z) * delta
	if h.length() < 0.001:
		return false
	# look a little further ahead than one frame so slow walking still finds the edge
	var probe := h.normalized() * maxf(h.length(), 0.08)
	if not test_move(global_transform, probe):
		return false                      # nothing in the way
	var up := Vector3.UP * step_height
	if test_move(global_transform, up):
		return false                      # no headroom
	var raised := global_transform.translated(up)
	if test_move(raised, probe):
		return false                      # still blocked higher up: it's a wall
	var col := KinematicCollision3D.new()
	var ahead := raised.translated(h)
	if not test_move(ahead, -up * 1.01, col):
		return false                      # nothing to stand on
	if col.get_normal().y < 0.7:
		return false                      # too steep to stand on
	global_position = ahead.origin + col.get_travel()
	return true


func _footprint(_landing: bool) -> void:
	var side := -0.09 if _left_foot else 0.09
	_left_foot = not _left_foot
	var yaw := model.rotation.y
	var offset := Basis(Vector3.UP, yaw) * Vector3(side, 0, 0)
	var from := global_position + offset + Vector3.UP * 0.5
	# world, invisible ramps (wall layer) and the surface patches (rugs, manholes...)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.2, FOOT_MASK, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		stepped.emit(hit.position, hit.normal, yaw, side < 0, hit.collider)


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


var _kick_cool := 0.0

## Walking into the beach ball kicks it: along your direction, a little up.
func _kick_things() -> void:
	_kick_cool = maxf(0.0, _kick_cool - get_physics_process_delta_time())
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var b := c.get_collider() as RigidBody3D
		if b and b.is_in_group("kickable") and _kick_cool <= 0.0:
			var flat := Vector3(velocity.x, 0, velocity.z)
			if flat.length() < 0.5:
				flat = (b.global_position - global_position) * Vector3(1, 0, 1)
			var dir := flat.normalized()
			var power := clampf(flat.length() / speed, 0.4, 1.0)
			b.apply_central_impulse((dir * 3.2 + Vector3.UP * 1.8) * power * b.mass)
			_kick_cool = 0.35
			kicked.emit(b)
