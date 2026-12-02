class_name FishingGame
extends CanvasLayer
## The fishing minigame (daytime Lone Cove, with the fisherman's spare rod).
## The 3D beach stays on screen; this draws the meters over it.
##
##   1. CAST     a power bar swings up and down: press Space (or E / Enter / click)
##               to cast. A longer cast lands in deeper water, where the rare
##               fish are a little more likely (Fish.pick).
##   2. WAIT     the float bobs. Nibbles are just nibbles.
##   3. BITE     "!" over Joshpyn: press within BITE_WINDOW seconds or it's gone.
##   4. REEL     a tall meter of water with a fish in it, swimming up and down.
##               HOLD Space (or E / Enter / the mouse button) to lift the net,
##               let go and it sinks. Keep the fish inside the net to fill the
##               catch bar on the right; when the fish is outside it drains.
##               Full = caught, empty = it got away.
##   5. RESULT   the catch card. The fisherman buys every catch for its beads
##               (Fish.LIST). Space = cast again, Q = put the rod down.
##
## Played from the dialogue file with "@ fishing" (see beach_day_area.gd).
## play() returns when Joshpyn puts the rod down.
##
## TUNING: the constants just below, and each fish's diff / moves in fish.gd.

## Seconds the result card ignores Space after a catch (or a miss), so a player still
## mashing from the reel can read what they caught before casting again.
const RESULT_LOCK := 1.4
## Seconds the "!" stays up before the fish lets go.
const BITE_WINDOW := 1.1
## Seconds before a bite (random between these).
const WAIT_MIN := 1.4
const WAIT_MAX := 4.2
## Height of the net, in meter pixels (the water column is TRACK_H tall).
const NET_H := 44.0
## Lifting the net (holding) and letting it sink: pixels per second per second.
const NET_LIFT := 560.0
const NET_SINK := 430.0
## How hard it bounces off the bottom (0 = thud, 1 = full bounce).
const NET_BOUNCE := 0.45
## Catch bar: start, fill per second while the fish is in the net, drain per
## second while it isn't (plus a bit more for harder fish).
const CATCH_START := 0.3
const CATCH_FILL := 0.14
const CATCH_DRAIN := 0.11
const CATCH_DRAIN_PER_DIFF := 0.0011

const W := 480
const H := 270
## The catch card (the result board in the middle of the screen).
const CARD := Rect2(126, 52, 228, 160)
## The meter: a water column on the right of the screen.
const TRACK_X := 404.0
const TRACK_Y := 40.0
const TRACK_W := 26.0
const TRACK_H := 188.0
const BAR_X := 436.0   # the catch bar beside it
const BAR_W := 7.0

const WOOD_HI := Color8(170, 120, 70)
const WOOD_LO := Color8(120, 80, 46)
const WOOD_EDGE := Color8(60, 38, 22)
## Corner rounding in screen pixels (stepped, see PixelUI): the wooden boards,
## and the water / gauges set into them.
const FRAME_R := 6
const INNER_R := 3
const WATER_TOP := Color8(70, 150, 190)
const WATER_BOT := Color8(26, 62, 104)
const SAND := Color8(214, 188, 132)
const SAND_LO := Color8(184, 154, 100)
const KELP := Color8(60, 120, 70)
const NET_COL := Color8(244, 214, 120)
const NET_FILL := Color(1.0, 0.86, 0.45, 0.28)
const NET_HOT := Color(0.55, 1.0, 0.6, 0.38)

## Where the float lands: this far out from Joshpyn (metres), weakest to strongest cast.
const CAST_NEAR := 3.0
const CAST_FAR := 9.0

## Set by the area before play().
var line: FishingLine          # the line on Joshpyn's rod (its float goes in the sea)
var cast_from: Vector3         # Joshpyn's feet
var cast_dir := Vector3.FORWARD
var sea_y := -0.35
var cam: Camera3D              # for putting the "!" over his head
var head: Node3D               # (his model)
var model: CharacterModel      # plays "rod" / "reel"

## Dev autopilot (--fish-auto=skill[,fish_id]): plays by itself. skill 0..1.
var auto_skill := -1.0
var auto_fish := ""

signal _next(result: Variant)

