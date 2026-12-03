class_name SpinBall
extends Node3D
## Joshpyn curled up into a rolling ball of quills (Shift, see Player). Built
## entirely in code so every scene's Player gets it with no re-export:
##   - a lowpoly core ball in his quill brown, with a pixel quill pattern
##   - a coat of short spikes (brown with cream tips, like his quill texture)
##   - two see-through "ghost" copies of the spikes, a fraction of a turn
##     behind, which smear the spin like motion blur
##   - a band of pale speed streaks wrapping round the ball, whirling faster
##     than the ball itself (the classic spinning-ball blur, drawn our way)
##   - little dust puffs kicked up behind him on the ground
## The CharacterModel hides the normal body while this shows.

const RADIUS := 0.27          # metres; he stands ~1.1 m, a curled-up ball is about half that
const SPIKES := 58
const SPIKE_LEN := 0.085
## His colours (from hedgehog_quill.png / fur_head.png).
const QUILL := Color8(91, 64, 46)
const QUILL_DARK := Color8(52, 36, 27)
const QUILL_TIP := Color8(206, 196, 178)
const STREAK := Color8(236, 226, 205)

var _spin := Node3D.new()      # rolls about X; holds the core + spikes
var _ghosts: Array[Node3D] = []
var _whirl := MeshInstance3D.new()
var _dust: CPUParticles3D
var _angle := 0.0
var _whirl_angle := 0.0
var _show_t := 0.0

static var _spike_mesh: ArrayMesh
static var _core_mat: ShaderMaterial
static var _spike_mat: ShaderMaterial
static var _ghost_mat: StandardMaterial3D
static var _whirl_mat: StandardMaterial3D
static var _whirl_mesh: ArrayMesh


func _ready() -> void:
	name = "SpinBall"
	_build_shared()
	position = Vector3(0, RADIUS + 0.02, 0)
	add_child(_spin)
	var core := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = RADIUS
	sphere.height = RADIUS * 2.0
	sphere.radial_segments = 10
	sphere.rings = 6
	core.mesh = sphere
	core.material_override = _core_mat
	_spin.add_child(core)
	var spikes := MeshInstance3D.new()
	spikes.mesh = _spike_mesh
	spikes.material_override = _spike_mat
	_spin.add_child(spikes)
	# motion-blur ghosts: same spikes, see-through, trailing the real ones
	for i in 2:
		var g := Node3D.new()
		var gm := MeshInstance3D.new()
		gm.mesh = _spike_mesh
		gm.material_override = _ghost_mat
		gm.scale = Vector3.ONE * (1.0 + 0.04 * (i + 1))
		gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.add_child(gm)
		add_child(g)
		_ghosts.append(g)
	_whirl.mesh = _whirl_mesh
	_whirl.material_override = _whirl_mat
	_whirl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_whirl)
	_dust = _make_dust()
	add_child(_dust)
	visible = false


## Pop in (a quick squash from small to full size).
func show_ball() -> void:
	visible = true
	_show_t = 0.0
	scale = Vector3.ONE * 0.6


func hide_ball() -> void:
	visible = false
	_dust.emitting = false


## Call every frame while curled: `speed` m/s along the ground, `top` = his
## full spin speed (for how strong the blur is), `grounded` for the dust.
func roll(delta: float, speed: float, top: float, grounded: bool) -> void:
	_show_t += delta
	scale = Vector3.ONE * minf(1.0, 0.6 + _show_t * 5.0)
	var f := clampf(speed / maxf(top, 0.01), 0.0, 1.0)
	# the ball turns at the real rolling rate, but drawn in 30 fps steps so it
	# stays chunky; past a point the eye can't follow it anyway, so cap it and
	# let the ghosts and streaks sell the rest
	var w := minf(speed / RADIUS, 26.0) + 9.0   # a curled-up ball always churns a bit
	_angle = fmod(_angle + w * delta, TAU)
	_whirl_angle = fmod(_whirl_angle + (14.0 + 30.0 * f) * delta, TAU)
	var step := TAU / 20.0
	var a := floorf(_angle / step) * step
	_spin.rotation.x = a
	for i in _ghosts.size():
		_ghosts[i].rotation.x = a - step * 0.5 * (i + 1)
		_ghosts[i].visible = f > 0.25 + 0.25 * i
	_whirl.rotation.x = floorf(_whirl_angle / step) * step
	_whirl.visible = f > 0.15
	_whirl.scale = Vector3(1.0, 1.0 + 0.08 * f, 1.0 + 0.08 * f)
	_dust.emitting = grounded and speed > 2.5


# ------------------------------------------------------------ building

func _build_shared() -> void:
	if _spike_mesh:
		return
	_core_mat = _ps1_mat(_quill_texture())
	_spike_mat = _ps1_mat(_spike_texture())
	_spike_mesh = _make_spikes()
	_ghost_mat = StandardMaterial3D.new()
	_ghost_mat.albedo_color = Color(QUILL.r, QUILL.g, QUILL.b, 0.38)
	_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_ghost_mat.albedo_texture = _spike_texture()
	_whirl_mat = StandardMaterial3D.new()
	_whirl_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_whirl_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_whirl_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_whirl_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_whirl_mat.albedo_texture = _streak_texture()
	_whirl_mat.no_depth_test = false
	_whirl_mesh = _make_whirl()


