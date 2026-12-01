class_name GoldShell
extends RefCounted
## The gold sea shell: a little lowpoly scallop made in code (flat-shaded,
## ridged fan, two "ears" at the hinge), with a warm gold PS1 material.
## Used by the hopping shell on the beach, the shell game and the goldfish's eel.

const GOLD := Color(1.0, 0.76, 0.22)
## The Beach Kid's pink shell (her prize for digging the moat): same shape, no glow.
const PINK := Color(1.0, 0.62, 0.72)


static func make(scale := 1.0, colour := GOLD) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "GoldShell" if colour == GOLD else "Shell"
	mi.mesh = _mesh(scale)
	var m := ShaderMaterial.new()
	m.shader = PS1Materials.CUTOUT   # two-sided, so winding never hides a facet
	m.set_shader_parameter("albedo_color", colour)
	if colour == GOLD:
		m.set_shader_parameter("emission_color", Color(1.0, 0.7, 0.2))
		m.set_shader_parameter("emission_energy", 0.35)
	mi.material_override = m
	return mi


## Fan opening toward -Z, hinge at +Z, flat underside at y = 0.
static func _mesh(k: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)   # flat shaded facets
	var hinge := Vector3(0, 0.012, 0.05) * k
	var top := Vector3(0, 0.05, -0.01) * k   # the dome's high point
	var n := 12
	var rim: Array[Vector3] = []
	for i in n + 1:
		var a := deg_to_rad(lerpf(-72.0, 72.0, float(i) / n))
		var r := 0.11 if i % 2 == 0 else 0.102   # scalloped edge
		var y := 0.006 if i % 2 == 0 else 0.0
		rim.append(Vector3(sin(a) * r, y, 0.05 - cos(a) * r) * k)
	# ridges: each rim point joins a mid ring that rises to the dome
	var mid: Array[Vector3] = []
	for i in n + 1:
		var p := hinge.lerp(rim[i], 0.55)
		p.y = (0.042 if i % 2 == 0 else 0.032) * k
		mid.append(p)
	for i in n:
		_tri(st, mid[i], rim[i], rim[i + 1])
		_tri(st, mid[i], rim[i + 1], mid[i + 1])
		_tri(st, top, mid[i], mid[i + 1])
	_tri(st, hinge, top, mid[0])
	_tri(st, hinge, mid[n], top)
	# flat underside
	for i in n:
		_tri(st, hinge * Vector3(1, 0, 1), rim[i + 1] * Vector3(1, 0, 1), rim[i] * Vector3(1, 0, 1))
	# the two little "ears" at the hinge
	for s in [-1.0, 1.0]:
		var a := Vector3(0.0, 0.0, 0.05) * k
		var b := Vector3(0.045 * s, 0.0, 0.035) * k
		var c := Vector3(0.04 * s, 0.0, 0.07) * k
		var d := Vector3(0.0, 0.016, 0.06) * k
		if s > 0:
			_tri(st, a, c, b)
			_tri(st, d, b, c)
			_tri(st, d, c, a)
		else:
			_tri(st, a, b, c)
			_tri(st, d, c, b)
			_tri(st, d, a, c)
	st.generate_normals()
	return st.commit()


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	# wound so the face points up / outward (the material is two-sided anyway)
	if (b - a).cross(c - a).y < 0.0:
		var t := b
		b = c
		c = t
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)
