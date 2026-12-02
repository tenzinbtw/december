class_name StockpileGuns
extends RefCounted
## The militia's gun stockpile, made to read as guns (Tenzin, 2026-12-02): AK-style
## rifles with curved magazines, Makarov-style pistols, drum-magazine sub-machine guns
## and pump shotguns. Lowpoly boxes in flat colours, built here once per kind and
## drawn with one MultiMesh per kind. Replaces the flat textured rifle cards that
## were baked into the .glb (deco_rifle, hidden): same two A-frame racks and the heap
## on the tarp, plus a table of pistols.
##
## Local gun axes: +Z = muzzle, +Y = the top of the gun, origin = the receiver.

## Each part: [size (w, h, length), centre (along, up), tilt degrees (muzzle up), colour key]
const KINDS := {
	"ak": {"butt": 0.44, "parts": [
		[Vector3(0.04, 0.065, 0.22), Vector2(-0.33, -0.03), -12, "wood"],
		[Vector3(0.046, 0.07, 0.3), Vector2(-0.06, 0.0), 0, "metal"],
		[Vector3(0.034, 0.09, 0.04), Vector2(-0.13, -0.07), 18, "metal"],
		[Vector3(0.034, 0.1, 0.06), Vector2(0.02, -0.085), -12, "mag"],
		[Vector3(0.034, 0.09, 0.06), Vector2(0.05, -0.16), -32, "mag"],
		[Vector3(0.048, 0.05, 0.17), Vector2(0.17, -0.01), 0, "wood"],
		[Vector3(0.026, 0.026, 0.16), Vector2(0.17, 0.035), 0, "metal"],
		[Vector3(0.02, 0.02, 0.22), Vector2(0.34, 0.005), 0, "metal"],
		[Vector3(0.014, 0.045, 0.014), Vector2(0.41, 0.03), 0, "metal"],
		[Vector3(0.028, 0.028, 0.045), Vector2(0.46, 0.005), 0, "metal"],
	]},
	"pistol": {"butt": 0.08, "parts": [
		[Vector3(0.03, 0.036, 0.17), Vector2(0.0, 0.03), 0, "metal"],
		[Vector3(0.028, 0.1, 0.05), Vector2(-0.05, -0.03), 14, "metal"],
		[Vector3(0.034, 0.06, 0.036), Vector2(-0.055, -0.035), 14, "grip"],
		[Vector3(0.012, 0.03, 0.05), Vector2(0.0, -0.012), 0, "metal"],
	]},
	"smg": {"butt": 0.43, "parts": [
		[Vector3(0.04, 0.075, 0.26), Vector2(-0.3, -0.025), -8, "wood"],
		[Vector3(0.05, 0.07, 0.28), Vector2(-0.02, 0.0), 0, "metal"],
		[Vector3(0.056, 0.056, 0.22), Vector2(0.22, 0.0), 0, "dark"],
		[Vector3(0.02, 0.02, 0.07), Vector2(0.36, 0.0), 0, "metal"],
		[Vector3(0.06, 0.15, 0.15), Vector2(-0.01, -0.11), 0, "mag"],
	]},
	"shotgun": {"butt": 0.55, "parts": [
		[Vector3(0.04, 0.08, 0.3), Vector2(-0.4, -0.03), -10, "wood"],
		[Vector3(0.045, 0.065, 0.2), Vector2(-0.15, 0.0), 0, "metal"],
		[Vector3(0.03, 0.03, 0.62), Vector2(0.25, 0.02), 0, "metal"],
		[Vector3(0.026, 0.026, 0.46), Vector2(0.18, -0.015), 0, "metal"],
		[Vector3(0.048, 0.048, 0.15), Vector2(0.12, -0.015), 0, "wood"],
	]},
}
const COLOURS := {"wood": "#8a4a24", "metal": "#2a2a2c", "mag": "#3a3632", "grip": "#5a3020", "dark": "#1e1e20"}


