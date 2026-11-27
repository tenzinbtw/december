class_name CharacterModel
extends Node3D
## Wraps one character .glb: PS1 materials, expression faces and a simple
## walk bob (the models aren't rigged yet, so walking is a hop + sway).

## Folder holding face_neutral.png, face_happy.png ... for this character.
@export_dir var faces_dir: String
## Face shown when the game starts.
@export var expression: String = "neutral"

var _face_mat: ShaderMaterial
var _model: Node3D
var _bob_t := 0.0
var _faces: Dictionary = {}


func _ready() -> void:
	_model = get_child(0) as Node3D
	PS1Materials.apply(self)
	var face := find_child("Face", true, false) as MeshInstance3D
	if face:
		# own copy, so changing this character's face doesn't touch anyone else
		_face_mat = (face.get_surface_override_material(0) as ShaderMaterial).duplicate()
		face.set_surface_override_material(0, _face_mat)
	for e in ["neutral", "happy", "sad", "angry", "surprised", "inquisitive"]:
		var p := faces_dir.path_join("face_%s.png" % e)
		if ResourceLoader.exists(p):
			_faces[e] = load(p)
	set_expression(expression)


func set_expression(e: String) -> void:
	if _face_mat == null:
		return
	if not _faces.has(e):
		push_warning("%s has no face '%s', using neutral" % [name, e])
		e = "neutral"
	_face_mat.set_shader_parameter("albedo_tex", _faces[e])
	expression = e


const PORTRAIT_LAYER := 20

## Put this character on the portrait camera's layer (only the speaker is,
## so nobody standing in front of them blocks their portrait).
func set_in_portrait(on: bool) -> void:
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		mi.set_layer_mask_value(PORTRAIT_LAYER, on)


## Centre of the face in world space (used to aim the portrait camera).
func face_point() -> Vector3:
	var face := find_child("Face", true, false) as MeshInstance3D
	if face == null:
		return global_position + Vector3.UP
	var box := face.get_aabb()
	return face.global_transform * box.get_center()


## Call every frame with the current walk speed (0..1).
var hold_pose := false


func animate_walk(delta: float, amount: float) -> void:
	if hold_pose:
		return
	if amount > 0.05:
		_bob_t += delta * 11.0
		_model.position.y = abs(sin(_bob_t)) * 0.07 * amount
		_model.rotation.z = sin(_bob_t) * 0.07 * amount
		_model.rotation.x = 0.06 * amount
	else:
		_bob_t = 0.0
		_model.position.y = lerp(_model.position.y, 0.0, delta * 12.0)
		_model.rotation.z = lerp(_model.rotation.z, 0.0, delta * 12.0)
		_model.rotation.x = lerp(_model.rotation.x, 0.0, delta * 12.0)
