class_name Footprints
extends Node3D
## Pixel footprints left in the sand. A fixed pool of small quads that fade out.

@export var max_prints := 60
@export var lifetime := 30.0
## Only these meshes (by name prefix) take prints.
@export var surfaces: PackedStringArray = ["sand", "wet_sand"]

const TEX := preload("res://assets/footprint.png")
var _pool: Array[MeshInstance3D] = []
var _age: Array[float] = []
var _next := 0
var _mat: StandardMaterial3D


func _ready() -> void:
	_mat = StandardMaterial3D.new()
	_mat.albedo_texture = TEX
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.roughness = 1.0
	_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var quad := QuadMesh.new()
	quad.size = Vector2(0.14, 0.24)
	quad.orientation = PlaneMesh.FACE_Y
	for i in max_prints:
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = _mat.duplicate()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.hide()
		add_child(mi)
		_pool.append(mi)
		_age.append(0.0)


func add_print(pos: Vector3, normal: Vector3, yaw: float, left: bool, collider: Object) -> void:
	if not _takes_prints(collider):
		return
	var mi := _pool[_next]
	_age[_next] = 0.0
	_next = (_next + 1) % _pool.size()
	var up := normal.normalized()
	var fwd := (Basis(Vector3.UP, yaw) * Vector3.BACK)
	fwd = (fwd - up * fwd.dot(up)).normalized()
	var right := up.cross(fwd).normalized()
	mi.global_transform = Transform3D(Basis(right * (-1.0 if left else 1.0), up, fwd), pos + up * 0.012)
	(mi.material_override as StandardMaterial3D).albedo_color.a = 1.0
	mi.show()


func _takes_prints(collider: Object) -> bool:
	if collider == null or not (collider is Node):
		return false
	var owner_mesh := (collider as Node).get_parent()
	if owner_mesh == null:
		return false
	var n := String(owner_mesh.name).get_slice(".", 0)
	return n in surfaces


func _process(delta: float) -> void:
	for i in _pool.size():
		var mi := _pool[i]
		if not mi.visible:
			continue
		_age[i] += delta
		var left := 1.0 - _age[i] / lifetime
		if left <= 0.0:
			mi.hide()
		else:
			# fade in a few steps, not smoothly
			(mi.material_override as StandardMaterial3D).albedo_color.a = ceilf(left * 4.0) / 4.0
