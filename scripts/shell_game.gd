class_name ShellGame
extends Node3D
## The goldfish's shell game: three half coconut shells on an upturned crate,
## the gold sea shell under one of them. Watch it go under, follow the
## shuffle, then pick (A/D or the arrow keys, E/Space/Enter to choose).
## Win three rounds in a row; one wrong pick and the game is over.
##
## Played from the dialogue file with "@ shell_game", which switches on the
## flag won_shell_game if all three rounds were won (see cues.gd).
##
## Local layout: the goldfish stands behind the crate (-Z), Joshpyn in front (+Z).

signal _picked(slot: int)

const ROUNDS := 3
## Per round: how many swaps, and seconds per swap (faster every round).
## The last round is the hardest (Tenzin, v.0039: it used to feel easier than round 2).
const SWAPS := [6, 9, 12]
const SWAP_TIME := [0.38, 0.27, 0.22]
## Chance a swap moves the coconut hiding the shell (more = harder to follow).
const SHELL_SWAP_CHANCE := [0.5, 0.6, 0.7]
## Chance a swap is a quick one (QUICK_SCALE of the normal time).
const QUICK_CHANCE := [0.0, 0.3, 0.4]
const QUICK_SCALE := 0.7
const SLOT_X := [-0.27, 0.0, 0.27]
const TOP := 0.52     # crate top height
const LIFT := 0.2

var cups: Array[Node3D] = []    # cups[slot] = the coconut sitting in that slot
var shell_cup: Node3D           # the coconut hiding the shell
var picking := false
var sel := 1
var _shell: MeshInstance3D
var _arrow: MeshInstance3D
var _cam: Camera3D
var _hud: Label
var _hint: Label
var _layer: CanvasLayer
var _t := 0.0
var _prev_cam: Camera3D


func _ready() -> void:
	_build_crate()
	var coconut_tex: Texture2D = load("res://assets/env/beach-day_coconut.png")
	for i in 3:
		var cup := Node3D.new()
		cup.name = "Coconut%d" % i
		var mi := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = 0.11
		sph.height = 0.11
		sph.is_hemisphere = true
		sph.radial_segments = 8
		sph.rings = 3
		mi.mesh = sph
		mi.material_override = _ps1(Color(0.62, 0.42, 0.26), coconut_tex)
		cup.add_child(mi)
		# the dark cut rim of the shell
		var rim := MeshInstance3D.new()
		var tor := TorusMesh.new()
		tor.inner_radius = 0.095
		tor.outer_radius = 0.115
		tor.rings = 8
		tor.ring_segments = 3
		rim.mesh = tor
		rim.position.y = 0.004
		rim.material_override = _ps1(Color(0.3, 0.19, 0.11))
		cup.add_child(rim)
		add_child(cup)
		cup.position = Vector3(SLOT_X[i], TOP, 0)
		cups.append(cup)
	_shell = GoldShell.make(0.85)
	_shell.position = Vector3(0, TOP, 0)
	_shell.rotation.y = PI
	_shell.hide()
	add_child(_shell)
	# the pointer over the coconut you're choosing
	_arrow = MeshInstance3D.new()
	var pr := PrismMesh.new()
	pr.size = Vector3(0.08, 0.08, 0.03)
	_arrow.mesh = pr
	_arrow.rotation.z = PI
	_arrow.material_override = _ps1(Color(1.0, 0.85, 0.3))
	_arrow.hide()
	add_child(_arrow)
	_cam = Camera3D.new()
	_cam.fov = 50.0
	_cam.near = 0.05
	add_child(_cam)
	_build_hud()


func _ps1(col: Color, tex: Texture2D = null) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PS1Materials.CUTOUT
	m.set_shader_parameter("albedo_color", col)
	if tex:
		m.set_shader_parameter("albedo_tex", tex)
		m.set_shader_parameter("has_albedo_tex", true)
	return m


func _build_crate() -> void:
	var wood: Texture2D = load("res://assets/env/beach-day_stairwood.png")
	var crate := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.95, TOP - 0.02, 0.5)
	crate.mesh = b
	crate.position.y = (TOP - 0.02) / 2.0
	crate.material_override = _ps1(Color(0.85, 0.72, 0.55), wood)
	add_child(crate)
	var top := MeshInstance3D.new()
	var tb := BoxMesh.new()
	tb.size = Vector3(1.0, 0.02, 0.55)
	top.mesh = tb
	top.position.y = TOP - 0.01
	top.material_override = _ps1(Color(0.72, 0.56, 0.4), wood)
	add_child(top)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.0, TOP, 0.55)
	cs.shape = shape
	cs.position.y = TOP / 2.0
	body.add_child(cs)
	add_child(body)


func _build_hud() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 5
	add_child(_layer)
	_hud = Label.new()
	_hud.position = Vector2(0, 10)
	_hud.size = Vector2(480, 20)
	_hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hud.add_theme_font_override("font", DialogueBox.TEXT_FONT)
	_hud.add_theme_font_size_override("font_size", 16)
	_hud.add_theme_color_override("font_color", Color(1, 0.88, 0.5))
	_hud.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	_layer.add_child(_hud)
	_hint = Label.new()
	_hint.position = Vector2(0, 246)
	_hint.size = Vector2(480, 16)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.add_theme_font_override("font", DialogueBox.HUD_FONT)
	_hint.add_theme_font_size_override("font_size", 11)
	_hint.add_theme_color_override("font_color", Color(0.95, 0.92, 0.85))
	_hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	_layer.add_child(_hint)
	_layer.visible = false


