class_name HeadFog
extends Node3D
## A churning black fog cloud that hides Joshpyn's head until he has seen
## himself (flag `saw_reflection`, set in the phone scene at Lone Cove). The
## puffs are pixel billboards, nudged toward the camera so the head never pokes
## through. It isn't on the portrait layer, so his phone reflection still
## shows his face. "@ head_fog_clears" blows it away; if the flag is already on
## when an area loads, there's no fog at all.

const FLAG := "saw_reflection"
## Puff layout around the head: offset (metres) and size (metres).
const PUFFS := [
	[Vector3(0, 0.02, 0), 0.62],
	[Vector3(-0.2, 0.12, 0.0), 0.36], [Vector3(0.2, 0.14, 0.0), 0.36],
	[Vector3(-0.22, -0.1, 0.0), 0.32], [Vector3(0.22, -0.08, 0.0), 0.32],
	[Vector3(0.0, 0.26, 0.0), 0.34], [Vector3(-0.08, -0.2, 0.0), 0.3],
	[Vector3(0.1, 0.22, 0.0), 0.26], [Vector3(-0.14, 0.24, 0.0), 0.24],
]
const TEX := 32
## Everything above times this (the head with its quills is big).
const SCALE := 1.45

var model: CharacterModel
var _puffs: Array[Sprite3D] = []
var _base: Array[Vector3] = []
var _t := 0.0
var _clearing := false
static var _tex: Array[Texture2D] = []


static func attach(to_model: CharacterModel) -> HeadFog:
	var f := HeadFog.new()
	f.name = "HeadFog"
	f.model = to_model
	to_model.add_child(f)
	return f


func _ready() -> void:
	top_level = true
	if _tex.is_empty():
		for i in 3:
			_tex.append(_make_puff(i))
	for i in PUFFS.size():
		var s := Sprite3D.new()
		s.texture = _tex[i % _tex.size()]
		s.pixel_size = float(PUFFS[i][1]) * SCALE / TEX
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.shaded = false
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		s.render_priority = i   # later puffs draw over earlier ones
		add_child(s)
		_puffs.append(s)
		_base.append(PUFFS[i][0] * SCALE)


func _process(delta: float) -> void:
	if not is_instance_valid(model):
		return
	if not _clearing and GameState.flags.get(FLAG, false):
		clear()   # safety net if the dialogue file has no "@ head_fog_clears"
	visible = model.is_visible_in_tree()
	_t += delta
	var cam := get_viewport().get_camera_3d()
	# centre of the head: a little behind and above the face
	var face := model.face_point()
	var c := face - model.face_forward() * 0.2 + Vector3(0, 0.06, 0)
	if model.spinning and model.spin_ball:
		c = model.spin_ball.global_position   # curled up: the fog wraps the whole ball
	var to_cam := Vector3.ZERO
	if cam:
		to_cam = (cam.global_position - c).normalized()
	global_position = c + to_cam * 0.42
	# camera-facing frame so the layout offsets are "screen" offsets
	if cam:
		global_basis = cam.global_basis
	if _clearing:
		return
	# churn: stepped at 8 fps, each puff drifting on its own little loop
	var step := floorf(_t * 8.0) / 8.0
	for i in _puffs.size():
		var p := _base[i]
		_puffs[i].position = p + Vector3(sin(step * 2.1 + i * 1.7), cos(step * 1.7 + i * 2.3), 0) * 0.025
		_puffs[i].texture = _tex[(i + int(step * 4.0)) % _tex.size()]


## Blow the fog away (puffs scatter and shrink), then remove it.
func clear() -> void:
	if _clearing:
		return
	_clearing = true
	for k in range(1, 9):
		for i in _puffs.size():
			var out := _base[i].normalized() if _base[i].length() > 0.01 else Vector3(0, 1, 0)
			_puffs[i].position = _base[i] + out * 0.08 * k + Vector3(0, 0.03 * k, 0)
			_puffs[i].scale = Vector3.ONE * (1.0 - k / 9.0)
		await get_tree().create_timer(1.0 / 10.0, false).timeout
	queue_free()


## A round, lumpy, near-black puff with a dithered edge and a faint dark-purple rim.
static func _make_puff(seed_i: int) -> Texture2D:
	var img := Image.create(TEX, TEX, false, Image.FORMAT_RGBA8)
	var bayer := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
	var rng := RandomNumberGenerator.new()
	rng.seed = 77 + seed_i
	var bumps: Array[Vector3] = []
	for b in 5:
		var a := rng.randf() * TAU
		bumps.append(Vector3(cos(a) * 7.0, sin(a) * 7.0, rng.randf_range(5.0, 8.0)))
	var core := Color(0.02, 0.015, 0.035)
	var rim := Color(0.13, 0.09, 0.18)
	var mid := TEX / 2.0 - 0.5
	for y in TEX:
		for x in TEX:
			var p := Vector2(x - mid, y - mid)
			var d := p.length() / 10.5
			for b in bumps:
				d = minf(d, Vector2(p.x - b.x, p.y - b.y).length() / b.z)
			var thr: float = (bayer[(y % 4) * 4 + (x % 4)] + 0.5) / 16.0
			if d > 1.0 or (d > 0.82 and (d - 0.82) / 0.18 > thr):
				continue
			var col := core
			if d > 0.7 and (d - 0.7) / 0.3 > thr:
				col = rim
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)