enum { IDLE, CAST, FLYING, WAIT, BITE, REEL, RESULT }
var _state := IDLE
var _t := 0.0
var _rng := RandomNumberGenerator.new()

var _power := 0.0
var _power_t := 0.0
var _wait_left := 0.0
var _nibble := 0.0
var _bite_left := 0.0
var _float_spot := Vector3.ZERO

var _fish: Dictionary = {}
var _fish_y := 0.0         # middle of the fish, 0 = top of the water, TRACK_H = bottom
var _fish_v := 0.0
var _fish_target := -1.0
var _fish_ease := 20.0
var _net_y := 0.0          # top of the net
var _net_v := 0.0
var _catch := 0.0
var _in_net := false
var _reel_tick := 0.0
var _shake := 0.0
var _acc := 0.0            # fixed-step accumulator (the fish is stepped at 60 Hz)

var _card_new := false
var _result_at := 0.0
var _card_got := false

var _board: Control
var _title: Label
var _hint: Label
var _card_name: Label
var _card_beads: Label
var _card_text: Label


func _ready() -> void:
	layer = 6
	visible = false
	_rng.randomize()
	_board = Control.new()
	_board.set_anchors_preset(Control.PRESET_FULL_RECT)
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.draw.connect(_draw)
	add_child(_board)
	# Readable text (Tenzin, v.0043): only sizes that land on whole screen pixels:
	# Press Start at 8 (1x) / 16 (2x) for headings, Pixelify at 11 for sentences
	# (smaller sizes smeared its letters), with a dark outline over the bright sea.
	_title = _label(Vector2(0, 8), 16, Color(1, 0.96, 0.84), DialogueBox.NAME_FONT)
	_hint = _label(Vector2(0, 246), 11, Color(1, 1, 0.95), DialogueBox.TEXT_FONT)
	_card_name = _label(Vector2(CARD.position.x + 8, CARD.position.y + 62), 8, Color(1, 0.96, 0.84), DialogueBox.NAME_FONT)
	_card_beads = _label(Vector2(CARD.position.x + 8, CARD.position.y + 76), 11, Color(0.75, 1.0, 0.7), DialogueBox.TEXT_FONT)
	_card_text = _label(Vector2(CARD.position.x + 8, CARD.position.y + 92), 11, Color(0.96, 0.94, 0.88), DialogueBox.TEXT_FONT)
	for l: Label in [_card_name, _card_beads, _card_text]:
		l.size.x = CARD.size.x - 16
	_card_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_text.size.y = 40
	_card_text.add_theme_constant_override("line_spacing", 1)


func _label(pos: Vector2, size: int, col: Color, font: Font) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = Vector2(W, 18)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0.06, 0.1, 0.16))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.1, 0.16))
	l.add_theme_constant_override("outline_size", 2 if size >= 11 else 0)
	add_child(l)
	return l


## Fishes until he puts the rod down. Returns the ids of everything caught.
func play() -> Array[String]:
	visible = true
	var caught: Array[String] = []
	while is_inside_tree():
		# 1. cast
		_state = CAST
		_power_t = _rng.randf() * 2.0
		_title.text = "Cast!"
		_hint.text = "Press Space when the bar's high for a long cast"
		_set_card(false)
		line.cast_out = false
		model.play_anim("rod")
		await _next
		if not is_inside_tree():
			break
		await _fly_float()
		if not is_inside_tree():
			break
		# 2. wait for a bite
		_state = WAIT
		_title.text = ""
		_hint.text = "Wait for a bite..."
		_wait_left = _rng.randf_range(WAIT_MIN, WAIT_MAX)
		_nibble = _rng.randf_range(0.5, 1.2)
		await _next
		# 3. the bite: be quick
		_state = BITE
		_bite_left = BITE_WINDOW
		_hint.text = "Press Space!"
		Sound.play("fish_bite")
		var hooked: bool = await _next
		var got := false
		if hooked:
			_fish = Fish.by_id(auto_fish) if auto_fish != "" else Fish.pick(_power, _rng)
			got = await _reel()
		else:
			_fish = {}
			_title.text = "Too slow!"
			Sound.play("fish_escape")
		# 4. the result
		line.cast_out = false
		line.dip = 0.0
		model.play_anim("rod")
		if got:
			caught.append(String(_fish.id))
			var key := "fish_" + String(_fish.id)
			_card_new = int(GameState.flags.get(key, 0)) == 0
			GameState.flags[key] = int(GameState.flags.get(key, 0)) + 1
			GameState.flags["fish_caught"] = int(GameState.flags.get("fish_caught", 0)) + 1
			GameState.earn_beads(int(_fish.beads))
			Sound.play("fish_caught")
			_title.text = "Caught it!"
		elif hooked:
			_title.text = "It got away..."
			Sound.play("fish_escape")
		_card_got = got
		_set_card(got)
		_result_at = _t
		_state = RESULT
		_hint.text = ""   # the keys show once RESULT_LOCK is up (see _process)
		var again: bool = await _next
		if not again:
			break
	_state = IDLE
	visible = false
	_set_card(false)
	return caught


