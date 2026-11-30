class_name RobotPile
extends Node3D
## A pile of things the scrap robots move about (see robot_task.gd): crates,
## scrap bales, chunks of scrap, spare parts. Built in code, pixel textures.
##   kind     what it holds: crate, bale, scrap, part
##   cap      how many fit; layout "column" (one on top of another) or "grid" (2x2 per layer)
##   endless  a source that never runs out (a scrap heap, a parts shelf)
##   sink     things put here vanish a moment later (a skip, the workbench)
##   approach where a robot stands to work on it

const ENV := "res://assets/env/rust-yards-1/rust-yards-1_%s.png"

var kind := "crate"
var cap := 6
var layout := "column"
var endless := false
var sink := false
var approach := Vector3.ZERO
var items: Array[Node3D] = []

static var _mats := {}


static func make(parent: Node3D, k: String, at: Vector3, approach_at: Vector3, start := 0, capacity := 6, lay := "column") -> RobotPile:
	var p := RobotPile.new()
	p.name = "Pile_" + k
	p.kind = k
	p.cap = capacity
	p.layout = lay
	parent.add_child(p)
	p.global_position = at
	p.approach = approach_at
	for i in start:
		p.put(p.new_item())
	return p


func is_empty() -> bool:
	return items.is_empty()


func is_full() -> bool:
	return not sink and not endless and items.size() >= cap


func take() -> Node3D:
	if items.is_empty():
		if endless:
			var n := new_item()
			add_child(n)
			return n
		return null
	return items.pop_back()


func put(n: Node3D) -> void:
	if n.get_parent():
		n.reparent(self, false)
	else:
		add_child(n)
	n.rotation = Vector3(0, randf_range(-0.12, 0.12), 0)
	if sink:
		n.position = Vector3(randf_range(-0.15, 0.15), 0.0, randf_range(-0.1, 0.1))
		get_tree().create_timer(2.0, false).timeout.connect(n.queue_free)
		return
	n.position = _slot(items.size())
	items.append(n)


func _slot(i: int) -> Vector3:
	var h := _height()
	if layout == "grid":
		var layer := i / 4
		var c := i % 4
		return Vector3((c % 2 - 0.5) * 0.52, layer * h, (c / 2 - 0.5) * 0.52)
	return Vector3(0, i * h, 0)


func _height() -> float:
	match kind:
		"crate": return 0.5
		"bale": return 0.36
		"part": return 0.12
	return 0.3


# ------------------------------------------------------------ the things

func new_item() -> Node3D:
	var n := Node3D.new()
	match kind:
		"crate":
			_box(n, Vector3(0.48, 0.48, 0.48), Vector3(0, 0.24, 0), _tex_mat("crate", ENV % "crate"))
		"bale":
			# crushed scrap cube with two steel straps
			_box(n, Vector3(0.34, 0.34, 0.34), Vector3(0, 0.17, 0), _img_mat("bale", _bale_img()))
			for x in [-0.09, 0.09]:
				_box(n, Vector3(0.025, 0.355, 0.355), Vector3(x, 0.17, 0), _col_mat("strap", Color(0.62, 0.64, 0.66)))
		"scrap":
			var cols := [Color(0.54, 0.29, 0.17), Color(0.42, 0.43, 0.45), Color(0.3, 0.42, 0.55), Color(0.62, 0.52, 0.3)]
			for j in 3:
				var b := _box(n, Vector3(randf_range(0.14, 0.3), randf_range(0.06, 0.14), randf_range(0.12, 0.26)),
						Vector3(randf_range(-0.06, 0.06), 0.05 + j * 0.07, randf_range(-0.05, 0.05)), _col_mat("scrap%d" % (j % 4), cols[(j + randi()) % 4]))
				b.rotation = Vector3(randf_range(-0.4, 0.4), randf_range(0, 3), randf_range(-0.4, 0.4))
		"part":
			# a spare robot part: a little gearbox with a cog on it
			_box(n, Vector3(0.2, 0.1, 0.14), Vector3(0, 0.05, 0), _col_mat("part", Color(0.45, 0.47, 0.5)))
			var cog := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.06
			cm.bottom_radius = 0.06
			cm.height = 0.03
			cm.radial_segments = 8
			cog.mesh = cm
			cog.material_override = _col_mat("brass", Color(0.8, 0.62, 0.25))
			cog.position = Vector3(0.0, 0.11, 0)
			n.add_child(cog)
	PS1Materials.apply(n)
	return n


static func _box(parent: Node3D, size: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _col_mat(key: String, c: Color) -> StandardMaterial3D:
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		_mats[key] = m
	return _mats[key]


static func _tex_mat(key: String, path: String) -> StandardMaterial3D:
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(path)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_mats[key] = m
	return _mats[key]


static func _img_mat(key: String, img: Image) -> StandardMaterial3D:
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(img)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_mats[key] = m
	return _mats[key]


## Squashed junk: flat chunks of rust, steel, blue and mustard paint.
static func _bale_img() -> Image:
	var img := Image.create(8, 8, false, Image.FORMAT_RGB8)
	var cols := [Color("6a6c6e"), Color("8a4a2a"), Color("4d6f99"), Color("9a8a5a"), Color("5a5c5e"), Color("c9702e")]
	var r := RandomNumberGenerator.new()
	r.seed = 5
	for y in 8:
		var c: Color = cols[r.randi() % cols.size()]
		for x in 8:
			if r.randf() < 0.3:
				c = cols[r.randi() % cols.size()]
			img.set_pixel(x, y, c)
	return img