## A PS1 shader material (nearest texels + vertex snap) like the rest of him.
func _ps1_mat(tex: Texture2D) -> ShaderMaterial:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	return PS1Materials.to_ps1(m)


## Banded quills curling round the ball: brown with darker swirl stripes and
## a few cream flecks (the tips poking through).
static func _quill_texture() -> Texture2D:
	var img := Image.create(32, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 32:
			var band := (x + y * 2) % 8
			var c := QUILL
			if band < 2:
				c = QUILL_DARK
			elif band == 5 and (x * 7 + y * 3) % 5 == 0:
				c = QUILL_TIP
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


## Spike strip: V = 0 at the tip (cream), dark band, then brown to the root.
static func _spike_texture() -> Texture2D:
	var img := Image.create(4, 8, false, Image.FORMAT_RGBA8)
	for y in 8:
		var c := QUILL
		if y < 2:
			c = QUILL_TIP
		elif y < 3:
			c = QUILL_DARK
		for x in 4:
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


## Pale streaks with ragged, dithered ends: wraps round the ball (U goes round).
static func _streak_texture() -> Texture2D:
	var w := 64
	var h := 8
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var bayer := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
	# three streaks round the circumference, each fading out toward its tail
	var heads := [0, 21, 42]
	var lens := [17, 13, 15]
	var rows := [[0, 1, 2], [3, 4, 5], [5, 6, 7]]
	for s in 3:
		for x in lens[s]:
			var fade: float = 1.0 - float(x) / lens[s]
			for y: int in rows[s]:
				var px: int = (heads[s] - x + w) % w
				if fade * 1.1 > (bayer[(y % 4) * 4 + (px % 4)] + 0.5) / 16.0:
					img.set_pixel(px, y, Color(STREAK.r, STREAK.g, STREAK.b, 1.0 if fade > 0.5 else 0.7))
	return ImageTexture.create_from_image(img)


## Short four-sided cones spread evenly over the ball (Fibonacci sphere),
## swept back against the spin so they read as a swirl of quills, not a sea mine.
static func _make_spikes() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var golden := PI * (3.0 - sqrt(5.0))
	for i in SPIKES:
		var y := 1.0 - (i + 0.5) / SPIKES * 2.0
		var r := sqrt(1.0 - y * y)
		var th := golden * i
		var n := Vector3(cos(th) * r, y, sin(th) * r).normalized()
		# sweep each quill back against the way the surface moves when rolling
		# about X, so the whole coat swirls (near the sides it just sticks out)
		var along := Vector3.RIGHT.cross(n)
		var lean := (n * 0.55 - along * 0.85).normalized()
		var base_c := n * (RADIUS * 0.88)
		var tip := base_c + lean * (SPIKE_LEN + RADIUS * 0.12)
		var t1 := n.cross(Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT).normalized()
		var t2 := n.cross(t1).normalized()
		var bw := 0.06
		var corners := [base_c + t1 * bw, base_c + t2 * bw, base_c - t1 * bw, base_c - t2 * bw]
		for k in 4:
			var a: Vector3 = corners[k]
			var b: Vector3 = corners[(k + 1) % 4]
			# Godot's front faces wind clockwise: flip so each face looks outward
			if (a - tip).cross(b - tip).dot(n) > 0.0:
				var sw := a
				a = b
				b = sw
			var fn := (b - a).cross(tip - a).normalized()
			if fn.dot(n) < 0.0:
				fn = -fn
			st.set_normal(fn)
			st.set_uv(Vector2(0.5, 0.0))
			st.add_vertex(tip)
			st.set_normal(fn)
			st.set_uv(Vector2(0.0, 1.0))
			st.add_vertex(a)
			st.set_normal(fn)
			st.set_uv(Vector2(1.0, 1.0))
			st.add_vertex(b)
	return st.commit()


## A band round the X axis (the roll axis), a bit wider than the ball, that
## carries the streak texture. Seen from behind or the side it reads as a blur.
static func _make_whirl() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 20
	var r := RADIUS + SPIKE_LEN + 0.05
	var half := 0.24
	for i in seg:
		var a0 := TAU * i / seg
		var a1 := TAU * (i + 1) / seg
		var p0 := Vector3(0, cos(a0), sin(a0)) * r
		var p1 := Vector3(0, cos(a1), sin(a1)) * r
		var u0 := float(i) / seg
		var u1 := float(i + 1) / seg
		var quad := [[p0 + Vector3(-half, 0, 0), Vector2(u0, 0)], [p1 + Vector3(-half, 0, 0), Vector2(u1, 0)],
				[p1 + Vector3(half, 0, 0), Vector2(u1, 1)], [p0 + Vector3(half, 0, 0), Vector2(u0, 1)]]
		for idx in [0, 1, 2, 0, 2, 3]:
			st.set_uv(quad[idx][1])
			st.add_vertex(quad[idx][0])
	return st.commit()


func _make_dust() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = 18
	p.lifetime = 0.45
	p.local_coords = false
	p.position = Vector3(0, -RADIUS + 0.04, -0.15)
	p.direction = Vector3(0, 0.6, -1)
	p.spread = 35.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.4
	p.gravity = Vector3(0, -1.5, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.0
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0.2))
	p.scale_amount_curve = curve
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(0.82, 0.76, 0.64, 0.75)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	q.material = m
	p.mesh = q
	return p
