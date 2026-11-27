extends Node3D
## Night beach: sets up the imported beach (PS1 materials, collision, lights),
## runs the intro, conversations, item pickups and the story flags.

const DIALOGUE_FILE := "res://dialogue/beach_night.txt"

## Flags the dialogue file checks with needs:/sets: (e.g. has_phone).
var flags: Dictionary = {}
var inventory: Array[Dictionary] = []   # {name, description, icon}
var dialogue: DialogueScript
var busy := false

@onready var beach: Node3D = $Beach
@onready var player: Player = $Player
@onready var rig: Node3D = $CameraRig
@onready var fire_light: OmniLight3D = $FireLight
@onready var box: DialogueBox = $UI/DialogueBox
@onready var prompt_label: Label = $UI/Prompt
@onready var items_label: Label = $UI/Items
@onready var help_label: Label = $UI/Help
var showcase: ItemShowcase
var volume_panel: VolumePanel
@onready var fade: ColorRect = $UI/Fade
@onready var cues: Cues = $Cues
@onready var inv_screen: InventoryScreen = $UI/Inventory
@onready var footprints: Footprints = $Footprints

var _fire_base := 0.0
var _foam: Array[Node3D] = []
var _foam_z: Array[float] = []
var _t := 0.0

# Which parts of the beach .glb get collision.
const TRIMESH := ["sand", "wet_sand", "merged_rock", "merged_rock_moss", "merged_palm_trunk",
		"merged_cliff", "merged_cliff_grass", "stair_ramp", "merged_lifeguard_paint", "merged_torchwood"]
const CONVEX := ["castle_base", "castle_keep", "castle_tower", "chair_frame", "chair_sling",
		"umbrella_pole", "driftwood", "rowboat", "lifeguard_deck", "lifeguard_hut",
		"cooler", "cooler_lid", "sign_post", "sign_board"]
## Invisible walls (their own layer, so the camera ignores them)
const WALL_LAYER := 8
## Sea surface height, and how deep Joshpyn may wade before an invisible wall stops him
const SEA_Y := -0.35
const MAX_WADE_DEPTH := 0.45


func _ready() -> void:
	dialogue = DialogueScript.load_file(DIALOGUE_FILE)
	# moonlight comes from the moon in the sky shader (low over the sea, -Z)
	$Moon.basis = Basis.looking_at(Vector3(-0.25, -0.35, 1.0))
	_setup_beach()
	player.camera_rig = rig
	player.stepped.connect(footprints.add_print)
	_fire_base = fire_light.light_energy
	for f: Label in [prompt_label, items_label, help_label]:
		f.add_theme_font_override("font", DialogueBox.TEXT_FONT)
	_update_items()
	showcase = ItemShowcase.new()
	$UI.add_child(showcase)
	volume_panel = VolumePanel.new()
	$UI.add_child(volume_panel)
	box.voices = dialogue.voices
	player.stepped.connect(func(p: Vector3, _n, _y, _l, _c):
		if p.y < SEA_Y - 0.03:
			Sound.play("step_water_%d" % randi_range(1, 2), 0.15, -3.0)   # wading
		else:
			Sound.step())
	player.kicked.connect(func(_b): Sound.play("kick", 0.08))
	player.jumped.connect(func(): Sound.play("jump", 0.05))
	player.landed.connect(func(): Sound.play("land", 0.1))
	# beach ambience (CC0 recordings, see README): waves everywhere,
	# the bonfire gets louder as you walk up to it
	Sound.ambience("res://assets/audio/ambience/waves_loop.ogg", -4.0)
	Sound.ambience("res://assets/audio/ambience/fire_loop.ogg", 0.0, $FireBlocker, 1.5)
	# drop everyone onto the sand once collision exists
	await get_tree().physics_frame
	await get_tree().physics_frame
	for n: Node3D in [player, $Tenturong, $Phone]:
		_snap_to_ground(n)
	$Tenturong.rest()
	_build_walls()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED   # mouse looks around
	rig.global_position = player.global_position + Vector3(0, rig.height_offset, 0)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--capture="):
			var c: Node = load("res://scripts/capture.gd").new()
			add_child(c)
	if OS.get_cmdline_user_args().has("--skip-intro"):
		fade.color.a = 0.0
		flags["woke_up"] = true
		player.frozen = false
	else:
		_intro()


