class_name EelSpeaker
extends CharacterModel
## Lets the goldfish's eels talk in the dialogue box with their own portrait:
## "Eel [happy]: ..." in a dialogue file. Not a model of its own: the portrait
## camera looks at the head of the goldfish's left arm eel, and the
## expression swaps every eel's face texture (neutral, happy, angry, surprised;
## any other face shows neutral).

var area: Node        # beach_day_area.gd (has set_eel_faces)
var fish: CharacterModel
const BONE := "handeel_l_2"


func _ready() -> void:
	pass   # nothing to import: it borrows the goldfish's model


func set_expression(e: String) -> void:
	expression = e if e in ["neutral", "happy", "angry", "surprised"] else "neutral"
	if area:
		area.set_eel_faces(expression)


## The eel is part of the goldfish's model, so put the goldfish on the
## portrait layer while the eel talks. (Turning it off is left to the goldfish's
## own entry, or the eel would hide him while he's the one talking.)
func set_in_portrait(on: bool) -> void:
	if on and fish:
		fish.set_in_portrait(true)


func face_point() -> Vector3:
	var skel := fish.find_child("Skeleton3D", true, false) as Skeleton3D if fish else null
	var i := skel.find_bone(BONE) if skel else -1
	if i < 0:
		return fish.global_position + Vector3(0, 0.45, 0) if fish else global_position
	var pose := skel.global_transform * skel.get_bone_global_pose(i)
	return pose.origin + pose.basis.y.normalized() * 0.07


## Not normalised on purpose: the portrait camera sits face_point + this * 0.95,
## and an eel's head is small, so the camera comes in close.
func face_forward() -> Vector3:
	var f := fish.global_basis.z if fish else Vector3.FORWARD
	f.y = 0
	return (f.normalized() + Vector3(0, 0.25, 0)) * 0.32
