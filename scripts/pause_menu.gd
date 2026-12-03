extends CanvasLayer
## Autoload "PauseMenu": Esc (or Start on a gamepad) during play pauses the game and
## shows this menu: Resume, Settings (volume, fullscreen, PS1 wobble) and Quit.
## Keyboard: W/S or arrows pick, A/D or left/right change a setting, Enter/E/Space choose,
## Esc goes back (or resumes). The mouse works too: hover picks, click chooses, and
## clicking the left/right half of a setting turns it down/up.
##
## Game._unhandled_input opens it, so Esc still closes the inventory and the volume panel
## first, and it can't open during a loading screen. Everything else pauses with the tree
## (this layer, Sound, GameState and DevWarp keep running).

const W := 220
const ROW_H := 16
const GOLD := Color(1, 0.85, 0.45)
const PICKED := Color(1, 0.9, 0.55)
const IDLE := Color(0.78, 0.8, 0.88)

var _page := "main"
var _sel := 0
var _rows: Array = []     # [{id, label: Label}]
var _dim: ColorRect
var _panel: Panel
var _title: Label
var _hint: Label
var _box: Control


func _ready() -> void:
	layer = 80   # above the game UI, under the dev warp list (90) and loading screen
	process_mode = Node.PROCESS_MODE_ALWAYS
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0.05, 0.6)
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP   # clicks behind the menu don't reach the game
	add_child(_dim)
	_panel = Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.04, 0.11, 0.96)
	sb.border_color = Color(0.85, 0.78, 0.6)
	sb.set_border_width_all(2)
	sb.shadow_color = Color(0, 0, 0, 0.6)
	sb.shadow_size = 0
	sb.shadow_offset = Vector2(4, 4)
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)
	_title = _label("PAUSED", DialogueBox.NAME_FONT, 8, GOLD)
	_title.position = Vector2(12, 10)
	_panel.add_child(_title)
	# a pixel rule under the title
	var rule := ColorRect.new()
	rule.color = Color(0.85, 0.78, 0.6, 0.5)
	rule.position = Vector2(12, 24)
	rule.size = Vector2(W - 24, 1)
	_panel.add_child(rule)
	_box = Control.new()
	_box.position = Vector2(12, 30)
	_panel.add_child(_box)
	_hint = _label("", DialogueBox.HUD_FONT, 8, Color(0.6, 0.62, 0.72))
	_panel.add_child(_hint)
	visible = false


