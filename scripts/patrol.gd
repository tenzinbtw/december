class_name Patrol
extends Node
## Walks an NPC along a route of [x, z] points, back and forth (or round a loop),
## stopping a moment at each end to look around. Stops while a conversation or
## an area change is going on, and steps aside for nobody: if Joshpyn stands in
## the way the soldier waits until he moves. Everything happens in
## _physics_process (no await loops), so it ends the moment the scene is freed.

var npc: NPC
var game: Node3D
var route: PackedVector2Array
var loop := false          # true: last point leads back to the first
var speed := 1.1
var end_wait := 2.5        # seconds at each end (and each loop corner = 0)
var _i := 1
var _dir := 1
var _wait := 0.0
var _state := ""           # "walk", "wait", "blocked", "paused"
var _ray := PhysicsRayQueryParameters3D.new()


static func attach(n: NPC, g: Node3D, pts: Array, is_loop: bool, spd: float) -> Patrol:
	var p := Patrol.new()
	p.name = "Patrol"
	p.npc = n
	p.game = g
	for v: Array in pts:
		p.route.append(Vector2(v[0], v[1]))
	p.loop = is_loop
	p.speed = spd
	p.end_wait = 0.0 if is_loop else 2.5
	n.add_child(p)
	return p


func _ready() -> void:
	_ray.collision_mask = 1 | 8
	npc.global_position.x = route[0].x
	npc.global_position.z = route[0].y
	_go("walk")


func _go(s: String) -> void:
	if s == _state:
		return
	_state = s
	npc.model.play_anim("walk" if s == "walk" else "idle")


func _physics_process(delta: float) -> void:
	if not is_instance_valid(game) or game.busy or GameState.changing:
		_state = "paused"   # NPC.attend()/rest() handle the anim while talking
		return
	if _state == "paused":
		_state = ""
		_go("wait" if _wait > 0.0 else "walk")
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_go("walk")
		return
	var p := npc.global_position
	var to := Vector3(route[_i].x, p.y, route[_i].y) - p
	to.y = 0.0
	if to.length() < 0.06:
		_next()
		return
	var d := to.normalized()
	var pl: Vector3 = game.player.global_position - p
	pl.y = 0.0
	if pl.length() < 1.25 and pl.normalized().dot(d) > 0.3:
		_go("blocked")
		return
	_go("walk")
	var step := d * minf(speed * delta, to.length())
	var np := p + step
	_ray.from = np + Vector3.UP * 1.2
	_ray.to = np + Vector3.DOWN * 2.0
	var hit := npc.get_world_3d().direct_space_state.intersect_ray(_ray)
	if hit:
		np.y = hit.position.y
	npc.global_position = np
	npc.model.rotation.y = lerp_angle(npc.model.rotation.y, atan2(d.x, d.z) - npc.rotation.y, minf(1.0, delta * 10.0))


func _next() -> void:
	var last := route.size() - 1
	if loop:
		_i = (_i + 1) % route.size()
		return
	if (_i == last and _dir > 0) or (_i == 0 and _dir < 0):
		_dir = -_dir
		_wait = end_wait
		_go("wait")
	_i += _dir
