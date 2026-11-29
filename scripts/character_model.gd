class_name CharacterModel
extends Node3D
## Wraps one character .glb: PS1 materials, expression faces and a simple
## walk bob (the models aren't rigged yet, so walking is a hop + sway).

## Folder holding face_neutral.png, face_happy.png ... for this character.
@export_dir var faces_dir: String
## Keep alpha-blended materials see-through (the goldfish's bowl and water).
@export var see_through := false
## Face shown when the game starts.
@export var expression: String = "neutral"

var _face_mat: ShaderMaterial
var _model: Node3D
var _bob_t := 0.0
var _faces: Dictionary = {}
var _anim: AnimationPlayer   # set when the .glb is rigged (has idle / walk)


func _ready() -> void:
	_model = get_child(0) as Node3D
	PS1Materials.apply(self, see_through)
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
	_anim = find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _anim:
		_setup_anims()
		if _anim.has_animation("idle"):
			_anim.play("idle")


## The rig's clips are stepped (walk 12 fps, idle 6 fps; see characters/rig/rig.py).
## glTF stores the steps as baked linear keys, so rebuild each track with one
## NEAREST key per frame, sampled in the middle of the frame. Truly choppy.
const CLIP_FPS := {"walk": 12.0, "idle": 6.0, "fight": 8.0, "warm": 6.0, "peer": 4.0, "guard": 4.0}

static func make_stepped(a: Animation, fps: float) -> void:
	var frames := int(round((a.length - 1.0 / 24.0) * fps))
	a.loop_mode = Animation.LOOP_LINEAR
	for t in a.get_track_count():
		var type := a.track_get_type(t)
		var vals: Array = []
		for i in frames:
			var time := (i + 0.5) / fps
			match type:
				Animation.TYPE_POSITION_3D: vals.append(a.position_track_interpolate(t, time))
				Animation.TYPE_ROTATION_3D: vals.append(a.rotation_track_interpolate(t, time))
				Animation.TYPE_SCALE_3D: vals.append(a.scale_track_interpolate(t, time))
				_: vals.append(null)
		if vals.is_empty() or vals[0] == null:
			continue
		while a.track_get_key_count(t) > 0:
			a.track_remove_key(t, 0)
		for i in frames:
			a.track_insert_key(t, i / fps, vals[i])
		a.track_set_interpolation_type(t, Animation.INTERPOLATION_NEAREST)
	a.length = frames / fps


func _setup_anims() -> void:
	for an in _anim.get_animation_list():
		make_stepped(_anim.get_animation(an), CLIP_FPS.get(an, 12.0))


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


## Play "walk" / "idle" (used by cutscenes for NPCs).
func play_anim(a: String) -> void:
	if _anim and _anim.has_animation(a):
		_anim.play(a)


## Centre of the face in world space (used to aim the portrait camera).
## Follows the head bone, so it stays right when the head bends (peer, fight).
func face_point() -> Vector3:
	var face := find_child("Face", true, false) as MeshInstance3D
	if face == null:
		return global_position + Vector3.UP
	var box := face.get_aabb()
	var p := face.global_transform * box.get_center()
	var h := _head_delta()
	return h * p


## Which way the face is pointing right now (world space).
func face_forward() -> Vector3:
	var h := _head_delta()
	return (h.basis * global_basis.z).normalized()


## World-space transform that takes a point from the head's rest pose to where
## the head is in the current animation frame.
func _head_delta() -> Transform3D:
	var skel := find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null:
		return Transform3D.IDENTITY
	var i := skel.find_bone("head")
	if i < 0:
		return Transform3D.IDENTITY
	var d := skel.get_bone_global_pose(i) * skel.get_bone_global_rest(i).affine_inverse()
	return skel.global_transform * d * skel.global_transform.affine_inverse()


## Call every frame with the current walk speed (0..1).
var hold_pose := false
var airborne := false   # mid-jump: freeze on the walk's in-the-air frame
var _in_air_pose := false
var _last_air_left := false


func animate_walk(delta: float, amount: float) -> void:
	if hold_pose:
		return
	if _anim and _anim.has_animation("walk"):
		# rigged: stepped walk / idle clips from characters/rig/rig.py
		if airborne:
			if not _in_air_pose:
				# Pick the pose ONCE per jump. (A paused AnimationPlayer reports
				# current_animation as "", so checking that re-picked every frame
				# and flipped him left/right/left: the glitchy jump.)
				_in_air_pose = true
				# jump off whichever foot the walk was on: in the first hop of the
				# cycle the left leg leads, so that's the foot he pushes off with.
				# Standing still, he alternates.
				var left: bool
				if _anim.current_animation == "walk":
					left = fmod(_anim.current_animation_position * 12.0, 8.0) < 4.0
				else:
					left = not _last_air_left
				_last_air_left = left
				if _anim.has_animation("jump"):
					# held pose from rig.py: 0 = pushed off the left foot, 1 = the right
					_anim.play("jump")
					_anim.seek((0.0 if left else 1.0) / 4.0 + 0.01, true)
				else:
					_anim.play("walk")
					_anim.seek((2.0 if left else 6.0) / 12.0, true)
				_anim.pause()
			return
		_in_air_pose = false
		var want := "walk" if amount > 0.05 else "idle"
		if _anim.current_animation != want or not _anim.is_playing():
			_anim.play(want)
		_anim.speed_scale = clamp(amount, 0.6, 1.0) if want == "walk" else 1.0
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