## A gun kind as one mesh, one surface per colour.
static func mesh_for(kind: String) -> ArrayMesh:
	var by_col := {}
	for p: Array in KINDS[kind].parts:
		var bm := BoxMesh.new()
		bm.size = p[0]
		var c: Vector2 = p[1]
		var xf := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-float(p[2]))), Vector3(0, c.y, c.x))
		if not by_col.has(p[3]):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			by_col[p[3]] = st
		(by_col[p[3]] as SurfaceTool).append_from(bm, 0, xf)
	var mesh := ArrayMesh.new()
	for col: String in by_col:
		(by_col[col] as SurfaceTool).commit(mesh)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(COLOURS[col])
		mesh.surface_set_material(mesh.get_surface_count() - 1, PS1Materials.to_ps1(m))
	return mesh


## A gun standing on its butt at `foot`, leaning so its muzzle end touches `rest`,
## its top facing `out`.
static func leaning(kind: String, foot: Vector3, rest: Vector3, out: Vector3) -> Transform3D:
	var z := (rest - foot).normalized()
	var y := (out - z * out.dot(z)).normalized()
	return Transform3D(Basis(y.cross(z), y, z), foot + z * float(KINDS[kind].butt))


## A gun lying on its side on a surface at height y, pointing along yaw.
static func lying(at: Vector3, yaw: float, roll := PI / 2) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, roll), at + Vector3(0, 0.026, 0))


static func spawn(game: Node3D, city: Node3D) -> void:
	var rifles := city.find_child("deco_rifle", true, false) as Node3D
	if rifles:
		rifles.hide()
	var placed := {"ak": [], "pistol": [], "smg": [], "shotgun": []}
	# the two A-frame racks (rails 1.08 m up at z -34 and -37.5), nine guns a side
	var cycle := ["ak", "ak", "shotgun", "ak", "smg", "ak", "ak", "shotgun", "ak"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for rz: float in [-34.0, -37.5]:
		for side in [-1, 1]:
			for k in 9:
				var kind: String = cycle[(k + (3 if side > 0 else 0)) % cycle.size()]
				var x := 81.4 + k * 0.48 + rng.randf_range(-0.04, 0.04)
				var foot := Vector3(x, 0.0, rz + side * 0.36)
				var rest := Vector3(x + rng.randf_range(-0.05, 0.05), 1.06, rz + side * 0.04)
				placed[kind].append(leaning(kind, foot, rest, Vector3(0, 0, side)))
	# the heap on the tarp (x 82.7..85.3, z -40.55..-38.65), two layers
	for k in 12:
		var kind: String = ["ak", "ak", "shotgun", "ak", "smg", "ak"][k % 6]
		var at := Vector3(rng.randf_range(83.1, 84.9), 0.02 + (k / 6) * 0.06, rng.randf_range(-40.25, -38.95))
		placed[kind].append(lying(at, rng.randf_range(0, TAU)))
	# a plank table of pistols and a couple of sub-machine guns
	var table := Node3D.new()
	table.name = "PistolTable"
	game.add_child(table)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("#6b4e33")
	var t := Vector3(86.5, 0, -40.0)
	GreenDistrictLife._box(table, Vector3(1.3, 0.06, 0.62), t + Vector3(0, 0.74, 0), wood, 0.0, true)
	for dx in [-0.58, 0.58]:
		for dz in [-0.25, 0.25]:
			GreenDistrictLife._box(table, Vector3(0.07, 0.72, 0.07), t + Vector3(dx, 0.36, dz), wood)
	PS1Materials.apply(table)
	for k in 6:
		placed["pistol"].append(lying(t + Vector3(-0.5 + k * 0.17, 0.77, -0.12 + (k % 2) * 0.08), PI / 2 + rng.randf_range(-0.25, 0.25)))
	for k in 2:
		placed["smg"].append(lying(t + Vector3(-0.25 + k * 0.55, 0.77, 0.17), PI / 2 + rng.randf_range(-0.2, 0.2)))
	var holder := Node3D.new()
	holder.name = "StockpileGuns"
	game.add_child(holder)
	for kind: String in placed:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh_for(kind)
		mm.instance_count = placed[kind].size()
		for i in placed[kind].size():
			mm.set_instance_transform(i, placed[kind][i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = kind
		mmi.multimesh = mm
		holder.add_child(mmi)