func _label(t: String, font: Font, size_px: int, c: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", c)
	return l


# ------------------------------------------------------------ open / close

func is_open() -> bool:
	return visible


func open() -> void:
	if visible or GameState.changing:
		return
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true
	_show_page("main")
	Sound.play("inventory_open")


## Back to the game. `quiet` skips the sound (e.g. when the dev warp takes over).
func resume(quiet := false) -> void:
	if not visible:
		return
	visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED   # mouse looks around again
	if not quiet:
		Sound.play("inventory_close")


# ------------------------------------------------------------ pages

func _show_page(page: String) -> void:
	_page = page
	for c in _box.get_children():
		c.queue_free()
	_rows.clear()
	var ids: Array
	match page:
		"main":
			_title.text = "PAUSED"
			ids = ["resume", "settings", "quit"]
			_hint.text = "W/S pick   Enter choose   Esc resume"
		"settings":
			_title.text = "SETTINGS"
			ids = ["Music", "Effects", "Ambience", "Voices", "fullscreen", "wobble", "back"]
			_hint.text = "W/S pick   A/D change   Esc back"
		"quit":
			_title.text = "QUIT GAME?"
			ids = ["quit_no", "quit_yes"]
			_hint.text = "Progress isn't saved yet."
	for i in ids.size():
		var l := _label("", DialogueBox.TEXT_FONT, 11, IDLE)
		l.position = Vector2(0, i * ROW_H)
		l.size = Vector2(W - 24, ROW_H)
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.mouse_entered.connect(_hover.bind(i))
		l.gui_input.connect(_row_click.bind(i))
		_box.add_child(l)
		var v := _label("", DialogueBox.TEXT_FONT, 11, IDLE)
		v.position = Vector2(98, 0)   # values line up in their own column
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_child(v)
		_rows.append({"id": ids[i], "label": l, "value": v})
	var h := 30 + ids.size() * ROW_H + 22
	_panel.size = Vector2(W, h)
	_panel.position = (Vector2(480, 270) - _panel.size) / 2.0
	_panel.position = _panel.position.floor()
	_hint.position = Vector2(12, h - 18)
	_sel = 0
	_paint()


## Ten chunky pixel blocks between the < > of a volume row.
func _paint_bars(v: Label, level: float, picked: bool) -> void:
	var holder := v.get_node_or_null("Bars")
	if holder == null:
		holder = Control.new()
		holder.name = "Bars"
		holder.position = Vector2(10, 4)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(holder)
		for b in 10:
			var r := ColorRect.new()
			r.position = Vector2(b * 6, 0)
			r.size = Vector2(5, 7)
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(r)
		var close := _label(">", DialogueBox.TEXT_FONT, 11, IDLE)
		close.name = "Close"
		close.position = Vector2(62, -4)
		holder.add_child(close)
	(holder.get_node("Close") as Label).add_theme_color_override("font_color", PICKED if picked else IDLE)
	var on := int(round(level * 10))
	for b in 10:
		var r: ColorRect = holder.get_child(b)
		if b < on:
			r.color = PICKED if picked else Color(0.7, 0.72, 0.8)
		else:
			r.color = Color(0.2, 0.22, 0.32)


func _text_for(id: String) -> String:
	match id:
		"resume": return "Resume"
		"settings": return "Settings"
		"quit": return "Quit game"
		"back": return "Back"
		"quit_no": return "No, keep playing"
		"quit_yes": return "Yes, quit"
		"fullscreen": return "Fullscreen"
		"wobble": return "PS1 wobble"
	return id


## The right-hand column of a settings row ("" for plain rows).
func _value_for(id: String) -> String:
	match id:
		"fullscreen": return "<  ON  >" if _is_fullscreen() else "<  OFF  >"
		"wobble": return "<  ON  >" if _wobble_on() else "<  OFF  >"
	if id in Sound.BUSES:
		var bars := int(round(Sound.volume[id] * 10))
		return "<"   # the bars and the closing > are drawn by _paint_bars
	return ""


func _paint() -> void:
	for i in _rows.size():
		var l: Label = _rows[i].label
		l.text = ("> " if i == _sel else "  ") + _text_for(_rows[i].id)
		l.add_theme_color_override("font_color", PICKED if i == _sel else IDLE)
		var v: Label = _rows[i].value
		v.text = _value_for(_rows[i].id)
		v.add_theme_color_override("font_color", PICKED if i == _sel else IDLE)
		if _rows[i].id in Sound.BUSES:
			_paint_bars(v, Sound.volume[_rows[i].id], i == _sel)


# ------------------------------------------------------------ input

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouse:
		return   # handled by the rows' gui_input
	if event is InputEventKey and ((event as InputEventKey).physical_keycode == KEY_F9 or DevWarp.is_open()):
		return   # the dev warp list opens on top and takes its own keys
	var handled := true
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if _page == "main":
			resume()
		else:
			Sound.play("ui_move")
			_show_page("main")
	elif event.is_action_pressed("move_forward") or event.is_action_pressed("ui_up"):
		_move(-1)
	elif event.is_action_pressed("move_back") or event.is_action_pressed("ui_down"):
		_move(1)
	elif event.is_action_pressed("move_left") or event.is_action_pressed("ui_left"):
		_change(-1)
	elif event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"):
		_change(1)
	elif event.is_action_pressed("ui_accept") or event.is_action_pressed("interact") or event.is_action_pressed("advance"):
		_choose()
	elif event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
		pass   # swallow everything else so nothing reaches the paused game
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


func _move(d: int) -> void:
	_sel = (_sel + d + _rows.size()) % _rows.size()
	Sound.play("ui_move")
	_paint()


func _hover(i: int) -> void:
	if i != _sel and i < _rows.size():
		_sel = i
		Sound.play("ui_move")
		_paint()


func _row_click(event: InputEvent, i: int) -> void:
	if not (event is InputEventMouseButton and event.pressed):
		return
	var mb := event as InputEventMouseButton
	_sel = i
	if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
		_change(1)
	elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		_change(-1)
	elif mb.button_index == MOUSE_BUTTON_LEFT:
		if _is_setting(_rows[i].id):
			# left half of the row turns it down, right half turns it up
			_change(-1 if mb.position.x < 98 + 40 else 1)
		else:
			_choose()
	get_viewport().set_input_as_handled()


func _is_setting(id: String) -> bool:
	return id in Sound.BUSES or id == "fullscreen" or id == "wobble"


## Left/right on a setting row.
func _change(d: int) -> void:
	var id: String = _rows[_sel].id
	if id in Sound.BUSES:
		Sound.set_volume(id, snappedf(Sound.volume[id] + 0.1 * d, 0.1))
		match id:
			"Voices": Sound.babble("a", {"pitch": 1.0, "timbre": "soft"})
			"Ambience": pass   # the ambience itself is playing, you hear it change
			_: Sound.play("ui_move")
	elif id == "fullscreen":
		_toggle_fullscreen()
		Sound.play("ui_move")
	elif id == "wobble":
		toggle_wobble()
		Sound.play("ui_move")
	else:
		return
	_paint()


## Enter / click on a row.
func _choose() -> void:
	var id: String = _rows[_sel].id
	match id:
		"resume", "quit_no":
			if id == "quit_no":
				Sound.play("ui_select")
				_show_page("main")
			else:
				resume()
		"settings":
			Sound.play("ui_select")
			_show_page("settings")
		"quit":
			Sound.play("ui_select")
			_show_page("quit")
		"quit_yes":
			get_tree().quit()
		"back":
			Sound.play("ui_select")
			_show_page("main")
			_sel = 1   # land back on "Settings"
			_paint()
		"fullscreen", "wobble":
			_change(1)
		_:
			pass   # volume rows change with left/right


# ------------------------------------------------------------ settings

func _is_fullscreen() -> bool:
	var m := get_window().mode
	return m == Window.MODE_FULLSCREEN or m == Window.MODE_EXCLUSIVE_FULLSCREEN


func _toggle_fullscreen() -> void:
	get_window().mode = Window.MODE_WINDOWED if _is_fullscreen() else Window.MODE_FULLSCREEN


## PS1 vertex wobble. Kept here because global_shader_parameter_get only works in
## the editor; V in game.gd calls toggle_wobble() too.
var wobble := true


func _wobble_on() -> bool:
	return wobble


func toggle_wobble() -> void:
	wobble = not wobble
	RenderingServer.global_shader_parameter_set("ps1_snap", 1.0 if wobble else 0.0)
