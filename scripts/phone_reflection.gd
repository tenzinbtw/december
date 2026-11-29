class_name PhoneReflection
extends Control
## Lone Cove: Joshpyn holds his dead phone up and sees himself in the black
## screen. A phone fills the middle of the screen; its "glass" is a live view
## of Joshpyn's own face (mirrored, dark and bluish, like a reflection), shot
## by a little camera that only sees him (the portrait layer, see
## CharacterModel.set_in_portrait). Driven by cues in scripts/cues.gd:
##   @ phone_screen_up   @ phone_reflection_shows   @ phone_face surprised   @ phone_screen_down

const PHONE := Vector2(100, 178)
const GLASS_INSET := Vector2(6, 14)
const TOP := 6.0

var _phone: Panel
var _glass: TextureRect
var _shine: Control
var _vp: SubViewport
var _cam: Camera3D
var _glow: OmniLight3D
var _model: CharacterModel
var _game: Node3D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_phone = Panel.new()
	_phone.size = PHONE
	_phone.position = Vector2((480 - PHONE.x) / 2.0, 270)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.09, 0.11)
	sb.border_color = Color(0.32, 0.33, 0.38)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.anti_aliasing = false
	_phone.add_theme_stylebox_override("panel", sb)
	_phone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_phone)
	var glass_size := PHONE - GLASS_INSET * 2
	_vp = SubViewport.new()
	_vp.size = Vector2i(glass_size)
	_vp.msaa_3d = Viewport.MSAA_DISABLED
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	_cam = Camera3D.new()
	_cam.fov = 42.0
	_cam.near = 0.05
	_cam.far = 3.0
	_cam.cull_mask = 1 << (CharacterModel.PORTRAIT_LAYER - 1)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.35, 0.38, 0.5)
	_cam.environment = env
	_vp.add_child(_cam)
	# the black glass: starts showing nothing, the face fades up into it
	_glass = TextureRect.new()
	_glass.texture = _vp.get_texture()
	_glass.flip_h = true   # it's a mirror
	_glass.position = GLASS_INSET
	_glass.size = glass_size
	_glass.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_glass.modulate = Color(0, 0, 0)
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phone.add_child(_glass)
	# a stepped diagonal glare across the glass
	_shine = Control.new()
	_shine.position = GLASS_INSET
	_shine.size = glass_size
	_shine.clip_contents = true
	_shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shine.draw.connect(_draw_shine)
	_phone.add_child(_shine)
	# the crack in the corner (the item description says it's cracked)
	var crack := Line2D.new()
	crack.points = PackedVector2Array([Vector2(glass_size.x, 6), Vector2(glass_size.x - 9, 12),
			Vector2(glass_size.x - 14, 10), Vector2(glass_size.x - 22, 19)])
	crack.width = 1.0
	crack.default_color = Color(0.7, 0.75, 0.85, 0.5)
	crack.antialiased = false
	_shine.add_child(crack)
	hide()


func _draw_shine() -> void:
	var s := _shine.size
	for i in 6:
		var x := 18.0 + i * 3.0
		_shine.draw_line(Vector2(x, 0), Vector2(x - s.y * 0.45, s.y), Color(1, 1, 1, 0.06 if i % 2 else 0.1), 2.0)


func _process(_delta: float) -> void:
	if visible and _model:
		_aim()


## Where the phone is held: in front of his chest, tilted up at his face.
func _aim() -> void:
	var face := _model.face_point()
	var fwd := _model.face_forward()
	_cam.global_position = face + fwd * 1.0 + Vector3(0, -0.1, 0)
	_cam.look_at(face + Vector3(0, 0.06, 0), Vector3.UP)


## Raise the phone into view (glass still black).
func raise(game: Node3D, model: CharacterModel) -> void:
	_game = game
	_model = model
	model.set_expression("neutral")
	model.set_in_portrait(true)
	# a faint glow that only lights Joshpyn (the portrait layer), so his face reads in the glass
	_glow = OmniLight3D.new()
	_glow.light_color = Color(0.7, 0.8, 1.0)
	_glow.light_energy = 0.7
	_glow.omni_range = 1.5
	_glow.light_cull_mask = 1 << (CharacterModel.PORTRAIT_LAYER - 1)
	_cam.add_child(_glow)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_aim()
	_glass.modulate = Color(0, 0, 0)
	show()
	# slides up in chunky steps (PS1 feel)
	var from := 270.0
	for i in range(1, 9):
		_phone.position.y = lerpf(from, TOP, float(i) / 8.0)
		await _wait(1.0 / 15.0)
	await _wait(0.6)


## The face slowly surfaces in the black glass, dim and blue.
func show_face() -> void:
	for k in [0.15, 0.3, 0.45, 0.6, 0.7]:
		_glass.modulate = Color(k * 0.8, k * 0.88, k)
		await _wait(0.22)
	await _wait(0.5)


## Change the reflected face (and Joshpyn's real one).
func set_face(expression: String) -> void:
	if _model:
		_model.set_expression(expression)
	# a little jolt of the hand holding the phone
	_phone.position.y = TOP - 3
	await _wait(0.06)
	_phone.position.y = TOP + 2
	await _wait(0.06)
	_phone.position.y = TOP


func lower() -> void:
	for i in range(1, 7):
		_phone.position.y = lerpf(TOP, 270.0, float(i) / 6.0)
		await _wait(1.0 / 15.0)
	hide()
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _model:
		_model.set_in_portrait(false)
	if _glow:
		_glow.queue_free()
		_glow = null


func _wait(s: float) -> void:
	await get_tree().create_timer(s, false).timeout
