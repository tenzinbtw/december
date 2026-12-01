class_name FishingLine
extends Node3D
## A fishing line from a rod tip out to a float bobbing on the sea. The line is a
## few thin segments sagging between the two, rebuilt every frame so it follows
## the rod when the fisherman tugs it. A little ripple ring spreads round the float.

const SEGMENTS := 8
var tip: Node3D            # end of the rod
var float_at: Vector3      # where the float sits on the water (world)
var sag := 0.35            # how far the middle of the line droops (m)
## Joshpyn's line in the fishing minigame (fishing_game.gd) uses these:
var cast_out := true       # false = reeled in: the float hangs just under the rod tip
var in_air := false        # the float is flying out (no bobbing, no ripple)
var dip := 0.0             # how far a bite pulls the float under (m)

var _segs: Array[MeshInstance3D] = []
var _float: MeshInstance3D
var _ripple: MeshInstance3D
var _t := 0.0


func setup(rod_tip: Node3D, water_point: Vector3) -> void:
	tip = rod_tip
	float_at = water_point
	top_level = true
	var line_m := StandardMaterial3D.new()
	line_m.albedo_color = Color(0.92, 0.92, 0.88)
	line_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in SEGMENTS:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.008, 0.008, 1.0)
		mi.mesh = bm
		mi.material_override = line_m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_segs.append(mi)
	# red-and-white float
	_float = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.05
	sm.height = 0.1
	sm.radial_segments = 6
	sm.rings = 3
	_float.mesh = sm
	var img := Image.create(2, 4, false, Image.FORMAT_RGB8)
	for y in 4:
		for x in 2:
			img.set_pixel(x, y, Color(0.92, 0.15, 0.12) if y < 2 else Color(0.97, 0.96, 0.92))
	var fm := StandardMaterial3D.new()
	fm.albedo_texture = ImageTexture.create_from_image(img)
	fm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_float.material_override = fm
	add_child(_float)
	# ripple ring on the water round the float
	_ripple = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.1
	tm.outer_radius = 0.13
	tm.rings = 10
	tm.ring_segments = 3
	_ripple.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(1, 1, 1, 0.7)
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ripple.material_override = rm
	_ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ripple)
	global_transform = Transform3D.IDENTITY
	PS1Materials.apply(_float)


func _process(delta: float) -> void:
	if tip == null or not is_instance_valid(tip):
		return
	_t += delta
	var bob := sin(_t * 2.3) * 0.015
	var f := float_at + Vector3(0, 0.02 + bob - dip, 0)
	if not cast_out:
		f = tip.global_position + Vector3(0, -0.45, 0)
	elif in_air:
		f = float_at
	_float.global_position = f
	_ripple.visible = cast_out and not in_air
	var k := fmod(_t, 1.8) / 1.8
	_ripple.global_position = float_at + Vector3(0, 0.005, 0)
	_ripple.scale = Vector3.ONE * (0.6 + k * 1.6)
	(_ripple.material_override as StandardMaterial3D).albedo_color.a = 0.7 * (1.0 - k)
	var a := tip.global_position
	var prev := a
	for i in SEGMENTS:
		var s := float(i + 1) / SEGMENTS
		var droop := sag if cast_out and not in_air else 0.0
		var p := a.lerp(f, s) + Vector3(0, -droop * 4.0 * s * (1.0 - s), 0)
		var seg := _segs[i]
		var mid := (prev + p) * 0.5
		var d := p - prev
		var len := d.length()
		if len > 0.001:
			seg.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.normalized().y) < 0.99 else Vector3.RIGHT), mid)
			seg.scale = Vector3(1, 1, len)
		prev = p
