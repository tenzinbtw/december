class_name DialogueBox
extends Control
## Bottom-of-screen dialogue box: name plate, a live 3D portrait of the
## speaker (their model's face, with the expression for the line) and
## typewriter text. Everything is laid out on the 480x270 internal screen.

signal line_done
signal chosen(index: int)

const NAME_FONT := preload("res://assets/fonts/PressStart2P-Regular.ttf")
const TEXT_FONT_FILE := preload("res://assets/fonts/PixelifySans.ttf")
## The dialogue/UI text font: Pixelify Sans with its "fi"/"fl" ligatures turned off
## (they read as one squashed letter at this size) and one extra pixel between letters.
static var TEXT_FONT: FontVariation = _make_text_font(1)
## Same without the extra spacing, for the small always-on-screen labels (help line, items)
static var HUD_FONT: FontVariation = _make_text_font(0)


static func _make_text_font(spacing: int) -> FontVariation:
	var ts := TextServerManager.get_primary_interface()
	var v := FontVariation.new()
	v.base_font = TEXT_FONT_FILE
	v.opentype_features = {ts.name_to_tag("liga"): 0, ts.name_to_tag("clig"): 0, ts.name_to_tag("dlig"): 0}
	v.spacing_glyph = spacing
	return v

const CHARS_PER_SEC := 45.0

var _line: Dictionary = {}
var _choosing := false
var _sel := 0
var _option_labels: Array[Label] = []
var _speakers: Dictionary = {}
var _typing := false
## speaker name -> voice settings (from the dialogue file's "voice:" lines)
var voices: Dictionary = {}
var _voiced := 0
var _shown := 0.0

var _panel: Panel
var _name_panel: PanelContainer
var _name_label: Label
var _text: Label
var _portrait_box: Panel
var _portrait_vp: SubViewport
var _portrait_cam: Camera3D
var _next: Label
var _blink := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for f: FontFile in [NAME_FONT, TEXT_FONT_FILE]:
		f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		f.hinting = TextServer.HINTING_NONE
		f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED

	_panel = Panel.new()
	_panel.position = Vector2(6, 198)
	_panel.size = Vector2(468, 66)
	_panel.add_theme_stylebox_override("panel", _box(Color(0.03, 0.04, 0.11, 0.92), Color(0.85, 0.78, 0.6)))
	add_child(_panel)

	_portrait_box = Panel.new()
	_portrait_box.position = Vector2(4, 4)
	_portrait_box.size = Vector2(58, 58)
	_portrait_box.add_theme_stylebox_override("panel", _box(Color(0.16, 0.09, 0.06), Color(0.85, 0.78, 0.6)))
	_panel.add_child(_portrait_box)
	var pc := SubViewportContainer.new()
	pc.position = Vector2(1, 1)
	pc.size = Vector2(56, 56)
	pc.stretch = true
	_portrait_box.add_child(pc)
	_portrait_vp = SubViewport.new()
	_portrait_vp.size = Vector2i(56, 56)
	_portrait_vp.msaa_3d = Viewport.MSAA_DISABLED
	_portrait_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	pc.add_child(_portrait_vp)
	_portrait_cam = Camera3D.new()
	_portrait_cam.fov = 34.0
	_portrait_cam.near = 0.05
	_portrait_cam.far = 3.0
	# sees only the layer the current speaker is put on (see CharacterModel.set_in_portrait)
	_portrait_cam.cull_mask = 1 << (CharacterModel.PORTRAIT_LAYER - 1)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.09, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.86, 0.72)
	env.ambient_light_energy = 0.9
	_portrait_cam.environment = env
	_portrait_vp.add_child(_portrait_cam)

	_name_panel = PanelContainer.new()
	_name_panel.position = Vector2(10, 186)
	_name_panel.add_theme_stylebox_override("panel", _box(Color(0.55, 0.22, 0.1), Color(0.95, 0.85, 0.6), 4, 2))
	add_child(_name_panel)
	_name_label = Label.new()
	_name_label.add_theme_font_override("font", NAME_FONT)
	_name_label.add_theme_font_size_override("font_size", 8)
	_name_label.add_theme_color_override("font_color", Color(1, 0.95, 0.8))
	_name_panel.add_child(_name_label)

	_text = Label.new()
	_text.add_theme_font_override("font", TEXT_FONT)
	_text.add_theme_font_size_override("font_size", 11)
	_text.add_theme_color_override("font_color", Color(0.95, 0.93, 0.86))
	_text.add_theme_constant_override("line_spacing", 1)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_panel.add_child(_text)

	_next = Label.new()
	_next.text = "v"
	_next.add_theme_font_override("font", NAME_FONT)
	_next.add_theme_font_size_override("font_size", 8)
	_next.add_theme_color_override("font_color", Color(0.95, 0.85, 0.6))
	_next.position = Vector2(456, 54)
	_panel.add_child(_next)
	hide()


