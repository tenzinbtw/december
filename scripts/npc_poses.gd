class_name NpcPoses
extends RefCounted
## Extra NPC clips built in code from the townsfolk rig's bones (root, hips, spine,
## head, arm_L/R, leg_L/R, foot_L/R), so nobody needs re-exporting. The rig has no
## knees or elbows: sitting means legs straight out in front, chibi style.
##
## Bone space (same as the dive in character_model.gd): every bone points up at
## rest; a negative X angle swings an arm or leg forward, positive X tips the head
## or spine forward/down. Z spreads a limb sideways (positive = outward for _L;
## the R side is mirrored automatically). Y twists (head turning left/right).
##
##   sit    sitting on the ground or a bench, legs out, hands at the sides
##   fish   sitting, both hands on a rod in the lap, a little tug now and then
##   dig    sitting, leaning in and patting the sand (the kid at the sandcastle)
##   lookout  sitting leaning back on their hands, looking slowly left and right
##            (the lifeguard on her tower's deck, legs out over the edge)
##   ledge  lookout without looking around (while being talked to)
## Standing ones (the Green District militia, 2026-11-30):
##   watch       on guard, at ease, head slowly scanning left and right
##   salute      right paw up at the helmet brim (at the flag)
##   load        bent over a mortar tube, dropping a round in
##   binoculars  both paws up at the face, looking out (the scout on the tower)
##   gesture     talking with one paw, nodding (J. Otter pleading his case, the fox sentry)
## Downtown, the pig boss's door (2026-11-30):
##   crossed     big arms folded across the chest, eyes slowly sweeping the street (her bear bouncers)
##   loom        arms still folded, leaning in and glaring down (a bouncer while Joshpyn talks to him)

const BONES := ["root", "hips", "spine", "head", "arm_L", "arm_R", "leg_L", "leg_R", "foot_L", "foot_R"]
const SIT_LEGS := {"leg": [-88, 4], "foot": [0, 0]}

## name -> [fps, drop (true = hips down to the ground), frames]
## Each frame: part -> [x, z] or [x, z, y] degrees; "head" etc. "arm" covers both arms.
const CLIPS := {
	"watch": [1.5, false, [
		{"arm": [4, 8], "head": [0, 0, 0]},
		{"arm": [4, 8], "head": [0, 0, 18]},
		{"arm": [4, 8], "head": [0, 0, 18]},
		{"arm": [4, 8], "head": [0, 0, 0]},
		{"arm": [4, 8], "head": [0, 0, -18]},
		{"arm": [4, 8], "head": [0, 0, -18]},
	]],
	"salute": [2.0, false, [
		{"arm_R": [-152, -34], "arm_L": [0, 5], "head": [-3, 0], "spine": [-3, 0]},
		{"arm_R": [-152, -34], "arm_L": [0, 5], "head": [-3, 0], "spine": [-3, 0]},
	]],
	"load": [3.0, false, [
		{"arm": [-78, -12], "spine": [26, 0], "head": [14, 0]},
		{"arm": [-78, -12], "spine": [26, 0], "head": [14, 0]},
		{"arm": [-62, -12], "spine": [30, 0], "head": [18, 0]},
		{"arm": [-20, 6], "spine": [4, 0], "head": [-6, 0]},
		{"arm": [-20, 6], "spine": [2, 0], "head": [-10, 0]},
		{"arm": [-50, -4], "spine": [12, 0], "head": [4, 0]},
	]],
	"binoculars": [1.5, false, [
		{"arm": [-138, -24], "head": [-6, 0, 0], "spine": [-2, 0]},
		{"arm": [-138, -24], "head": [-6, 0, 12], "spine": [-2, 0, 6]},
		{"arm": [-138, -24], "head": [-6, 0, 12], "spine": [-2, 0, 6]},
		{"arm": [-138, -24], "head": [-6, 0, -12], "spine": [-2, 0, -6]},
		{"arm": [-138, -24], "head": [-6, 0, -12], "spine": [-2, 0, -6]},
	]],
	"gesture": [3.0, false, [
		{"arm_R": [-40, -8], "arm_L": [-6, 6], "head": [4, 0]},
		{"arm_R": [-58, -4], "arm_L": [-6, 6], "head": [0, 0]},
		{"arm_R": [-34, -14], "arm_L": [-10, 6], "head": [5, 0, 6]},
		{"arm_R": [-52, -2], "arm_L": [-6, 6], "head": [2, 0, 6]},
		{"arm_R": [-12, 4], "arm_L": [-6, 6], "head": [0, 0]},
		{"arm_R": [-12, 4], "arm_L": [-6, 6], "head": [3, 0]},
	]],
	"crossed": [1.2, false, [
		{"arm": [-74, 40], "spine": [-4, 0], "head": [-2, 0, 0]},
		{"arm": [-74, 40], "spine": [-4, 0], "head": [-2, 0, 0]},
		{"arm": [-74, 40], "spine": [-4, 0, 4], "head": [-2, 0, 14]},
		{"arm": [-74, 40], "spine": [-4, 0, 4], "head": [-2, 0, 14]},
		{"arm": [-74, 40], "spine": [-4, 0], "head": [-2, 0, 0]},
		{"arm": [-74, 40], "spine": [-4, 0, -4], "head": [-2, 0, -14]},
		{"arm": [-74, 40], "spine": [-4, 0, -4], "head": [-2, 0, -14]},
	]],
	"loom": [1.0, false, [
		{"arm": [-74, 40], "spine": [8, 0], "head": [12, 0]},
		{"arm": [-74, 40], "spine": [9, 0], "head": [14, 0, 4]},
	]],
	"sit": [3.0, true, [
		{"arm": [-8, 18], "head": [0, 0]},
		{"arm": [-8, 18], "head": [3, 0], "spine": [2, 0]},
	]],
	"fish": [4.0, true, [
		{"arm": [-55, -14], "head": [8, 0], "spine": [4, 0]},
		{"arm": [-55, -14], "head": [8, 0], "spine": [4, 0]},
		{"arm": [-55, -14], "head": [10, 0], "spine": [5, 0]},
		{"arm": [-55, -14], "head": [8, 0], "spine": [4, 0]},
		{"arm": [-55, -14], "head": [8, 0], "spine": [4, 0]},
		{"arm": [-70, -14], "head": [2, 0], "spine": [-2, 0]},   # tug!
		{"arm": [-62, -14], "head": [4, 0], "spine": [0, 0]},
		{"arm": [-55, -14], "head": [8, 0], "spine": [4, 0]},
	]],
	"dig": [4.0, true, [
		{"arm_L": [-50, -6], "arm_R": [-30, -6], "head": [18, 0], "spine": [16, 0]},
		{"arm_L": [-38, -6], "arm_R": [-48, -6], "head": [16, 0], "spine": [18, 0]},
		{"arm_L": [-30, -6], "arm_R": [-50, -6], "head": [18, 0], "spine": [16, 0]},
		{"arm_L": [-48, -6], "arm_R": [-38, -6], "head": [20, 0], "spine": [18, 0]},
	]],
	"ledge": [2.0, true, [
		{"arm": [24, 22], "spine": [-6, 0], "head": [4, 0, 0]},
	]],
	"lookout": [2.0, true, [
		{"arm": [24, 22], "spine": [-6, 0], "head": [4, 0, 0]},
		{"arm": [24, 22], "spine": [-6, 0], "head": [4, 0, 16]},
		{"arm": [24, 22], "spine": [-6, 0], "head": [4, 0, 26]},
		{"arm": [24, 22], "spine": [-6, 0], "head": [4, 0, 16]},
		{"arm": [24, 22], "spine": [-6, 0], "head": [4, 0, 0]},
		{"arm": [24, 22], "spine": [-6, 0], "head": [4, 0, -16]},
		{"arm": [24, 22], "spine": [-6, 0], "head": [4, 0, -26]},
		{"arm": [24, 22], "spine": [-6, 0], "head": [4, 0, -16]},
	]],
}


