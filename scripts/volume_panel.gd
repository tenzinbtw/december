class_name VolumePanel
extends Control
## Volume levels (O, or the gamepad Back button). W/S or up/down picks a row,
## A/D or left/right changes it, O or Esc closes. Saved between plays.

const ROWS := ["Effects", "Ambience", "Voices"]
var _sel := 0
var _labels: Array[Label] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0.05, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := Panel.new()
	panel.position = Vector2(120, 70)
	panel.size = Vector2(240, 110)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.04, 0.11, 0.95)
	sb.border_color = Color(0.85, 0.78, 0.6)
	sb.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)
	var title := _label("VOLUME", DialogueBox.NAME_FONT, 8, Color(1, 0.85, 0.45))
	title.position = Vector2(10, 8)
	panel.add_child(title)
	for i in ROWS.size():
		var l := _label("", DialogueBox.TEXT_FONT, 11, Color.WHITE)
		l.position = Vector2(14, 26 + i * 20)
		panel.add_child(l)
		_labels.append(l)
	var hint := _label("W/S pick   A/D change   O close", DialogueBox.TEXT_FONT, 8, Color(0.7, 0.7, 0.8))
	hint.position = Vector2(14, 92)
	panel.add_child(hint)
	hide()


func _label(t: String, font: Font, size_px: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", c)
	return l


func open() -> void:
	_sel = 0
	_paint()
	show()


func close() -> void:
	hide()


func _paint() -> void:
	for i in ROWS.size():
		var v: float = Sound.volume[ROWS[i]]
		var bars := int(round(v * 10))
		var name_txt: String = ROWS[i]
		_labels[i].text = "%s %-9s %s%s %3d%%" % [">" if i == _sel else " ", name_txt, "#".repeat(bars), ".".repeat(10 - bars), int(round(v * 100))]
		_labels[i].add_theme_color_override("font_color", Color(1, 0.9, 0.55) if i == _sel else Color(0.85, 0.85, 0.9))


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var row: String = ROWS[_sel]
	if event.is_action_pressed("move_forward") or event.is_action_pressed("ui_up"):
		_sel = (_sel - 1 + ROWS.size()) % ROWS.size()
		Sound.play("ui_move")
	elif event.is_action_pressed("move_back") or event.is_action_pressed("ui_down"):
		_sel = (_sel + 1) % ROWS.size()
		Sound.play("ui_move")
	elif event.is_action_pressed("move_left") or event.is_action_pressed("ui_left"):
		Sound.set_volume(row, snappedf(Sound.volume[row] - 0.1, 0.1))
		_preview(row)
	elif event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"):
		Sound.set_volume(row, snappedf(Sound.volume[row] + 0.1, 0.1))
		_preview(row)
	else:
		return
	_paint()
	get_viewport().set_input_as_handled()


## Let you hear the level you just set.
func _preview(row: String) -> void:
	match row:
		"Effects": Sound.play("ui_move")
		"Voices": Sound.babble("a", {"pitch": 1.0, "timbre": "soft"})
		_: pass
