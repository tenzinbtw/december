class_name SnackShop
extends CanvasLayer
## The walrus's snack stand, as a shop screen (v.0039). Opened from the
## dialogue file with "@ snack_shop" (see cues.gd). Lists everything in
## Snacks.MENU with its price in beads, the beads Joshpyn has, and a Buy button
## on each row. He can buy as many as he can pay for, then leave.
##
##   W/S or the arrow keys   choose          mouse: point at a row
##   E / Space / Enter       buy it          mouse: click Buy
##   Q / Esc / Backspace     leave           mouse: click Leave
##
## Sets the flag "bought" if he bought anything this visit (the walrus says
## thanks), and "cant_afford" if the last thing he tried was too dear.
## Same chunky look as the fishing boards: pixel-stepped round corners
## (PixelUI), drawn straight onto the 480 x 270 screen.

signal _closed

const W := 480
const H := 270
const PANEL := Rect2(104, 26, 272, 220)
const ROW_X := 116.0
const ROW_W := 248.0
const ROW_Y := 58.0
const ROW_H := 32.0
const ROW_GAP := 4.0
const BUY_W := 40.0
const LEAVE := Rect2(306, 222, 56, 16)

const WOOD_HI := Color8(176, 128, 78)
const WOOD_LO := Color8(128, 86, 50)
const WOOD_EDGE := Color8(60, 38, 22)
const ROW_COL := Color8(236, 220, 184)
const ROW_SEL := Color8(255, 242, 200)
const ROW_EDGE := Color8(96, 64, 36)
const SEL_EDGE := Color8(250, 200, 70)
const BTN := Color8(84, 150, 92)
const BTN_HI := Color8(120, 196, 120)
const BTN_OFF := Color8(150, 132, 112)
const INK := Color8(58, 36, 22)

var bought_any := false
var _names: Array[String] = []
var _sel := 0
var _t := 0.0
var _flash_t := 0.0
var _flash_row := -1
var _flash_bad := false
var _hover_buy := -1
var _hover_leave := false
var _prev_mouse := Input.MOUSE_MODE_CAPTURED

var _board: Control
var _labels: Array[Label] = []
var _prices: Array[Label] = []
var _beads: Label
var _desc: Label
var _msg: Label
var _bead_tex: Texture2D


func _ready() -> void:
	layer = 6
	visible = false
	process_mode = Node.PROCESS_MODE_PAUSABLE
	for n: String in Snacks.MENU:
		_names.append(n)
	_bead_tex = ImageTexture.create_from_image(Bead._core_image(Bead.VALUES[10]))
	_board = Control.new()
	_board.set_anchors_preset(Control.PRESET_FULL_RECT)
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.draw.connect(_draw)
	add_child(_board)
	# Readable text (Tenzin, v.0043): only sizes that land on whole screen pixels:
	# Press Start at 8 / 16 for names and headings, Pixelify at 11 for sentences.
	var title := _label(Vector2(PANEL.position.x + 12, PANEL.position.y + 11), Vector2(180, 20),
		16, Color(1, 0.94, 0.78), DialogueBox.NAME_FONT)
	title.text = "Snack Stand"
	_beads = _label(Vector2(PANEL.end.x - 50, PANEL.position.y + 12), Vector2(34, 14), 11, Color(1, 0.92, 0.6), DialogueBox.TEXT_FONT)
	_beads.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for i in _names.size():
		var y := _row_rect(i).position.y
		var l := _label(Vector2(ROW_X + 30, y + 5), Vector2(140, 12), 8, INK, DialogueBox.NAME_FONT, false)
		l.text = _names[i]
		_labels.append(l)
		var p := _label(Vector2(ROW_X + 42, y + 16), Vector2(80, 12), 11, Color8(110, 64, 24), DialogueBox.TEXT_FONT, false)
		var price := int(Snacks.MENU[_names[i]].price)
		p.text = "%d bead%s" % [price, "" if price == 1 else "s"]
		_prices.append(p)
	_desc = _label(Vector2(PANEL.position.x + 14, _row_rect(_names.size()).position.y + 2), Vector2(PANEL.size.x - 28, 34),
		11, Color(1, 0.97, 0.9), DialogueBox.TEXT_FONT)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg = _label(Vector2(PANEL.position.x + 14, LEAVE.position.y + 2), Vector2(180, 14), 11, Color(1, 1, 0.9), DialogueBox.TEXT_FONT)
	var hint := _label(Vector2(0, 252), Vector2(W, 14), 11, Color(1, 1, 0.95), DialogueBox.TEXT_FONT)
	hint.add_theme_color_override("font_outline_color", Color(0.12, 0.07, 0.03))
	hint.add_theme_constant_override("outline_size", 2)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.text = "W/S choose   E buy   Q leave"


func _label(pos: Vector2, size: Vector2, font_size: int, col: Color, font: Font, shadow := true) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	if shadow:
		l.add_theme_color_override("font_shadow_color", Color(0.12, 0.07, 0.03))
		l.add_theme_constant_override("shadow_offset_x", 1)
		l.add_theme_constant_override("shadow_offset_y", 1)
	add_child(l)
	return l


## Opens the shop and returns when he leaves. `inventory` is the game's item
## list (bought snacks are added to it); `on_items` refreshes the items count.
func open(inventory: Array, on_items: Callable) -> void:
	_inventory = inventory
	_on_items = on_items
	bought_any = false
	_sel = 0
	_msg.text = ""
	_prev_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true
	_refresh()
	Sound.play("ui_select")
	await _closed
	visible = false
	Input.mouse_mode = _prev_mouse


var _inventory: Array = []
var _on_items := Callable()


## Buy row i (the dev autopilot calls this too). Returns true if it was paid for.
func buy(i: int) -> bool:
	if i < 0 or i >= _names.size():
		return false
	_sel = i
	var item_name := _names[i]
	var s: Dictionary = Snacks.MENU[item_name]
	var ok := GameState.spend_beads(int(s.price))
	_flash_row = i
	_flash_t = 0.45
	_flash_bad = not ok
	if ok:
		bought_any = true
		Sound.play("pickup")
		_inventory.append({"name": item_name, "description": s.description, "icon": s.icon})
		if _on_items.is_valid():
			_on_items.call()
		_msg.text = "Got the %s!" % item_name
		_msg.add_theme_color_override("font_color", Color(0.8, 1.0, 0.7))
	else:
		Sound.play("wrong_buzz")
		_msg.text = "Not enough beads!"
		_msg.add_theme_color_override("font_color", Color(1.0, 0.6, 0.5))
	_refresh()
	return ok


func close() -> void:
	if visible:
		Sound.play("ui_move")
		_closed.emit()


func _refresh() -> void:
	_beads.text = str(GameState.beads)
	if _sel >= 0 and _sel < _names.size():
		_desc.text = String(Snacks.MENU[_names[_sel]].description)
	_board.queue_redraw()


func _row_rect(i: int) -> Rect2:
	return Rect2(ROW_X, ROW_Y + i * (ROW_H + ROW_GAP), ROW_W, ROW_H)


func _buy_rect(i: int) -> Rect2:
	var r := _row_rect(i)
	return Rect2(r.end.x - BUY_W - 6, r.position.y + 8, BUY_W, 16)


# ------------------------------------------------------------ input

func _input(event: InputEvent) -> void:
	if not visible or get_tree().paused:
		return
	if event.is_action_pressed("pause"):
		return   # the pause menu still opens
	var handled := true
	if event is InputEventMouseMotion:
		_point(_board.get_local_mouse_position())
	elif event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var p := _board.get_local_mouse_position()
			_point(p)
			if LEAVE.grow(1).has_point(p):
				close()
			else:
				for i in _names.size():
					if _buy_rect(i).grow(1).has_point(p):
						buy(i)
	elif event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).physical_keycode
		if event.is_action_pressed("move_forward") or event.is_action_pressed("ui_up"):
			_move(-1)
		elif event.is_action_pressed("move_back") or event.is_action_pressed("ui_down"):
			_move(1)
		elif k in [KEY_Q, KEY_ESCAPE, KEY_BACKSPACE]:
			close()
		elif event.is_action_pressed("interact") or event.is_action_pressed("advance") or event.is_action_pressed("jump"):
			buy(_sel)
	elif event is InputEventJoypadButton and event.pressed:
		if event.is_action_pressed("interact") or event.is_action_pressed("advance"):
			buy(_sel)
		elif (event as InputEventJoypadButton).button_index == JOY_BUTTON_B:
			close()
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


func _move(d: int) -> void:
	_sel = wrapi(_sel + d, 0, _names.size())
	Sound.play("ui_move")
	_refresh()


func _point(p: Vector2) -> void:
	var hb := -1
	for i in _names.size():
		if _row_rect(i).has_point(p):
			if _sel != i:
				_sel = i
				Sound.play("ui_move")
			if _buy_rect(i).grow(1).has_point(p):
				hb = i
	var hl := LEAVE.grow(1).has_point(p)
	if hb != _hover_buy or hl != _hover_leave:
		_hover_buy = hb
		_hover_leave = hl
	_refresh()


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if _flash_t > 0.0:
		_flash_t = maxf(0.0, _flash_t - delta)
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE and not get_tree().paused:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE   # back from the pause menu
	_board.queue_redraw()


# ------------------------------------------------------------ drawing

func _draw() -> void:
	var c := _board
	# dim the beach a little behind the board
	c.draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, 0.35))
	PixelUI.wood_panel(c, PANEL, 7, WOOD_HI, WOOD_LO, WOOD_EDGE)
	# an awning stripe along the top, like the stand itself
	var aw := Rect2(PANEL.position.x + 3, PANEL.position.y + 3, PANEL.size.x - 6, 4)
	for i in int(aw.size.x / 8.0) + 1:
		var x := aw.position.x + i * 8
		c.draw_rect(Rect2(x, aw.position.y, minf(8.0, aw.end.x - x), 4), Color8(196, 58, 50) if i % 2 == 0 else Color8(242, 236, 224))
	PixelUI.mask_corners(c, Rect2(PANEL.position.x + 2, PANEL.position.y + 2, PANEL.size.x - 2, 8), WOOD_HI, 6)
	# the bead purse, top right
	var purse := Rect2(PANEL.end.x - 66, PANEL.position.y + 10, 54, 18)
	PixelUI.round_rect(c, purse.grow(1), WOOD_EDGE, 5)
	PixelUI.round_rect(c, purse, Color8(70, 44, 26), 4)
	c.draw_texture_rect(_bead_tex, Rect2(purse.position.x + 5, purse.position.y + 4, 10, 10), false)
	# the rows
	for i in _names.size():
		var r := _row_rect(i)
		var sel := i == _sel
		var shake := 0.0
		if _flash_row == i and _flash_t > 0.0 and _flash_bad:
			shake = roundf(sin(_t * 70.0) * 2.0)
		r.position.x += shake
		PixelUI.round_rect(c, r.grow(1), SEL_EDGE if sel else ROW_EDGE, 5)
		if sel and fmod(floor(_t * 3.0), 2.0) == 0.0:
			PixelUI.round_rect(c, r.grow(2), Color(SEL_EDGE, 0.35), 6)
			PixelUI.round_rect(c, r.grow(1), SEL_EDGE, 5)
		var fill := ROW_SEL if sel else ROW_COL
		if _flash_row == i and _flash_t > 0.0:
			fill = fill.lerp(Color8(240, 120, 100) if _flash_bad else Color8(170, 236, 150), 0.6)
		PixelUI.round_rect(c, r, fill, 4)
		# icon on a little plate
		var plate := Rect2(r.position.x + 6, r.position.y + 6, 20, 20)
		PixelUI.round_rect(c, plate, fill.darkened(0.12), 3)
		var icon: Texture2D = Snacks.MENU[_names[i]].icon
		c.draw_texture_rect(icon, Rect2(plate.position + Vector2(2, 2), Vector2(16, 16)), false)
		# a bead in front of the price
		c.draw_texture_rect(_bead_tex, Rect2(r.position.x + 30, r.position.y + 19, 8, 8), false)
		# the Buy button
		var b := _buy_rect(i)
		b.position.x += shake
		var price := int(Snacks.MENU[_names[i]].price)
		var can := price <= GameState.beads
		var bc := BTN if can else BTN_OFF
		if _hover_buy == i and can:
			bc = BTN_HI
		PixelUI.round_rect(c, b.grow(1), WOOD_EDGE, 4)
		PixelUI.round_rect(c, b, bc, 3)
		c.draw_rect(Rect2(b.position.x + 3, b.position.y + 1, b.size.x - 6, 1), bc.lightened(0.3))
		_text(c, "Buy", b, Color(1, 1, 0.95) if can else Color(0.85, 0.8, 0.74))
		_labels[i].position.x = ROW_X + 30 + shake
		_prices[i].position.x = ROW_X + 42 + shake
		_prices[i].add_theme_color_override("font_color", Color8(120, 74, 30) if can else Color8(170, 70, 50))
	# Leave
	var lc := Color8(150, 70, 56) if not _hover_leave else Color8(190, 92, 72)
	PixelUI.round_rect(c, LEAVE.grow(1), WOOD_EDGE, 4)
	PixelUI.round_rect(c, LEAVE, lc, 3)
	c.draw_rect(Rect2(LEAVE.position.x + 3, LEAVE.position.y + 1, LEAVE.size.x - 6, 1), lc.lightened(0.3))
	_text(c, "Leave", LEAVE, Color(1, 0.96, 0.9))


## Centred text on a button (drawn, so it sits on top of the button).
func _text(c: Control, s: String, r: Rect2, col: Color) -> void:
	var f: Font = DialogueBox.NAME_FONT
	var size := 8
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var pos := Vector2(roundf(r.position.x + (r.size.x - w) * 0.5), roundf(r.position.y + (r.size.y - 8) * 0.5) + 8)
	c.draw_string(f, pos + Vector2(1, 1), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.1, 0.06, 0.03))
	c.draw_string(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