func _box(bg: Color, border: Color, px := 0, py := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.anti_aliasing = false
	sb.content_margin_left = px
	sb.content_margin_right = px
	sb.content_margin_top = py
	sb.content_margin_bottom = py
	return sb


func is_open() -> bool:
	return visible


## speakers: name (lowercase) -> CharacterModel
func open(speakers: Dictionary) -> void:
	_speakers = speakers
	show()


func close() -> void:
	hide()
	_clear_options()
	for m: CharacterModel in _speakers.values():
		m.set_in_portrait(false)


## Show one line {speaker, face, text}; emits line_done when the player moves on.
func say(l: Dictionary) -> void:
	_clear_options()
	_line = l
	var who: String = l.speaker
	var model: CharacterModel = _speakers.get(who.to_lower())
	if who == "":
		_name_panel.hide()
		_portrait_box.hide()
		_text.position = Vector2(8, 5)
		_text.size = Vector2(450, 56)
	else:
		_name_panel.show()
		_name_label.text = who
		_name_panel.reset_size()
		_portrait_box.visible = model != null
		# no character model (e.g. "Me") = no portrait, text uses the full width
		_text.position = Vector2(68, 5) if model else Vector2(8, 5)
		_text.size = Vector2(390, 56) if model else Vector2(450, 56)
		for m: CharacterModel in _speakers.values():
			m.set_in_portrait(m == model)
		if model:
			if l.face != "":
				model.set_expression(l.face)
			_aim_portrait(model)
	_text.show()
	_text.text = l.text
	_text.visible_characters = 0
	_voiced = 0
	_shown = 0.0
	_typing = true
	_next.hide()


## Show a menu of choices (strings); emits chosen(index).
## The portrait stays on whoever spoke last.
func choose(options: Array) -> void:
	_clear_options()
	_typing = false
	_next.hide()
	_text.hide()
	var x := _text.position.x
	# 13 px a line; squeeze the lines together when there are more than 4 so
	# they all fit inside the 66 px box
	var step := mini(13, int(60.0 / maxi(options.size(), 1)))
	var top := 5 if options.size() <= 4 else 3
	for i in options.size():
		var lab := Label.new()
		lab.add_theme_font_override("font", TEXT_FONT)
		lab.add_theme_font_size_override("font_size", 11)
		lab.position = Vector2(x, top + i * step)
		lab.size = Vector2(_text.size.x, 13)
		lab.text = options[i]
		_panel.add_child(lab)
		_option_labels.append(lab)
	_sel = 0
	_choosing = true
	_paint_options()


func _clear_options() -> void:
	for lab in _option_labels:
		lab.queue_free()
	_option_labels.clear()
	_choosing = false


func _paint_options() -> void:
	for i in _option_labels.size():
		var lab := _option_labels[i]
		var t := lab.text.trim_prefix("> ").trim_prefix("  ")
		lab.text = ("> " if i == _sel else "  ") + t
		lab.add_theme_color_override("font_color", Color(1, 0.85, 0.45) if i == _sel else Color(0.7, 0.72, 0.8))


func _aim_portrait(model: CharacterModel) -> void:
	var face := model.face_point()
	var fwd := model.face_forward()
	_portrait_cam.global_position = face + fwd * 0.95 + Vector3(0, 0.03, 0)
	_portrait_cam.look_at(face + Vector3(0, -0.02, 0), Vector3.UP)


func _process(delta: float) -> void:
	if not visible:
		return
	if not _line.is_empty():
		var m: CharacterModel = _speakers.get(String(_line.speaker).to_lower())
		if m:
			_aim_portrait(m)   # follow the speaker if they move or turn
	if _choosing:
		return
	if _typing:
		_shown += delta * CHARS_PER_SEC
		_text.visible_characters = int(_shown)
		_babble(int(_shown))
		if _shown >= _text.get_total_character_count():
			_typing = false
			_text.visible_characters = -1
	else:
		_blink += delta
		_next.visible = fmod(_blink, 0.8) < 0.5


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if _choosing:
		var n := _option_labels.size()
		if event.is_action_pressed("move_forward") or event.is_action_pressed("ui_up"):
			_sel = (_sel - 1 + n) % n
			_paint_options()
			Sound.play("ui_move")
		elif event.is_action_pressed("move_back") or event.is_action_pressed("ui_down"):
			_sel = (_sel + 1) % n
			_paint_options()
			Sound.play("ui_move")
		elif event is InputEventKey and event.pressed and event.keycode >= KEY_1 and event.keycode < KEY_1 + n:
			_sel = event.keycode - KEY_1
			_confirm_choice()
		elif event.is_action_pressed("advance"):
			_confirm_choice()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("advance"):
		get_viewport().set_input_as_handled()
		if _typing:
			_typing = false
			_text.visible_characters = -1
		else:
			Sound.play("advance")
			line_done.emit()


## One voice blip for every other letter that has just appeared.
func _babble(upto: int) -> void:
	var v: Dictionary = voices.get(_line.get("speaker", ""), {})
	var txt: String = _text.text
	upto = mini(upto, txt.length())
	while _voiced < upto:
		var ch := txt[_voiced]
		_voiced += 1
		if v.is_empty() or not ch.to_lower() in "abcdefghijklmnopqrstuvwxyz":
			continue
		if _voiced % 2 == 0:
			var rising := txt.strip_edges().ends_with("?") and _voiced > txt.length() - 6
			Sound.babble(ch, v, rising)


func _confirm_choice() -> void:
	Sound.play("ui_select")
	var i := _sel
	_clear_options()
	chosen.emit(i)
