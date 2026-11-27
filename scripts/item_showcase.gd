class_name ItemShowcase
extends Control
## Pops up a close-up of an item you just picked up: a copy of its 3D model,
## stood upright and slowly turning, in a little framed window above the
## dialogue box. game.gd shows it during the item's pickup lines.

const SIZE := Vector2i(120, 120)

var _vp: SubViewport
var _pivot: Node3D
var _t := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = Vector2((480 - SIZE.x - 8) / 2.0, 52)
	size = Vector2(SIZE) + Vector2(8, 8)
	var frame := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.03, 0.06, 0.82)
	sb.border_color = Color(0.95, 0.85, 0.6)
	sb.set_border_width_all(1)
	frame.add_theme_stylebox_override("panel", sb)
	frame.size = size
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	var pc := SubViewportContainer.new()
	pc.position = Vector2(4, 4)
	pc.size = Vector2(SIZE)
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pc)
	_vp = SubViewport.new()
	_vp.size = SIZE
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	pc.add_child(_vp)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.position = Vector3(0, 0, 1.0)
	_vp.add_child(cam)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(deg_to_rad(-30), deg_to_rad(25), 0)
	key.light_energy = 1.1
	_vp.add_child(key)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.5, 0.6)
	_vp.add_child(env)
	_pivot = Node3D.new()
	_vp.add_child(_pivot)
	hide()


## Show a copy of `model` (a node from the world), sized to fill the window.
## `upright` is the rotation that stands it up facing the camera.
func show_item(model: Node3D, upright := Vector3.ZERO) -> void:
	for c in _pivot.get_children():
		_pivot.remove_child(c)
		c.queue_free()
	_pivot.rotation = Vector3.ZERO
	var copy: Node3D = model.duplicate()
	copy.transform = Transform3D.IDENTITY
	copy.rotation = upright
	_pivot.add_child(copy)
	# centre it and scale it to fit
	var box := _bounds(_pivot)
	var longest: float = max(box.size.x, box.size.y, box.size.z, 0.001)
	var s := 0.36 / longest
	copy.scale = Vector3.ONE * s
	copy.position = -box.get_center() * s
	_t = 0.0
	show()


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	# rock side to side so the front stays mostly in view; stepped at 12 fps
	var step := floorf(_t * 12.0) / 12.0
	_pivot.rotation.y = sin(step * 1.6) * deg_to_rad(40)
	_pivot.rotation.x = deg_to_rad(8)


func _bounds(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var b := n.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out