func _setup_beach() -> void:
	PS1Materials.apply(beach)
	for n in beach.find_children("*", "Light3D", true, false):
		n.queue_free()   # our own lights below are tuned for Godot
	for mi: MeshInstance3D in beach.find_children("*", "MeshInstance3D", true, false):
		var base := mi.name.get_slice(".", 0)
		if base in TRIMESH:
			mi.create_trimesh_collision()
		elif base in CONVEX:
			mi.create_convex_collision(true, true)
		if base == "stair_ramp":
			mi.visible = false   # only there so you can walk up the stairs
		if base == "beach_ball":
			_make_ball.call_deferred(mi)
		if base.begins_with("foam_"):
			_foam.append(mi)
			_foam_z.append(mi.position.z)


## The beach ball becomes a physics ball you can kick (see beach_ball.gd).
func _make_ball(mi: MeshInstance3D) -> void:
	var ball := BeachBall.new()
	var at := mi.global_position
	add_child(ball)
	ball.global_position = at
	mi.get_parent().remove_child(mi)
	ball.add_child(mi)
	mi.transform = Transform3D.IDENTITY
	ball.setup(mi)


## Walls you can't see: the deep-water line (found by feeling along the sea
## floor), the two ends of the beach and the back of the cliff top.
func _build_walls() -> void:
	var space := get_world_3d().direct_space_state
	var walls := StaticBody3D.new()
	walls.name = "InvisibleWalls"
	walls.collision_layer = WALL_LAYER
	walls.collision_mask = 0
	add_child(walls)
	var add := func(center: Vector3, size: Vector3) -> void:
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = size
		c.shape = b
		c.position = center
		walls.add_child(c)
	# deep water: walk out from the beach until the water would be too deep
	for i in 68:
		var x := -33.5 + i
		var z := -3.0
		while z > -16.0:
			var q := PhysicsRayQueryParameters3D.create(Vector3(x, 10, z), Vector3(x, -10, z), 1)
			var hit := space.intersect_ray(q)
			if hit and hit.position.y < SEA_Y - MAX_WADE_DEPTH:
				break
			z -= 0.1
		add.call(Vector3(x, 0.5, z - 0.3), Vector3(1.05, 6.0, 0.6))
	add.call(Vector3(-34.5, 2.0, 12.0), Vector3(1.0, 12.0, 70.0))   # left end
	add.call(Vector3(34.5, 2.0, 12.0), Vector3(1.0, 12.0, 70.0))    # right end
	add.call(Vector3(0.0, 6.0, 44.0), Vector3(70.0, 12.0, 1.0))     # back of the cliff top
	# warm light from the tiki torches at the bottom of the stairs
	for x in [-6.6, -3.4]:
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, 10, 11.5), Vector3(x, -10, 11.5), 1)
		var hit := space.intersect_ray(q)
		var l := OmniLight3D.new()
		l.light_color = Color(1, 0.62, 0.3)
		l.light_energy = 1.3
		l.omni_range = 5.0
		l.position = Vector3(x, (hit.position.y if hit else 0.0) + 1.7, 11.5)
		add_child(l)


func _snap_to_ground(n: Node3D) -> void:
	var from := Vector3(n.global_position.x, 20, n.global_position.z)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 40)
	var ex: Array[RID] = [player.get_rid()]
	for b in n.find_children("*", "CollisionObject3D", true, false):
		ex.append(b.get_rid())
	q.exclude = ex
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		n.global_position.y = hit.position.y + (0.05 if n == player else 0.0)


