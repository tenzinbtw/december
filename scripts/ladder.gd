class_name Ladder
extends RefCounted
## A ladder Joshpyn can climb: where its foot is, which way is out of the wall,
## and how high it goes. Areas make these from the empties named ladder_h<cm>_<n>
## in their .glb (the empty sits at the foot on the wall face, its +X pointing
## out of the wall). Player.gd does the climbing.

var foot: Vector3      # bottom of the ladder, on the wall face
var out: Vector3       # flat unit vector, out of the wall
var side: Vector3      # flat unit vector along the wall
var top: float         # height of the roof / platform it leads to


func _init(foot_: Vector3, out_: Vector3, top_: float) -> void:
	foot = foot_
	out = Vector3(out_.x, 0, out_.z).normalized()
	side = out.cross(Vector3.UP)
	top = top_


## From an empty in an imported .glb: "ladder_h1050_3" = 10.5 m tall.
static func from_marker(n: Node3D) -> Ladder:
	var h := float(n.name.get_slice("_", 1).trim_prefix("h")) / 100.0
	return Ladder.new(n.global_position, n.global_basis.x, n.global_position.y + h)


## Where Joshpyn hangs on it (just out from the rungs) at height y.
func hold_point(y: float) -> Vector3:
	return foot + out * 0.5 + Vector3(0, y - foot.y, 0)
