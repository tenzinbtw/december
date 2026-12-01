class_name StorkBeak
extends Node3D
## The stork's beak, opened round the jawbreaker (v.0039, Tenzin: "make the
## stork open his beak and hold the jawbreaker").
##
## His beak is baked into his Body mesh as one closed cone, so this cuts it out
## (every triangle joined to the tip of the beak) and puts two halves back in
## its place on the head bone: the top half where the beak was, the bottom half
## on a hinge at the base, with the jawbreaker held between them. The halves
## take their colours from the beak's own spots on the texture atlas, so they
## match the rest of him.
##
##   var beak := StorkBeak.fit(stork.model, jawbreaker)   # once
##   await beak.open()                                    # snaps open in 3 steps
##
## TUNING: the constants below.

## How far the bottom half drops open, and how far the top half tips up (degrees).
const OPEN_DEG := 30.0
const LIFT_DEG := 6.0
## Opening frames (stepped, like the rest of the animation).
const STEPS := 3
const STEP_TIME := 1.0 / 12.0
## The bottom half is a little shorter than the top, like a real stork's.
const LOWER_LENGTH := 0.9

var _upper: Node3D
var _lower: Node3D
var _candy: Node3D
var _hold_dir := Vector3.FORWARD   # beak axis, in bind space
var _side := Vector3.RIGHT
var _base := Vector3.ZERO
var _candy_r := 0.06
var _open := 0.0


## Cuts the beak out of the model's Body mesh and fits the two halves (closed).
## `candy` (the jawbreaker, radius `candy_r`) is moved in between them, hidden
## until open() is called. Returns null if the model has no beak to cut.
static func fit(model: Node, candy: Node3D, candy_r := 0.06) -> StorkBeak:
	var skel := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null:
		return null
	var existing := skel.find_child("StorkBeak", true, false) as StorkBeak
	if existing:
		existing._hold(candy, candy_r)
		return existing
	var body := skel.get_node_or_null("Body") as MeshInstance3D
	var head := skel.find_bone("head")
	if body == null or head < 0 or not body.mesh is ArrayMesh:
		return null
	var beak := StorkBeak.new()
	beak.name = "StorkBeak"
	if not beak._build(body, skel.get_bone_global_rest(head)):
		beak.free()
		return null
	var att := BoneAttachment3D.new()
	att.name = "BeakBone"
	att.bone_name = "head"
	skel.add_child(att)
	att.add_child(beak)
	beak._hold(candy, candy_r)
	beak._pose(0.0)
	return beak


## Open up (stepped). The jawbreaker shows as soon as there's room for it.
func open() -> void:
	if _candy:
		_candy.show()
	for i in range(1, STEPS + 1):
		if not is_inside_tree():
			return
		_pose(float(i) / STEPS)
		await get_tree().create_timer(STEP_TIME, false).timeout


## Straight to open, no animation (coming back to the beach later).
func set_open() -> void:
	if _candy:
		_candy.show()
	_pose(1.0)


func _hold(candy: Node3D, r: float) -> void:
	_candy = candy
	_candy_r = r
	if candy == null:
		return
	candy.top_level = false
	if candy.get_parent():
		candy.get_parent().remove_child(candy)
	add_child(candy)
	candy.visible = _open > 0.0
	_pose(_open)


## 0 = closed, 1 = fully open.
func _pose(k: float) -> void:
	_open = k
	var lift := deg_to_rad(LIFT_DEG) * k
	var drop := deg_to_rad(OPEN_DEG) * k
	_upper.transform = _hinge(-lift)
	_lower.transform = _hinge(drop)
	if _candy:
		# halfway between the two halves, as far down the beak as it takes for
		# the ball to touch both
		var half := maxf((lift + drop) * 0.5, 0.05)
		var d := _candy_r / sin(half)
		var mid := (drop - lift) * 0.5
		_candy.position = _base + _hold_dir.rotated(_side, mid) * d