## Adds the clips to a townsperson's model (call once it's in the tree).
static func add_to(model: CharacterModel) -> void:
	var ap := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var skel := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if ap == null or skel == null or skel.find_bone("hips") < 0 or not ap.has_animation("idle"):
		return
	var skel_path := String(ap.get_animation("idle").track_get_path(0)).get_slice(":", 0)
	var lib := ap.get_animation_library("")
	var hips_y := skel.get_bone_global_rest(skel.find_bone("hips")).origin.y
	var root_rest := skel.get_bone_rest(skel.find_bone("root")).origin
	for clip: String in CLIPS:
		if lib.has_animation(clip):
			continue
		var fps: float = CLIPS[clip][0]
		var drop: float = hips_y * 0.86 if CLIPS[clip][1] else 0.0
		var frames: Array = CLIPS[clip][2]
		var a := Animation.new()
		a.length = frames.size() / fps
		a.loop_mode = Animation.LOOP_LINEAR
		var tracks := {}
		for b: String in BONES:
			var t := a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(t, NodePath("%s:%s" % [skel_path, b]))
			a.track_set_interpolation_type(t, Animation.INTERPOLATION_NEAREST)
			tracks[b] = t
		var tp := a.add_track(Animation.TYPE_POSITION_3D)
		a.track_set_path(tp, NodePath("%s:root" % skel_path))
		a.track_set_interpolation_type(tp, Animation.INTERPOLATION_NEAREST)
		var ts := a.add_track(Animation.TYPE_SCALE_3D)
		a.track_set_path(ts, NodePath("%s:root" % skel_path))
		for i in frames.size():
			var pose: Dictionary = frames[i]
			var time := i / fps
			for b: String in BONES:
				a.track_insert_key(tracks[b], time, bone_rot(clip, pose, b))
			a.track_insert_key(tp, time, root_rest + Vector3(0, -drop, 0))
			a.track_insert_key(ts, time, Vector3.ONE)
		lib.add_animation(clip, a)


## The rotation a pose gives one bone (also used to aim held props).
static func bone_rot(clip: String, pose: Dictionary, b: String) -> Quaternion:
	var part := b.get_slice("_", 0)
	var v: Array = pose.get(b, pose.get(part, [0, 0]))
	if part in ["leg", "foot"] and CLIPS[clip][1] and not (pose.has(b) or pose.has(part)):
		v = SIT_LEGS[part]
	var right := b.ends_with("_R")
	var spread: float = v[1] * (-1.0 if right else 1.0)
	if part == "leg":
		spread = -spread   # legs hang down from the hip: same sign, opposite way
	var twist: float = v[2] if v.size() > 2 else 0.0
	return Quaternion(Vector3(0, 0, 1), deg_to_rad(spread)) * Quaternion(Vector3(0, 1, 0), deg_to_rad(twist)) \
		* Quaternion(Vector3(1, 0, 0), deg_to_rad(v[0]))
