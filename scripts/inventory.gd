class_name InventoryScreen
extends Control
## Inventory overlay (I / Tab / gamepad Y). Shows what Joshpyn has picked up:
## a row of slots, and the selected item's picture, name and description.

const SLOTS := 6
var items: Array[Dictionary] = []   # {name, description, icon}
var _sel := 0
var _slots: Array[Panel] = []
var _icons: Array[TextureRect] = []
var _big: TextureRect
var _name: Label
var _desc: Label
var _hint: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0.05, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := Panel.new()
	panel.position = Vector2(60, 40)
	panel.size = Vector2(360, 180)
	panel.add_theme_stylebox_override("panel", _box(Color(0.03, 0.04, 0.11, 0.95), Color(0.85, 0.78, 0.6)))
	add_child(panel)
	var title := _label("ITEMS", DialogueBox.NAME_FONT, 8, Color(1, 0.85, 0.45))
	title.position = Vector2(10, 8)
	panel.add_child(title)
	for i in SLOTS:
		var slot := Panel.new()
		slot.position = Vector2(10 + (i % 3) * 44, 26 + floori(i / 3.0) * 44)
		slot.size = Vector2(40, 40)
		panel.add_child(slot)
		var ic := TextureRect.new()
		ic.position = Vector2(4, 4)
		ic.size = Vector2(32, 32)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		slot.add_child(ic)
		_slots.append(slot)
		_icons.append(ic)
	_big = TextureRect.new()
	_big.position = Vector2(150, 26)
	_big.size = Vector2(64, 64)
	_big.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_big.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.add_child(_big)
	_name = _label("", DialogueBox.NAME_FONT, 8, Color(1, 0.95, 0.8))
	_name.position = Vector2(222, 30)
	panel.add_child(_name)
	_desc = _label("", DialogueBox.HUD_FONT, 11, Color(0.92, 0.9, 0.84))
	_desc.position = Vector2(150, 96)
	_desc.size = Vector2(200, 60)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(_desc)
	_hint = _label("WASD/arrows choose   I or Esc close", DialogueBox.TEXT_FONT, 11, Color(0.6, 0.65, 0.8))
	_hint.position = Vector2(10, 160)
	panel.add_child(_hint)
	hide()


func _label(t: String, f: Font, font_size: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", c)
	return l


func _box(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.anti_aliasing = false
	return sb


func open() -> void:
	_sel = clampi(_sel, 0, max(items.size() - 1, 0))
	_refresh()
	show()


func close() -> void:
	hide()


func _refresh() -> void:
	for i in SLOTS:
		var has := i < items.size()
		_icons[i].texture = items[i].icon if has else null
		var on := i == _sel
		_slots[i].add_theme_stylebox_override("panel", _box(Color(0.1, 0.12, 0.25) if on else Color(0.06, 0.07, 0.16),
				Color(1, 0.85, 0.45) if on else Color(0.35, 0.38, 0.55)))
	if _sel < items.size():
		_big.texture = items[_sel].icon
		_name.text = items[_sel].name
		_desc.text = items[_sel].description
	else:
		_big.texture = null
		_name.text = "" if items.size() else "Nothing yet"
		_desc.text = "" if items.size() else "Look around. Things wash up here."


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	var d := 0
	if event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"): d = 1
	elif event.is_action_pressed("move_left") or event.is_action_pressed("ui_left"): d = -1
	elif event.is_action_pressed("move_back") or event.is_action_pressed("ui_down"): d = 3
	elif event.is_action_pressed("move_forward") or event.is_action_pressed("ui_up"): d = -3
	if d != 0:
		_sel = clampi(_sel + d, 0, SLOTS - 1)
		_refresh()
		get_viewport().set_input_as_handled()