func _process(delta: float) -> void:
	_t += delta
	# bonfire flicker, stepped so it feels low-framerate
	var step := floorf(_t * 12.0)
	fire_light.light_energy = _fire_base * (0.85 + 0.15 * sin(step * 1.7) * sin(step * 0.63 + 1.0))
	# foam lines lap in and out
	for i in _foam.size():
		_foam[i].position.z = _foam_z[i] + sin(_t * 0.8 + i * 1.3) * 0.25
	# interaction prompt
	var n := player.nearest
	if n and not busy:
		prompt_label.text = "[E] %s" % (("Talk to " + n.display_name) if n is NPC else n.prompt)
		prompt_label.show()
	else:
		prompt_label.hide()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_wobble"):
		var v: float = 0.0 if RenderingServer.global_shader_parameter_get("ps1_snap") > 0.0 else 1.0
		RenderingServer.global_shader_parameter_set("ps1_snap", v)
	elif event.is_action_pressed("toggle_fullscreen"):
		var w := get_window()
		w.mode = Window.MODE_WINDOWED if w.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	elif event.is_action_pressed("volume_menu") or (volume_panel.visible and event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		if volume_panel.visible:
			volume_panel.close()
			Sound.play("inventory_close")
			player.frozen = false
			busy = false
		elif not busy:
			volume_panel.open()
			Sound.play("inventory_open")
			player.frozen = true
			busy = true
	elif volume_panel.visible:
		return
	elif event.is_action_pressed("inventory") or (inv_screen.visible and event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		if inv_screen.visible:
			inv_screen.close()
			Sound.play("inventory_close")
			player.frozen = false
			busy = false
		elif not busy:
			inv_screen.items = inventory
			inv_screen.open()
			Sound.play("inventory_open")
			player.frozen = true
			busy = true
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		# first Esc frees the mouse, a second one quits
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			get_tree().quit()
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED   # click back into the game


# ---------------------------------------------------------------- story flow

func _speakers() -> Dictionary:
	return {"joshpyn": player.model, "tenturong": $Tenturong.model}


## Plays a block and follows its choices and jumps until the conversation ends.
func play_block(block_name: String) -> void:
	busy = true
	player.frozen = true
	help_label.hide()
	box.open(_speakers())
	var current := block_name
	while current != "" and current != "end":
		if not dialogue.blocks.has(current):
			push_error("No dialogue block '%s' in %s" % [current, DIALOGUE_FILE])
			break
		var blk: Dictionary = dialogue.blocks[current]
		for f: String in blk.sets:
			flags[f] = true
		current = await _run_steps(blk.steps)
	box.close()
	# faces relax back to neutral after a conversation
	for m: CharacterModel in _speakers().values():
		m.set_expression("neutral")
	busy = false
	player.frozen = false
	help_label.show()


## Runs one block's steps. Returns the block to go to next ("" = conversation over).
func _run_steps(steps: Array) -> String:
	for st: Dictionary in steps:
		match st.type:
			"line":
				if not box.visible:
					box.open(_speakers())
				box.say(st)
				await box.line_done
			"cue":
				if not st.name in Cues.INSTANT:
					box.close()   # stage directions play without the dialogue box
				await cues.run(st.name, st.args)
			"flag":
				flags[st.flag] = st.on
			"jump":
				if DialogueScript.needs_met(st.needs, flags):
					return st.target
			"choice":
				var shown: Array = []
				for o: Dictionary in st.options:
					if DialogueScript.needs_met(o.needs, flags):
						shown.append(o)
				if shown.is_empty():
					continue
				box.choose(shown.map(func(o): return o.text))
				var pick: Dictionary = shown[await box.chosen]
				for f: String in pick.sets:
					flags[f] = true
				return pick.target
	return ""


func talk_to(npc: NPC, who: Node3D) -> void:
	if busy:
		return
	var b := dialogue.pick_talk(npc.npc_id, flags)
	if b == "":
		return
	npc.attend(who)
	player.face_towards(npc.global_position)
	rig.frame_conversation(player, npc)
	await play_block(b)
	rig.end_conversation()
	npc.rest()


func pick_up(item: PickupItem, _who: Node3D) -> void:
	if busy:
		return
	item.remove_from_group("interactable")
	showcase.show_item(item.get_node("Model"), item.showcase_rotation * PI / 180.0)
	Sound.play("pickup")
	item.hide()
	inventory.append({"name": item.item_name, "description": item.description, "icon": item.icon})
	_update_items()
	await play_block(item.pickup_block)
	showcase.hide()


func _update_items() -> void:
	items_label.text = "[I] Items: %d" % inventory.size()


func _intro() -> void:
	# first-person opening; everything it does is driven by the "intro" block
	# in the dialogue file (its @ lines are handled in scripts/cues.gd)
	items_label.hide()
	cues.begin_first_person()
	await play_block("intro")
	cues.end_first_person()   # safety net if the block forgot "@ stand_up"
	items_label.show()