func _set_card(on: bool) -> void:
	_card_name.visible = on
	_card_beads.visible = on
	_card_text.visible = on
	if on:
		_card_name.text = String(_fish.name) + ("   New!" if _card_new else "")
		_card_beads.text = "The fisherman pays %d bead%s" % [_fish.beads, "" if int(_fish.beads) == 1 else "s"]
		_card_text.text = String(_fish.text)
	_board.queue_redraw()


## The float sails out in an arc to where the cast lands.
func _fly_float() -> void:
	_state = FLYING
	Sound.play("fish_cast")
	var d := cast_dir
	d.y = 0
	d = d.normalized()
	_float_spot = cast_from + d * lerpf(CAST_NEAR, CAST_FAR, _power)
	_float_spot.y = sea_y
	var start := line.tip.global_position
	line.cast_out = true
	line.in_air = true
	var dur := 0.45 + _power * 0.3
	var t := 0.0
	while t < dur and is_inside_tree():
		t += get_process_delta_time()
		var k := clampf(t / dur, 0, 1)
		var p := start.lerp(_float_spot, k)
		p.y += sin(k * PI) * (1.2 + _power * 1.5)
		line.float_at = p
		await get_tree().process_frame
	line.in_air = false
	line.float_at = _float_spot
	Sound.play("fish_plop", 0.1)


func _reel() -> bool:
	_state = REEL
	_title.text = ""
	_hint.text = "Hold Space to lift the net. Keep the fish in it!"
	_fish_y = TRACK_H * 0.75
	_fish_v = 0.0
	_fish_target = -1.0
	_net_y = TRACK_H - NET_H
	_net_v = 0.0
	_catch = CATCH_START
	_acc = 0.0
	model.play_anim("reel")
	print("fishing: hooked %s (diff %d, %s)" % [_fish.name, _fish.diff, _fish.moves])
	var got: bool = await _next
	return got


# ------------------------------------------------------------ input