## Rotation about the hinge line (across the base of the beak).
func _hinge(angle: float) -> Transform3D:
	var b := Basis(_side, angle)
	return Transform3D(b, _base - b * _base)


func _build(body: MeshInstance3D, head_rest: Transform3D) -> bool:
	var mesh := body.mesh as ArrayMesh
	var arrays := mesh.surface_get_arrays(0)
	var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if pos.is_empty() or idx.is_empty():
		return false
	# 1. the beak = every triangle joined (by shared corners) to the vertex
	#    furthest in front of him (the tip)
	var tip_i := 0
	for i in pos.size():
		if pos[i].z > pos[tip_i].z:
			tip_i = i
	var by_corner := {}   # snapped position -> triangle numbers
	var tris := idx.size() / 3
	for t in tris:
		for c in 3:
			var key := Vector3i((pos[idx[t * 3 + c]] * 10000.0).round())
			if not by_corner.has(key):
				by_corner[key] = []
			by_corner[key].append(t)
	var in_beak := {}
	var todo: Array = by_corner[Vector3i((pos[tip_i] * 10000.0).round())].duplicate()
	while not todo.is_empty():
		var t: int = todo.pop_back()
		if in_beak.has(t):
			continue
		in_beak[t] = true
		for c in 3:
			for u: int in by_corner[Vector3i((pos[idx[t * 3 + c]] * 10000.0).round())]:
				if not in_beak.has(u):
					todo.append(u)
	if in_beak.size() < 4 or in_beak.size() > 200:
		return false   # not a beak (or it's joined to the whole head)
	# 2. its shape: base ring, tip ring, sizes, and the colours on its top,
	#    underside and tip
	var verts := {}
	var zmin := INF
	var zmax := -INF
	for t: int in in_beak:
		for c in 3:
			var v := idx[t * 3 + c]
			verts[v] = true
			zmin = minf(zmin, pos[v].z)
			zmax = maxf(zmax, pos[v].z)
	var len_z := zmax - zmin
	var base_pts: Array[Vector3] = []
	var tip_pts: Array[Vector3] = []
	for v: int in verts:
		if pos[v].z < zmin + len_z * 0.08:
			base_pts.append(pos[v])
		elif pos[v].z > zmax - len_z * 0.08:
			tip_pts.append(pos[v])
	var base := _centre(base_pts)
	var tip := _centre(tip_pts)
	var axis := (tip - base).normalized()
	var side := Vector3.UP.cross(axis).normalized()
	var up := axis.cross(side).normalized()
	var base_r := _radii(base_pts, base, side, up)
	var tip_r := _radii(tip_pts, tip, side, up)
	var top_uv := Vector2.ZERO
	var under_uv := Vector2.ZERO
	var tip_uv := Vector2.ZERO
	var best_up := -INF
	var best_down := INF
	var best_tip := -INF
	for t: int in in_beak:
		var cp := (pos[idx[t * 3]] + pos[idx[t * 3 + 1]] + pos[idx[t * 3 + 2]]) / 3.0
		var cu := (uvs[idx[t * 3]] + uvs[idx[t * 3 + 1]] + uvs[idx[t * 3 + 2]]) / 3.0
		var h := (cp - base).dot(up)
		var along := (cp - base).dot(axis)
		if along < (tip - base).length() * 0.75:
			if h > best_up:
				best_up = h
				top_uv = cu
			if h < best_down:
				best_down = h
				under_uv = cu
		if along > best_tip:
			best_tip = along
			tip_uv = cu
	# 3. take it out of the body
	var keep := PackedInt32Array()
	for t in tris:
		if not in_beak.has(t):
			keep.append_array([idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]])
	arrays[Mesh.ARRAY_INDEX] = keep
	var overrides: Array[Material] = []
	for s in body.get_surface_override_material_count():
		overrides.append(body.get_surface_override_material(s))
	var new_mesh := ArrayMesh.new()
	var flags := mesh.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
	new_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	new_mesh.surface_set_material(0, mesh.surface_get_material(0))
	for s in mesh.get_surface_count():
		if s > 0:
			new_mesh.add_surface_from_arrays(mesh.surface_get_primitive_type(s), mesh.surface_get_arrays(s), [], {}, mesh.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			new_mesh.surface_set_material(s, mesh.surface_get_material(s))
	body.mesh = new_mesh
	for s in overrides.size():
		body.set_surface_override_material(s, overrides[s])
	var mat: Material = overrides[0] if overrides.size() and overrides[0] else mesh.surface_get_material(0)
	# 4. the two halves, in bind space under a node that undoes the head's rest
	#    pose (the BoneAttachment3D above us follows the head bone)
	transform = head_rest.affine_inverse()
	_base = base
	_hold_dir = axis
	_side = side
	var length := (tip - base).length()
	_upper = _half(1.0, base, axis * length, side, up, base_r, tip_r, top_uv, tip_uv, under_uv, mat)
	_lower = _half(-1.0, base, axis * length * LOWER_LENGTH, side, up, base_r,
		base_r.lerp(tip_r, LOWER_LENGTH), under_uv, tip_uv, under_uv, mat)
	_upper.name = "Upper"
	_lower.name = "Lower"
	add_child(_upper)
	add_child(_lower)
	return true


static func _centre(pts: Array[Vector3]) -> Vector3:
	var c := Vector3.ZERO
	for p in pts:
		c += p
	return c / maxf(1.0, pts.size())


## Half-width (x) and half-height (y) of a ring of points round `c`.
static func _radii(pts: Array[Vector3], c: Vector3, side: Vector3, up: Vector3) -> Vector2:
	var r := Vector2(0.01, 0.01)
	for p in pts:
		r.x = maxf(r.x, absf((p - c).dot(side)))
		r.y = maxf(r.y, absf((p - c).dot(up)))
	return r


## One half of the beak: a half cone (5 points round, flat where it was cut),
## closed at both ends. s = 1 the top half, -1 the bottom half. Each face gets
## one flat colour from the atlas (outside, tip, and the flat inside).
static func _half(s: float, base: Vector3, along: Vector3, side: Vector3, up: Vector3,
		br: Vector2, tr: Vector2, out_uv: Vector2, tip_uv: Vector2, in_uv: Vector2, mat: Material) -> MeshInstance3D:
	const N := 4
	var b: Array[Vector3] = []
	var t: Array[Vector3] = []
	for k in N + 1:
		var a := PI * k / N
		b.append(base + side * cos(a) * br.x + up * s * sin(a) * br.y)
		t.append(base + along + side * cos(a) * tr.x + up * s * sin(a) * tr.y)
	var inside := base + along * 0.5 + up * s * (br.y + tr.y) * 0.2
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tri := func(p0: Vector3, p1: Vector3, p2: Vector3, uv: Vector2) -> void:
		var n := (p1 - p0).cross(p2 - p0)
		if n.dot((p0 + p1 + p2) / 3.0 - inside) < 0.0:
			var tmp := p1
			p1 = p2
			p2 = tmp
			n = -n
		# Godot's front faces wind clockwise
		for p: Vector3 in [p0, p2, p1]:
			st.set_normal(n.normalized())
			st.set_uv(uv)
			st.add_vertex(p)
	for k in N:
		tri.call(b[k], b[k + 1], t[k + 1], out_uv)
		tri.call(b[k], t[k + 1], t[k], out_uv)
	# the flat cut face (inside of the mouth)
	tri.call(b[0], b[N], t[N], in_uv)
	tri.call(b[0], t[N], t[0], in_uv)
	# end caps
	var bc := base
	var tc := base + along
	for k in N:
		tri.call(bc, b[k], b[k + 1], in_uv)
		tri.call(tc, t[k], t[k + 1], tip_uv)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi
