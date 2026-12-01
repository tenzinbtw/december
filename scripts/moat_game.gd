class_name MoatGame
extends CanvasLayer
## The Beach Kid's moat game (daytime Lone Cove): a 2D sandcastle board seen
## from above. Click the little flag to start digging, then trace the moat all
## the way round the castle with the mouse, staying between the dotted lines.
## Touch a line and the wall caves in; take too long and the tide comes in.
## Three rounds, each one a twistier, narrower moat with less time.
##
## Played from the dialogue file with "@ moat_game" (see beach_day_area.gd).
## play() returns how many rounds are done in total (3 = the whole moat), so a
## retry can carry on from the round that went wrong.
##
## TUNING: the numbers per round are the arrays just below.

## Seconds per round (the tide bar at the bottom).
const TIME := [11.0, 11.0, 11.0]
## Half the width of the track between the dotted lines, in screen pixels
## (the game draws at 480 x 270, so 1 pixel here = 3 on a 1440 wide window).
const HALF_WIDTH := [13.0, 10.0, 8.0]
## The moat's shape: an oval this wide and tall (radii), made wavy by
## [how many bumps, how big] pairs.
const OVAL := [Vector2(118, 74), Vector2(122, 74), Vector2(124, 72)]
const WAVES := [[], [[5, 0.13]], [[7, 0.13], [3, 0.07]]]

const ROUNDS := 3
const CENTER := Vector2(240, 146)
const SAMPLES := 400    # points along the middle of the track
const BINS := 48        # the track is split into this many stretches; dig them all
const W := 480
const H := 270

# palette: sun-bleached sand, a darker strip where she scratched the moat out,
# wet sand where it's dug, sea water once it's done
const SAND_HI := Color8(236, 214, 164)
const SAND_LO := Color8(222, 194, 140)
const TRACK_HI := Color8(212, 182, 128)
const TRACK_LO := Color8(200, 168, 114)
const LINE := Color8(112, 78, 40)
const WET_HI := Color8(156, 118, 74)
const WET_LO := Color8(124, 92, 56)
const WATER_HI := Color8(126, 200, 222)
const WATER_LO := Color8(78, 158, 196)
const CASTLE_HI := Color8(246, 226, 180)
const CASTLE_MID := Color8(226, 198, 146)
const CASTLE_LO := Color8(190, 156, 104)
const CASTLE_EDGE := Color8(140, 106, 62)
const SHADOW := Color8(196, 166, 116)

## The dev autopilot (tools: --moat-test): traces by itself at this many
## pixels a second; 0 = off. It touches a line on purpose in round fail_round.
var auto_speed := 0.0
var auto_fail_round := -1

signal _round_over(ok: bool)

enum { IDLE, READY, DIGGING, DONE }
var _state := IDLE
var _round := 0
var _pts := PackedVector2Array()
var _cum := PackedFloat32Array()   # track length up to each point
var _length := 0.0
var _bin_of := PackedInt32Array()
var _visited: Array[bool] = []
var _left := 0          # stretches still to dig
var _hw := 10.0
var _time_left := 0.0
var _last_idx := 0
var _mouse := Vector2.ZERO
var _grace := 0
var _dug_since_sound := 0.0
var _auto_s := 0.0
var _t := 0.0
var _wash := 0.0        # the tide washing over the board after a time-out (0..1)
var _cave_at := Vector2.INF

var _mask := PackedByteArray()   # 1 = inside the track
var _bg: Image
var _bg_tex: ImageTexture
var _dig: Image
var _dig_tex: ImageTexture
var _dig_dirty := false

var _board: Control
var _title: Label
var _hint: Label
var _clock: Label


func _ready() -> void:
	layer = 6
	visible = false
	var back := ColorRect.new()   # catches every click so nothing behind sees it
	back.color = Color(0, 0, 0, 1)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(back)
	_board = Control.new()
	_board.set_anchors_preset(Control.PRESET_FULL_RECT)
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.draw.connect(_draw_board)
	add_child(_board)
	_title = _label(Vector2(0, 1), 16, Color(1, 0.95, 0.8), DialogueBox.TEXT_FONT)
	_hint = _label(Vector2(0, 21), 11, Color(1, 1, 0.95), DialogueBox.HUD_FONT)
	_clock = _label(Vector2(368, 253), 11, Color(1, 1, 0.95), DialogueBox.HUD_FONT)
	_clock.size.x = 60
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_dig = Image.create(W, H, false, Image.FORMAT_RGBA8)
	_dig_tex = ImageTexture.create_from_image(_dig)


func _label(pos: Vector2, size: int, col: Color, font: Font) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = Vector2(W, 18)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0.25, 0.16, 0.08))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	add_child(l)
	return l


## Plays from round `start_round` (0 = the first). Returns how many rounds are
## done when it stops: ROUNDS = the whole moat, less = one went wrong.
func play(start_round := 0) -> int:
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN
	var r := start_round
	while r < ROUNDS and is_inside_tree():
		_setup_round(r)
		var ok: bool = await _round_over
		if not ok:
			break
		r += 1
	_state = IDLE
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	return r


func _setup_round(r: int) -> void:
	_round = r
	_hw = HALF_WIDTH[r]
	_time_left = TIME[r]
	_build_track(r)
	_build_board()
	_dig.fill(Color(0, 0, 0, 0))
	_dig_tex.update(_dig)
	_visited.clear()
	_visited.resize(BINS)
	_visited.fill(false)
	_left = BINS
	_last_idx = 0
	_auto_s = 0.0
	_wash = 0.0
	_cave_at = Vector2.INF
	_title.text = "Round %d of %d" % [r + 1, ROUNDS]
	_hint.text = "Click the flag to start digging"
	_clock.text = "%d" % ceili(_time_left)
	_state = READY
	print("moat round %d: track %.0f px long, %.0f s, %.1f px/s needed" % [r + 1, _length, TIME[r], _length / TIME[r]])


# ------------------------------------------------------------ the track

func _build_track(r: int) -> void:
	_pts.resize(SAMPLES)
	var oval: Vector2 = OVAL[r]
	for i in SAMPLES:
		var t := TAU * i / SAMPLES - PI / 2.0   # starts at the top, goes clockwise
		var k := 1.0
		for w: Array in WAVES[r]:
			k += float(w[1]) * sin(float(w[0]) * (t + PI / 2.0))
		_pts[i] = CENTER + Vector2(cos(t) * oval.x, sin(t) * oval.y) * k
	_cum.resize(SAMPLES + 1)
	_cum[0] = 0.0
	for i in SAMPLES:
		_cum[i + 1] = _cum[i] + _pts[i].distance_to(_pts[(i + 1) % SAMPLES])
	_length = _cum[SAMPLES]
	_bin_of.resize(SAMPLES)
	for i in SAMPLES:
		_bin_of[i] = mini(BINS - 1, int(_cum[i] / _length * BINS))
	# which pixels are inside the track
	_mask.resize(W * H)
	_mask.fill(0)
	var rr := int(ceil(_hw))
	for i in SAMPLES:
		var c := _pts[i]
		for y in range(int(c.y) - rr - 1, int(c.y) + rr + 2):
			for x in range(int(c.x) - rr - 1, int(c.x) + rr + 2):
				if x < 0 or y < 0 or x >= W or y >= H:
					continue
				if _dist_to_track(Vector2(x + 0.5, y + 0.5), i, 2).x <= _hw:
					_mask[y * W + x] = 1


## Distance from p to the middle of the track, searching `span` points either
## side of point `near`. Returns Vector2(distance, nearest point index).
func _dist_to_track(p: Vector2, near: int, span: int) -> Vector2:
	var best := INF
	var best_i := near
	for o in range(-span, span + 1):
		var i := posmod(near + o, SAMPLES)
		var a := _pts[i]
		var b := _pts[(i + 1) % SAMPLES]
		var q := Geometry2D.get_closest_point_to_segment(p, a, b)
		var d := p.distance_to(q)
		if d < best:
			best = d
			best_i = i
	return Vector2(best, best_i)