## Plays the whole game. Returns true if all three rounds were won in a row.
func play() -> bool:
	_prev_cam = get_viewport().get_camera_3d()
	# over the crate from Joshpyn's side, the goldfish looming behind
	_cam.global_position = global_transform * Vector3(0.0, 1.3, 1.45)
	_cam.look_at(global_transform * Vector3(0, 0.78, -0.3), Vector3.UP)

	_cam.make_current()
	_layer.visible = true
	var won := true
	for r in ROUNDS:
		_hud.text = "Round %d of %d" % [r + 1, ROUNDS]
		_hint.text = "Watch the shell..."
		await _wait(0.6)
		# the shell stays under whichever coconut it ended the last round in
		# (the first time ever: the middle one), so it never jumps about
		if shell_cup == null:
			shell_cup = cups[1]
		await _lift(shell_cup, true)
		await _wait(0.7)
		await _lower(shell_cup)
		_shell.hide()
		await _wait(0.3)
		_hint.text = "Keep your eye on it!"
		for s in SWAPS[r]:
			var a := randi() % 3
			if randf() < SHELL_SWAP_CHANCE[r]:
				a = cups.find(shell_cup)
			var b := (a + 1 + randi() % 2) % 3
			# rounds 2 and 3: some swaps are quicker still
			var t: float = SWAP_TIME[r] * (QUICK_SCALE if randf() < QUICK_CHANCE[r] else 1.0)
			await _swap(a, b, t)
		# pick one
		_hint.text = "A/D or arrows to choose, E to pick"
		sel = 1
		picking = true
		_arrow.show()
		var pick: int = await _picked
		picking = false
		_arrow.hide()
		_hint.text = ""
		var right := cups[pick] == shell_cup
		await _lift(cups[pick], right)
		if right:
			Sound.play("pickup", 0.0, -4.0)
			_hud.text = "Right!" if r < ROUNDS - 1 else "Three in a row!"
			await _wait(1.0)
			await _lower(cups[pick])
			_shell.hide()
		else:
			Sound.play("wrong_buzz")
			_hud.text = "Wrong!"
			await _wait(0.5)
			await _lift(shell_cup, true)   # there it was
			await _wait(1.0)
			await _lower(cups[pick])
			await _lower(shell_cup)
			_shell.hide()
			won = false
			break
	_layer.visible = false
	if _prev_cam:
		_prev_cam.make_current()
	return won


## For the dev autopilot: the slot the shell is really under.
func answer() -> int:
	return cups.find(shell_cup)


## Pick a slot (the dev autopilot calls this; players use the keys).
func pick(slot: int) -> void:
	if picking:
		Sound.play("ui_select")
		_picked.emit(slot)


func _unhandled_input(event: InputEvent) -> void:
	if not picking:
		return
	if event.is_action_pressed("move_left") or event.is_action_pressed("ui_left") or event.is_action_pressed("cam_left"):
		sel = (sel + 2) % 3
		Sound.play("ui_move")
	elif event.is_action_pressed("move_right") or event.is_action_pressed("ui_right") or event.is_action_pressed("cam_right"):
		sel = (sel + 1) % 3
		Sound.play("ui_move")
	elif event is InputEventKey and event.pressed and event.keycode >= KEY_1 and event.keycode <= KEY_3:
		sel = event.keycode - KEY_1
		pick(sel)
	elif event.is_action_pressed("advance") or event.is_action_pressed("interact"):
		pick(sel)
	else:
		return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_t += delta
	if _arrow.visible:
		var bob := 0.03 if fmod(floor(_t * 4.0), 2.0) == 0.0 else 0.0
		_arrow.position = Vector3(SLOT_X[sel], TOP + 0.26 + bob, 0)


func _wait(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


## Lift a coconut (stepped, 15 fps). show_shell: the shell is under it.
func _lift(cup: Node3D, show_shell: bool) -> void:
	if show_shell:
		_shell.position = Vector3(cup.position.x, TOP, cup.position.z)
		_shell.show()
	Sound.play("coconut_clack", 0.1, -4.0)
	for k in [0.35, 0.7, 1.0]:
		cup.position.y = TOP + LIFT * k
		cup.rotation.x = deg_to_rad(-25.0 * k)
		await _wait(1.0 / 15.0)


func _lower(cup: Node3D) -> void:
	for k in [0.7, 0.35, 0.0]:
		cup.position.y = TOP + LIFT * k
		cup.rotation.x = deg_to_rad(-25.0 * k)
		await _wait(1.0 / 15.0)
	Sound.play("coconut_clack", 0.1, -6.0)


## Two coconuts trade places: one slides round the front, the other round the back.
func _swap(a: int, b: int, secs: float) -> void:
	var ca := cups[a]
	var cb := cups[b]
	var xa: float = SLOT_X[a]
	var xb: float = SLOT_X[b]
	var steps := maxi(3, int(secs * 15.0))
	Sound.play("shell_slide", 0.15, -6.0)
	for i in range(1, steps + 1):
		var k := float(i) / steps
		var z := sin(k * PI) * 0.12
		ca.position = Vector3(lerpf(xa, xb, k), TOP, z)
		cb.position = Vector3(lerpf(xb, xa, k), TOP, -z)
		await _wait(secs / steps)
	cups[a] = cb
	cups[b] = ca
