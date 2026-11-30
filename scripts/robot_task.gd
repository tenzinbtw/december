class_name RobotTask
extends Node
## Gives a scrap robot a job: a list of steps it works through, round and round.
## Everything happens in _physics_process (no await loops), so it stops the
## moment the area is left, and it pauses while a conversation or an area change
## is going on. If Joshpyn stands in its way it stops and waits for him to move.
##
## Steps (each a Dictionary):
##   {"go": [x, z]}                 drive there (mode drive, or carry while holding something)
##   {"go": [x, z], "mode": "sweep"} drive there sweeping
##   {"face": [x, z]}               turn on the spot to face a point
##   {"wait": s, "mode": "idle"}    stand there for s seconds doing mode
##   {"pick": "pile"}               reach down and pick the top thing off a pile
##                                  (a pile that's empty: swap "src"/"dst" and start over)
##   {"drop": "pile"}               put what it holds on a pile
##   {"compact": s}                 lid open, crunch for s seconds, the held thing is gone
##   {"make": "pile"}               out pops a bale onto that pile (waits while the pile is full)
## Piles are named in `piles`; "src"/"dst" are swapped when src runs out (the
## crate stacker shuffles the stack across and back again).

var npc: NPC
var game: Node3D
var model: RobotModel
var steps: Array = []
var piles := {}
var speed := 0.9
var turn_speed := 3.0

var _i := 0
var _t := 0.0
var _phase := 0
var _held: Node3D
var _paused := false
var _ray := PhysicsRayQueryParameters3D.new()


static func attach(n: NPC, g: Node3D, step_list: Array, pile_map: Dictionary, spd := 0.9) -> RobotTask:
	var t := RobotTask.new()
	t.name = "RobotTask"
	t.npc = n
	t.game = g
	t.model = n.model as RobotModel
	t.steps = step_list
	t.piles = pile_map.duplicate()
	t.speed = spd
	n.add_child(t)
	return t


func _ready() -> void:
	_ray.collision_mask = 1 | 8
	_begin()


func _pile(name: String) -> RobotPile:
	return piles.get(name) as RobotPile


func _begin() -> void:
	_t = 0.0
	_phase = 0
	var s: Dictionary = steps[_i]
	if s.has("wait"):
		model.play_anim(s.get("mode", "idle"))
	elif s.has("compact"):
		model.play_anim("compact")


func _next() -> void:
	_i = (_i + 1) % steps.size()
	_begin()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(game) or game.busy or GameState.changing:
		_paused = true   # NPC.attend()/rest() handle facing and the talk anim
		return
	if _paused:
		_paused = false
		_begin()
	var s: Dictionary = steps[_i]
	if s.has("go"):
		_drive(s, delta)
	elif s.has("face"):
		if _turn_to(_point(s.face, true), delta):
			_next()
	elif s.has("wait"):
		_t += delta
		if _t >= float(s.wait):
			_next()
	elif s.has("pick"):
		_pick(s, delta)
	elif s.has("drop"):
		_drop(s, delta)
	elif s.has("compact"):
		_t += delta
		if _t >= float(s.compact):
			if _held:
				_held.queue_free()
				_held = null
			model.play_anim("idle")
			_next()
	elif s.has("make"):
		var p := _pile(s.make)
		if p.is_full():
			model.play_anim("idle")
			return
		p.put(p.new_item())
		_noise("land_metal")
		_next()


func _drive(s: Dictionary, delta: float) -> void:
	var target := _point(s.go)
	var p := npc.global_position
	var to := target - p
	to.y = 0.0
	if to.length() < 0.05:
		_next()
		return
	# turn first, then roll (treads): no driving sideways
	if not _turn_to(target, delta, 0.35):
		model.play_anim("hold" if _held else "idle")
		return
	var d := to.normalized()
	var pl: Vector3 = game.player.global_position - p
	pl.y = 0.0
	if pl.length() < 1.2 and pl.normalized().dot(d) > 0.3:
		model.play_anim("hold" if _held else "idle")
		return
	model.play_anim(s.get("mode", "carry" if _held else "drive"))
	var np := p + d * minf(speed * delta, to.length())
	_ray.from = np + Vector3.UP * 1.0
	_ray.to = np + Vector3.DOWN * 1.5
	var hit := npc.get_world_3d().direct_space_state.intersect_ray(_ray)
	if hit:
		np.y = hit.position.y
	npc.global_position = np


## [x, z], or a pile's name: where to stand to work on it (or, facing, the pile itself).
func _point(v: Variant, pile_itself := false) -> Vector3:
	if v is String:
		var p := _pile(v)
		return p.global_position if pile_itself else p.approach
	return Vector3(v[0], 0, v[1])


## A clunk when Joshpyn is close enough to hear it.
func _noise(sfx: String) -> void:
	if game.player.global_position.distance_to(npc.global_position) < 7.0:
		Sound.play(sfx, 0.1, -8.0)


## Turns the model toward a point. True once it's facing it (within `slack` radians).
func _turn_to(at: Vector3, delta: float, slack := 0.05) -> bool:
	var d := at - npc.global_position
	d.y = 0.0
	if d.length() < 0.01:
		return true
	var want := atan2(d.x, d.z) - npc.rotation.y
	var diff := wrapf(want - model.rotation.y, -PI, PI)
	var step := turn_speed * delta
	model.rotation.y += clampf(diff, -step, step)
	return absf(diff) <= maxf(slack, step)


## Reach down (0.4 s), take the thing, lift it (0.4 s).
func _pick(s: Dictionary, delta: float) -> void:
	_t += delta
	var p := _pile(s.pick)
	if _phase == 0:
		if p == null or (p.is_empty() and not p.endless):
			# nothing left here: swap the piles round and start again
			var a: Variant = piles.get("src")
			piles["src"] = piles.get("dst")
			piles["dst"] = a
			_i = 0
			_begin()
			return
		model.play_anim("sweep")   # arms down
		model.arm_l.rotation.y = 0.0
		_phase = 1
		_t = 0.0
	elif _phase == 1 and _t > 0.4:
		_held = p.take()
		if _held:
			_held.reparent(model.hold, false)
			_held.position = Vector3(0, 0.0, 0.0)
			_held.rotation = Vector3.ZERO
		model.play_anim("hold")
		_phase = 2
		_t = 0.0
	elif _phase == 2 and _t > 0.4:
		_next()


func _drop(s: Dictionary, delta: float) -> void:
	_t += delta
	var p := _pile(s.drop)
	if _phase == 0:
		if p.is_full():
			model.play_anim("hold")
			return
		model.play_anim("tinker")
		_phase = 1
		_t = 0.0
	elif _phase == 1 and _t > 0.5:
		if _held:
			p.put(_held)
			_held = null
			_noise("land_metal")
		model.play_anim("idle")
		_phase = 2
		_t = 0.0
	elif _phase == 2 and _t > 0.3:
		_next()