func _inside(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < W and y < H and _mask[y * W + x] == 1


# ------------------------------------------------------------ painting the board

static func _bayer(x: int, y: int) -> float:
	const M := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
	return (M[(y % 4) * 4 + (x % 4)] + 0.5) / 16.0


func _build_board() -> void:
	_bg = Image.create(W, H, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 11
	noise.frequency = 0.035
	for y in H:
		for x in W:
			var n := noise.get_noise_2d(x, y) * 0.5 + 0.5
			var hi := n > _bayer(x, y)
			if _mask[y * W + x] == 1:
				_bg.set_pixel(x, y, TRACK_HI if hi else TRACK_LO)
			else:
				_bg.set_pixel(x, y, SAND_HI if hi else SAND_LO)
	# the dotted lines she scratched with a stick: every few pixels along both edges
	for y in range(1, H - 1):
		for x in range(1, W - 1):
			if _mask[y * W + x] == 0:
				continue
			var edge := _mask[y * W + x - 1] == 0 or _mask[y * W + x + 1] == 0 \
					or _mask[(y - 1) * W + x] == 0 or _mask[(y + 1) * W + x] == 0
			if edge and (x + y) % 6 < 4:
				_bg.set_pixel(x, y, LINE)
	_pebbles()
	_castle()
	if _bg_tex:
		_bg_tex.update(_bg)
	else:
		_bg_tex = ImageTexture.create_from_image(_bg)


## A few pebbles and tiny shells lying about (never on the track).
func _pebbles() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5 + _round
	for k in 40:
		var x := rng.randi_range(6, W - 8)
		var y := rng.randi_range(40, H - 16)
		if _inside(x, y) or _inside(x + 2, y + 2) or Vector2(x, y).distance_to(CENTER) < 50:
			continue
		if k % 4 == 0:   # a little pink shell
			_px(x, y, Color8(240, 160, 170)); _px(x + 1, y, Color8(240, 160, 170))
			_px(x, y + 1, Color8(214, 120, 140)); _px(x + 1, y + 1, Color8(250, 196, 200))
		else:
			var c := Color8(160, 146, 128) if k % 3 else Color8(120, 110, 100)
			_px(x, y, c); _px(x + 1, y, c.lightened(0.2)); _px(x, y + 1, c.darkened(0.2))


func _px(x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < W and y < H:
		_bg.set_pixel(x, y, c)


## A filled circle, lit from the top left: dithered darker toward the bottom right.
func _disc(c: Vector2, r: float, hi: Color, lo: Color, edge: Color) -> void:
	for y in range(int(c.y - r) - 1, int(c.y + r) + 2):
		for x in range(int(c.x - r) - 1, int(c.x + r) + 2):
			var d := Vector2(x + 0.5, y + 0.5) - c
			if d.length() > r:
				continue
			var col := hi
			var shade := (d.x + d.y) / (2.0 * r) + 0.5   # 0 top left .. 1 bottom right
			if shade > 0.55 + _bayer(x, y) * 0.3:
				col = lo
			if d.length() > r - 1.0:
				col = edge
			_px(x, y, col)


func _box(r: Rect2i, hi: Color, lo: Color, edge: Color) -> void:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var col := hi
			var fy := float(y - r.position.y) / r.size.y
			if fy > 0.6 + _bayer(x, y) * 0.35:
				col = lo
			if x == r.position.x or y == r.position.y or x == r.end.x - 1 or y == r.end.y - 1:
				col = edge
			_px(x, y, col)


## The sandcastle from above: a square wall with battlements, a round tower
## on each corner, the round keep in the middle and her little flag on top.
func _castle() -> void:
	var c := Vector2i(CENTER)
	# shadow on the sand, down and to the right
	for y in range(c.y - 26, c.y + 34):
		for x in range(c.x - 34, c.x + 42):
			if _bayer(x, y) < 0.6 and abs(x - c.x - 4) < 37 and abs(y - c.y - 4) < 30:
				_px(x, y, SHADOW)
	_box(Rect2i(c.x - 32, c.y - 25, 64, 50), CASTLE_MID, CASTLE_LO, CASTLE_EDGE)
	# battlements: notches along the top of the wall
	for x in range(c.x - 30, c.x + 30, 4):
		for y in [c.y - 24, c.y + 23]:
			_px(x, y, CASTLE_HI); _px(x + 1, y, CASTLE_HI)
	for y in range(c.y - 23, c.y + 23, 4):
		for x in [c.x - 31, c.x + 30]:
			_px(x, y, CASTLE_HI); _px(x, y + 1, CASTLE_HI)
	# the courtyard, a step down inside the walls
	for y in range(c.y - 19, c.y + 19):
		for x in range(c.x - 26, c.x + 26):
			_px(x, y, CASTLE_LO if _bayer(x, y) < 0.35 else CASTLE_MID.darkened(0.06))
	for corner in [Vector2(-32, -25), Vector2(32, -25), Vector2(-32, 25), Vector2(32, 25)]:
		var p: Vector2 = Vector2(c) + corner
		_disc(p, 10.5, CASTLE_HI, CASTLE_MID, CASTLE_EDGE)
		_disc(p, 5.5, CASTLE_MID, CASTLE_LO, CASTLE_EDGE)   # the tower's hollow top
	_disc(Vector2(c), 13.5, CASTLE_HI, CASTLE_MID, CASTLE_EDGE)
	_disc(Vector2(c) + Vector2(-1, -1), 7.5, CASTLE_HI, CASTLE_MID, CASTLE_MID)
	# her flag: a stick with a pink pennant
	for y in range(c.y - 12, c.y + 1):
		_px(c.x, y, Color8(110, 80, 50))
	for y in range(5):
		for x in range(6 - y):
			_px(c.x + 1 + x, c.y - 12 + y, Color8(242, 120, 160) if x < 4 - y else Color8(200, 80, 120))


# ------------------------------------------------------------ playing

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton or event is InputEventMouseMotion:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
				and _state == READY:
			_try_start(_board.get_local_mouse_position())
		get_viewport().set_input_as_handled()


func _try_start(p: Vector2) -> void:
	if p.distance_to(_pts[0]) > _hw + 4.0:
		Sound.play("ui_move")
		return
	Sound.play("ui_select")
	_mouse = _pts[0] if auto_speed > 0.0 else p
	_last_idx = 0
	_state = DIGGING
	_hint.text = "Dig all the way round! Stay inside the lines!"
	_dig_at(_mouse)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if Input.mouse_mode != Input.MOUSE_MODE_CONFINED_HIDDEN:
		# back from the pause menu (which grabs the mouse): put the spade back where it was
		Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN
		if _state == DIGGING:
			_board.get_viewport().warp_mouse(_mouse)
		_grace = 3
	var m := _board.get_local_mouse_position()
	if auto_speed > 0.0:
		m = _auto_step(delta)
	if _state == DIGGING:
		if _grace > 0:
			_grace -= 1
			if auto_speed <= 0.0:
				m = _mouse
		else:
			_trace(_mouse, m)
		if _state == DIGGING:
			_time_left -= delta
			_clock.text = "%d" % ceili(maxf(_time_left, 0.0))
			if _time_left <= 0.0:
				_lose(false)
	if _state == DIGGING or _state == READY:
		_mouse = m
	if _dig_dirty:
		_dig_tex.update(_dig)
		_dig_dirty = false
	_board.queue_redraw()


## Walk the spade from a to b a pixel at a time, so a fast flick can't jump a line.
func _trace(a: Vector2, b: Vector2) -> void:
	var steps := maxi(1, ceili(a.distance_to(b)))
	for s in range(1, steps + 1):
		var p := a.lerp(b, float(s) / steps)
		var hit := _dist_to_track(p, _last_idx, 12)
		if hit.x > _hw:
			_mouse = p
			_lose(true)
			return
		_last_idx = int(hit.y)
		var bin := _bin_of[_last_idx]
		if not _visited[bin]:
			_visited[bin] = true
			_left -= 1
		_dig_at(p)
		_dug_since_sound += a.distance_to(b) / steps
	if _dug_since_sound > 14.0:
		_dug_since_sound = 0.0
		Sound.play("shell_dig", 0.2, -10.0)
	if _left <= 0:
		_mouse = b
		_win()


## Scoop out wet sand round the spade (only inside the track).
func _dig_at(p: Vector2) -> void:
	var r := maxf(2.5, _hw - 3.0)
	for y in range(int(p.y - r), int(p.y + r) + 1):
		for x in range(int(p.x - r), int(p.x + r) + 1):
			if not _inside(x, y) or Vector2(x + 0.5, y + 0.5).distance_to(p) > r:
				continue
			var deep := Vector2(x + 0.5, y + 0.5).distance_to(p) < r - 2.0
			_dig.set_pixel(x, y, WET_LO if deep and _bayer(x, y) < 0.7 else WET_HI)
	_dig_dirty = true


func _win() -> void:
	_state = DONE
	var last := _round == ROUNDS - 1
	_hint.text = ""
	_title.text = "The moat's finished!" if last else "Round clear!"
	Sound.play("splash", 0.0, -6.0)
	# the sea runs in round the moat from the flag
	var per := SAMPLES / 24
	for k in 24:
		if not is_inside_tree():
			return
		for i in range(k * per, (k + 1) * per):
			_flood(_pts[i])
		_dig_tex.update(_dig)
		await get_tree().create_timer(0.03, false).timeout
	Sound.play("pickup", 0.0, -4.0)
	await _wait(1.2)
	_round_over.emit(true)


func _flood(c: Vector2) -> void:
	var r := _hw
	for y in range(int(c.y - r), int(c.y + r) + 1):
		for x in range(int(c.x - r), int(c.x + r) + 1):
			if not _inside(x, y) or _dig.get_pixel(x, y).a == 0.0:
				continue
			var hi := (x + y + int(_t * 4.0)) % 7 == 0 or _bayer(x, y) > 0.8
			_dig.set_pixel(x, y, WATER_HI if hi else WATER_LO)


## wall: he touched a line (the wall caves in). Otherwise the time ran out.
func _lose(wall: bool) -> void:
	_state = DONE
	Sound.play("wrong_buzz")
	if wall:
		_cave_at = _mouse
		_title.text = "The wall caved in!"
	else:
		_title.text = "The tide came in!"
		for k in 20:
			if not is_inside_tree():
				return
			_wash = (k + 1) / 20.0
			await get_tree().create_timer(0.04, false).timeout
	_hint.text = ""
	await _wait(1.6)
	_round_over.emit(false)


func _wait(s: float) -> void:
	if is_inside_tree():
		await get_tree().create_timer(s, false).timeout


## Dev autopilot: follows the middle of the track with a little wobble.
func _auto_step(delta: float) -> Vector2:
	if _state == READY:
		_try_start(_pts[0])
		return _pts[0]
	if _state != DIGGING:
		return _mouse
	_auto_s = minf(_auto_s + auto_speed * delta, _length + 4.0)
	var s := fmod(_auto_s, _length)
	var i := _cum.bsearch(s) - 1
	i = clampi(i, 0, SAMPLES - 1)
	var a := _pts[i]
	var b := _pts[(i + 1) % SAMPLES]
	var seg := maxf(0.001, _cum[i + 1] - _cum[i])
	var p := a.lerp(b, (s - _cum[i]) / seg)
	var n := (b - a).orthogonal().normalized()
	var off := sin(_auto_s * 0.05) * _hw * 0.45
	if _round == auto_fail_round and _auto_s > _length * 0.4:
		off = _hw + 4.0   # veer off through the wall
	return p + n * off


func _draw_board() -> void:
	if _bg_tex == null:
		return
	_board.draw_texture(_bg_tex, Vector2.ZERO)
	_board.draw_texture(_dig_tex, Vector2.ZERO)
	# the start flag (pulses until he starts)
	var f := _pts[0].floor()
	if _state == READY:
		var on := fmod(floor(_t * 3.0), 2.0) == 0.0
		_ring(f, _hw + 3.0, Color(1, 1, 1, 0.9 if on else 0.4))
	_board.draw_rect(Rect2(f + Vector2(0, -12), Vector2(1, 13)), Color8(110, 80, 50))
	for y in 4:
		_board.draw_rect(Rect2(f + Vector2(1, -12 + y), Vector2(5 - y, 1)), Color8(230, 70, 60))
	# where the wall caved in: a slump of dry sand across the line
	if _cave_at != Vector2.INF:
		var cv := _cave_at.floor()
		for y in range(-6, 7):
			for x in range(-6, 7):
				if Vector2(x, y).length() <= 5.5 + sin(x * 1.7 + y) * 0.8:
					var c := SAND_HI if _bayer(int(cv.x) + x, int(cv.y) + y) > 0.35 else CASTLE_LO
					_board.draw_rect(Rect2(cv + Vector2(x, y), Vector2(1, 1)), c)
		for r in [11.0, 12.0]:
			_ring(cv, r, Color8(220, 60, 50))
	# the tide washing over after a time-out
	if _wash > 0.0:
		var top := H - _wash * H
		_board.draw_rect(Rect2(0, top, W, H - top), Color(WATER_LO, 0.7))
		for x in range(0, W, 6):
			_board.draw_rect(Rect2(x, top - 1 + (x / 6) % 2, 4, 1), Color(1, 1, 1, 0.8))
	# the tide bar
	var frac := 0.0
	if _state != READY:
		frac = clampf(1.0 - _time_left / float(TIME[_round]), 0.0, 1.0)
	var bar := Rect2(140, 257, 220, 7)
	_board.draw_rect(bar.grow(1), Color8(90, 62, 36))
	_board.draw_rect(bar, Color8(236, 214, 164))
	_board.draw_rect(Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), WATER_LO)
	_board.draw_string(DialogueBox.HUD_FONT, Vector2(108, 264), "TIDE", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color8(90, 62, 36))
	# the spade (the mouse pointer): its blade's tip is where you dig
	var m := _mouse.floor()
	var ink := Color8(40, 50, 70)
	_board.draw_rect(Rect2(m + Vector2(-1, -16), Vector2(4, 12)), ink)                    # outline
	_board.draw_rect(Rect2(m + Vector2(-3, -17), Vector2(8, 3)), ink)
	_board.draw_rect(Rect2(m + Vector2(-4, -6), Vector2(10, 7)), ink)
	_board.draw_rect(Rect2(m + Vector2(-2, 1), Vector2(6, 2)), ink)
	_board.draw_rect(Rect2(m + Vector2(0, -15), Vector2(2, 10)), Color8(176, 112, 60))    # handle
	_board.draw_rect(Rect2(m + Vector2(-2, -16), Vector2(6, 1)), Color8(230, 80, 70))     # grip
	_board.draw_rect(Rect2(m + Vector2(-3, -5), Vector2(8, 5)), Color8(60, 140, 220))     # blade
	_board.draw_rect(Rect2(m + Vector2(-1, 0), Vector2(4, 2)), Color8(60, 140, 220))
	_board.draw_rect(Rect2(m + Vector2(-3, -5), Vector2(2, 2)), Color8(150, 200, 245))    # shine
	_board.draw_rect(Rect2(m, Vector2(1, 1)), Color(1, 1, 1))                             # the tip


## A one-pixel ring of little squares.
func _ring(c: Vector2, r: float, col: Color) -> void:
	var n := int(r * 2.0)
	for k in n:
		var a := TAU * k / n
		_board.draw_rect(Rect2((c + Vector2(cos(a), sin(a)) * r).floor(), Vector2(1, 1)), col)