func _pressed(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		return event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	return event.is_action_pressed("advance") or event.is_action_pressed("jump") or event.is_action_pressed("interact")


func _held() -> bool:
	if auto_skill >= 0.0:
		return _auto_hold()
	return Input.is_action_pressed("advance") or Input.is_action_pressed("jump") \
		or Input.is_action_pressed("interact") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


func _input(event: InputEvent) -> void:
	if not visible or get_tree().paused:
		return
	if event.is_action_pressed("pause"):
		return   # the pause menu still opens
	if event is InputEventMouseMotion:
		return
	var press := _pressed(event)
	match _state:
		CAST:
			if press:
				_power = _power_value()
				Sound.play("ui_select")
				_next.emit(null)
		BITE:
			if press:
				_next.emit(true)
		RESULT:
			if _t - _result_at < RESULT_LOCK:
				pass   # still reading the card
			elif press:
				_next.emit(true)
			elif event is InputEventKey and event.pressed and not event.echo \
					and (event as InputEventKey).physical_keycode in [KEY_Q, KEY_BACKSPACE]:
				Sound.play("ui_move")
				_next.emit(false)
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()   # nothing reaches Joshpyn (no jumping)


func _power_value() -> float:
	# up and down, a little faster at the bottom than the top
	return 1.0 - absf(fmod(_power_t * 0.9, 2.0) - 1.0)


# ------------------------------------------------------------ every frame

func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_shake = maxf(0.0, _shake - delta * 4.0)
	match _state:
		CAST:
			_power_t += delta
			if auto_skill >= 0.0 and _power_value() > 0.6 + auto_skill * 0.35:
				_power = _power_value()
				_next.emit(null)
		WAIT:
			_wait_left -= delta
			_nibble -= delta
			line.dip = 0.0
			if _nibble < 0.0:   # a nibble: the float twitches
				line.dip = 0.03
				if _nibble < -0.12:
					_nibble = _rng.randf_range(0.6, 1.4)
					Sound.play("fish_plop", 0.3, -14.0)
			if _wait_left <= 0.0:
				_next.emit(null)
		BITE:
			_bite_left -= delta
			line.dip = 0.09 + sin(_t * 30.0) * 0.02
			if auto_skill >= 0.0 and _bite_left < BITE_WINDOW - 0.35:
				_next.emit(true)
			elif _bite_left <= 0.0:
				_next.emit(false)
		REEL:
			_acc += delta
			while _acc >= 1.0 / 60.0 and _state == REEL:
				_acc -= 1.0 / 60.0
				_step_reel(1.0 / 60.0)
		RESULT:
			if _hint.text == "" and _t - _result_at >= RESULT_LOCK:
				_hint.text = "Space: cast again      Q: put the rod down"
			if auto_skill >= 0.0 and _t - _result_at > 2.5:
				auto_skill = -1.0   # the autopilot plays one fish, then stops
				_next.emit(false)
	_board.queue_redraw()


func _step_reel(dt: float) -> void:
	_step_fish()
	# the net: lift while held, sink when let go, bounce off the bottom
	var holding := _held()
	_net_v += (-NET_LIFT if holding else NET_SINK) * dt
	_net_v = clampf(_net_v, -300.0, 300.0)
	_net_y += _net_v * dt
	if _net_y < 0.0:
		_net_y = 0.0
		_net_v = 0.0
	elif _net_y > TRACK_H - NET_H:
		_net_y = TRACK_H - NET_H
		_net_v = -_net_v * NET_BOUNCE if absf(_net_v) > 40.0 else 0.0
	_in_net = _fish_y >= _net_y and _fish_y <= _net_y + NET_H
	if _in_net:
		_catch += CATCH_FILL * dt
		_reel_tick -= dt
		if _reel_tick <= 0.0:
			_reel_tick = 0.09
			if is_inside_tree():
				Sound.play("fish_reel", 0.15, -10.0)
	else:
		_catch -= (CATCH_DRAIN + float(_fish.diff) * CATCH_DRAIN_PER_DIFF) * dt
		_shake = 1.0
	# the float in the sea follows the fish about a bit
	var side := Vector3(-cast_dir.z, 0, cast_dir.x).normalized()
	line.float_at = _float_spot + side * (_fish_y / TRACK_H - 0.5) * 1.2 + Vector3(sin(_t * 7.0) * 0.05, 0, 0)
	line.dip = 0.04 + (0.05 if not _in_net else 0.0)
	if _catch >= 1.0:
		_catch = 1.0
		_state = IDLE
		_next.emit(true)
	elif _catch <= 0.0:
		_catch = 0.0
		_state = IDLE
		_next.emit(false)


## The fish's swimming, one 60 Hz step. Harder fish pick new places to swim to
## more often, swim further and get there faster.
func _step_fish() -> void:
	var diff := float(_fish.diff)
	var moves := String(_fish.moves)
	var chance := diff / 1500.0
	match moves:
		"darting": chance *= 1.3
		"calm": chance *= 0.6
	if _fish_target < 0.0 or _rng.randf() < chance:
		var reach := TRACK_H * (0.2 + diff / 100.0 * 0.6)
		var to := _fish_y + _rng.randf_range(-reach, reach)
		match moves:
			"sinker": to = lerpf(to, TRACK_H, 0.2)
			"floater": to = lerpf(to, 0.0, 0.2)
			"wobbly":
				if _rng.randf() < 0.5:
					to = _fish_y + _rng.randf_range(-24.0, 24.0)
		_fish_target = clampf(to, 6.0, TRACK_H - 6.0)
		_fish_ease = _rng.randf_range(8.0, 24.0) + (100.0 - diff) * (0.65 if moves == "darting" else 0.8)
	var accel := (_fish_target - _fish_y) / _fish_ease
	_fish_v += (accel - _fish_v) / 5.0
	if moves == "wobbly":
		_fish_v += sin(_t * 13.0) * 0.12 * diff / 50.0
	_fish_y = clampf(_fish_y + _fish_v, 4.0, TRACK_H - 4.0)
	if absf(_fish_target - _fish_y) < 1.0:
		_fish_target = _fish_y if _rng.randf() < 0.5 else -1.0


## Autopilot: keep the net's middle on the fish, with a lazy reaction for low skill.
func _auto_hold() -> bool:
	var aim := _fish_y - NET_H * 0.5 + (1.0 - auto_skill) * 18.0 * sin(_t * 2.0)
	var lead := _net_y + _net_v * (0.18 - auto_skill * 0.08)
	return lead > aim


# ------------------------------------------------------------ drawing

static func _bayer(x: int, y: int) -> float:
	const M := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
	return (M[(y % 4) * 4 + (x % 4)] + 0.5) / 16.0


func _draw() -> void:
	var c := _board
	match _state:
		CAST:
			_draw_power(c)
		BITE:
			_draw_bang(c)
		REEL:
			_draw_meter(c)
		RESULT:
			if _card_got:
				_draw_card(c)


## The cast power: a wooden gauge on the right that fills and empties.
func _draw_power(c: Control) -> void:
	var x := TRACK_X
	var y := TRACK_Y + 40.0
	var h := TRACK_H - 60.0
	_frame(c, Rect2(x - 3, y - 3, TRACK_W + 6, h + 6))
	PixelUI.round_rect(c, Rect2(x, y, TRACK_W, h), Color8(30, 40, 52), INNER_R)
	var p := _power_value()
	var fill := roundf(h * p)
	for i in int(fill):
		var k := float(i) / h
		var col := Color8(236, 92, 64).lerp(Color8(250, 214, 90), clampf(k * 1.6, 0, 1)).lerp(Color8(120, 220, 110), clampf(k * 2.0 - 1.0, 0, 1))
		c.draw_rect(Rect2(x + 2, y + h - 1 - i, TRACK_W - 4, 1), col if (i % 6) != 0 else col.darkened(0.2))
	PixelUI.mask_corners(c, Rect2(x, y, TRACK_W, h), WOOD_LO, INNER_R)
	# notches
	for k in [0.25, 0.5, 0.75]:
		c.draw_rect(Rect2(x - 3, y + h * (1.0 - k), 4, 1), WOOD_EDGE)


## The "!" over Joshpyn's head.
func _draw_bang(c: Control) -> void:
	if cam == null or head == null:
		return
	var at := cam.unproject_position(head.global_position + Vector3(0, 1.75, 0))
	at = at.round() + Vector2(0, -roundf(absf(sin(_t * 14.0)) * 3.0))
	var r := Rect2(at - Vector2(7, 11), Vector2(14, 20))
	PixelUI.round_rect(c, r.grow(1), Color8(40, 20, 16), 5)
	PixelUI.round_rect(c, r, Color8(250, 236, 120), 4)
	c.draw_rect(Rect2(at + Vector2(-2, -8), Vector2(4, 10)), Color8(200, 50, 40))
	c.draw_rect(Rect2(at + Vector2(-2, 4), Vector2(4, 3)), Color8(200, 50, 40))


func _draw_meter(c: Control) -> void:
	var off := Vector2(roundf(sin(_t * 70.0) * _shake), 0)
	var x := TRACK_X + off.x
	var y := TRACK_Y
	_frame(c, Rect2(x - 3, y - 3, BAR_X + BAR_W - TRACK_X + 6, TRACK_H + 6))
	# the water, dithered from light at the top to deep at the bottom
	for row in int(TRACK_H):
		var k := float(row) / TRACK_H
		for col in range(0, int(TRACK_W), 2):
			var cc := WATER_TOP.lerp(WATER_BOT, roundf(k * 4.0 + (_bayer(col / 2, row) - 0.5)) / 4.0)
			c.draw_rect(Rect2(x + col, y + row, 2, 1), cc)
	# sand at the bottom and two kelp strands swaying
	c.draw_rect(Rect2(x, y + TRACK_H - 5, TRACK_W, 5), SAND)
	c.draw_rect(Rect2(x, y + TRACK_H - 2, TRACK_W, 2), SAND_LO)
	for kx in [5.0, 20.0]:
		for i in 16:
			var sway := roundf(sin(_t * 1.6 + i * 0.35 + kx) * (i / 8.0))
			c.draw_rect(Rect2(x + kx + sway, y + TRACK_H - 6 - i * 2, 2, 2), KELP if i % 3 else KELP.darkened(0.25))
	# a few bubbles rising
	for b in 4:
		var by := fposmod(-_t * (14.0 + b * 5.0) + b * 47.0, TRACK_H - 8.0)
		c.draw_rect(Rect2(x + 4 + b * 6 + roundf(sin(_t * 3.0 + b) * 1.5), y + by, 1, 1), Color(0.85, 0.95, 1, 0.8))
	# the net: a rope frame with a mesh, glowing green while the fish is in it
	var ny := roundf(y + _net_y)
	var nr := Rect2(x + 1, ny, TRACK_W - 2, NET_H)
	c.draw_rect(nr, NET_HOT if _in_net else NET_FILL)
	for i in range(0, int(NET_H), 5):
		c.draw_rect(Rect2(nr.position.x, ny + i, nr.size.x, 1), Color(NET_COL, 0.45))
	for i in range(2, int(nr.size.x), 5):
		c.draw_rect(Rect2(nr.position.x + i, ny, 1, NET_H), Color(NET_COL, 0.45))
	c.draw_rect(Rect2(nr.position.x, ny, nr.size.x, 2), NET_COL)
	c.draw_rect(Rect2(nr.position.x, ny + NET_H - 2, nr.size.x, 2), NET_COL)
	c.draw_rect(Rect2(nr.position.x, ny, 1, NET_H), NET_COL.darkened(0.2))
	c.draw_rect(Rect2(nr.end.x - 1, ny, 1, NET_H), NET_COL.darkened(0.2))
	# the fish: a dark shape (you don't see what it is until it's caught);
	# bigger shapes are the rarer ones
	Fish.draw_sprite(c, _fish, Vector2(x + TRACK_W * 0.5, roundf(y + _fish_y)), 1.0, _t, true)
	# round off the water's corners (the wood shows through)
	PixelUI.mask_corners(c, Rect2(x, y, TRACK_W, TRACK_H), WOOD_LO, INNER_R)
	# the catch bar
	var bx := BAR_X + off.x
	PixelUI.round_rect(c, Rect2(bx, y, BAR_W, TRACK_H), Color8(26, 22, 20), 3)
	var fill := roundf(TRACK_H * _catch)
	var fc := Color8(226, 80, 60).lerp(Color8(244, 200, 70), clampf(_catch * 2.0, 0, 1)).lerp(Color8(110, 210, 100), clampf(_catch * 2.0 - 1.0, 0, 1))
	c.draw_rect(Rect2(bx + 1, y + TRACK_H - fill, BAR_W - 2, fill), fc)
	c.draw_rect(Rect2(bx + 1, y + TRACK_H - fill, BAR_W - 2, 1), fc.lightened(0.35))
	PixelUI.mask_corners(c, Rect2(bx + 1, y + 1, BAR_W - 2, TRACK_H - 2), Color8(26, 22, 20), 2)


func _draw_card(c: Control) -> void:
	var r := CARD
	_frame(c, r)
	PixelUI.round_rect(c, r.grow(-3), Color8(34, 52, 70), INNER_R + 1)
	# the fish on a little patch of water
	var pool := Rect2(r.position.x + (r.size.x - 120) * 0.5, r.position.y + 10, 120, 46)
	PixelUI.round_rect(c, pool, Color8(52, 92, 120), 5)
	c.draw_rect(Rect2(pool.position.x, pool.position.y + 38, 120, 8), Color8(44, 80, 106))
	PixelUI.mask_corners(c, pool, Color8(34, 52, 70), 5)
	Fish.draw_sprite(c, _fish, Vector2(r.position.x + r.size.x * 0.5, r.position.y + 33), 3.0, _t)


## A wooden board with pixel-stepped round corners (PixelUI) and rope ties.
func _frame(c: Control, r: Rect2) -> void:
	PixelUI.wood_panel(c, r, FRAME_R, WOOD_HI, WOOD_LO, WOOD_EDGE)
