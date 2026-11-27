class_name Game
extends Node3D
## Shared by every walkable area: Joshpyn, the camera, the UI (dialogue box,
## items, volume), conversations, pickups and where you appear. Each area's
## own script extends this (beach_area.gd, city_area.gd) and fills in the
## _area_* hooks. Story flags and items live in GameState so they carry over.

@export_file("*.txt") var dialogue_file := ""

## Flags the dialogue file checks with needs:/sets: (e.g. has_phone).
var flags: Dictionary:
	get: return GameState.flags
var inventory: Array[Dictionary]:
	get: return GameState.inventory
var dialogue: DialogueScript
var busy := false

@onready var player: Player = $Player
@onready var rig: Node3D = $CameraRig
@onready var box: DialogueBox = $UI/DialogueBox
@onready var prompt_label: Label = $UI/Prompt
@onready var items_label: Label = $UI/Items
@onready var help_label: Label = $UI/Help
var showcase: ItemShowcase
var volume_panel: VolumePanel
@onready var fade: ColorRect = $UI/Fade
@onready var cues: Cues = $Cues
@onready var inv_screen: InventoryScreen = $UI/Inventory
@onready var footprints: Footprints = get_node_or_null("Footprints")

## Invisible walls (their own layer, so the camera ignores them)
const WALL_LAYER := 8

# footsteps: landing flag (set by Player.landed, used by the next step), last step time,
# and the last surface stepped on (to notice stepping onto stairs)
var _landing := false
var _last_step_ms := 0
var _last_surface := ""


func _ready() -> void:
	# the overlays first: input handling uses them from the very first event
	showcase = ItemShowcase.new()
	$UI.add_child(showcase)
	volume_panel = VolumePanel.new()
	$UI.add_child(volume_panel)
	dialogue = DialogueScript.load_file(dialogue_file) if dialogue_file != "" else DialogueScript.new()
	_area_setup()
	player.camera_rig = rig
	if footprints:
		player.stepped.connect(footprints.add_print)
	for f: Label in [prompt_label, items_label, help_label]:
		f.add_theme_font_override("font", DialogueBox.HUD_FONT)
	_update_items()
	box.voices = dialogue.voices
	player.stepped.connect(func(p: Vector3, _n, _y, _l, c: Object): _on_step(p, c))
	player.kicked.connect(func(_b): Sound.play("kick", 0.08))
	player.jumped.connect(func(): Sound.play("jump", 0.05))
	player.landed.connect(func(): _landing = true)
	_area_ambience()
	# drop everyone onto the ground once collision exists
	await get_tree().physics_frame
	await get_tree().physics_frame
	_place_at_spawn()
	_snap_to_ground(player)
	_area_after_ground()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED   # mouse looks around
	rig.global_position = player.global_position + Vector3(0, rig.height_offset, 0)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--capture="):
			var c: Node = load("res://scripts/capture.gd").new()
			add_child(c)
	_start()


# ------------------------------------------------------------ area hooks

## Before anything else: materials, collision for the area's model.
func _area_setup() -> void:
	pass

## Ambience loops for this area.
func _area_ambience() -> void:
	pass

## After collision exists and Joshpyn stands on the ground.
func _area_after_ground() -> void:
	pass

## Last: start the area (an intro, or just let Joshpyn walk).
func _start() -> void:
	fade.color.a = 0.0
	player.frozen = false

## Every frame.
func _area_process(_delta: float) -> void:
	pass

## What the ground under a foot is made of (see surfaces.gd). Areas can override
## this for things that aren't collision, like wading in the sea.
func _surface_at(at: Vector3, collider: Object) -> String:
	return Surfaces.at(get_world_3d(), at, collider, [player.get_rid()])


## One footstep (or a landing) on whatever is underfoot.
func _on_step(at: Vector3, collider: Object) -> void:
	var now := Time.get_ticks_msec()
	if _landing:
		_landing = false
		_last_step_ms = now
		var s := _surface_at(at, collider)
		_last_surface = s
		Sound.land(s)
		return
	if now - _last_step_ms < 90:
		return   # the second foot of a landing or a little bump: one sound is enough
	_last_step_ms = now
	_step_sound(at, collider)


func _step_sound(at: Vector3, collider: Object) -> void:
	var s := _surface_at(at, collider)
	if s.begins_with("stairs") and not _last_surface.begins_with("stairs"):
		Sound.play("stairs_onto", 0.06, -6.0)   # first step onto a staircase: the old boards creak
	_last_surface = s
	Sound.step(s)


# ------------------------------------------------------------ moving between areas

## Puts Joshpyn at the Marker3D under "Spawns" named by GameState.next_spawn
## (if there is one), facing the way the marker faces.
func _place_at_spawn() -> void:
	if GameState.next_spawn == "":
		return
	var m := get_node_or_null("Spawns/" + GameState.next_spawn) as Node3D
	GameState.next_spawn = ""
	if m == null:
		return
	player.global_position = m.global_position + Vector3.UP * 0.5
	var fwd := -m.global_basis.z
	player.face_towards(player.global_position + fwd)
	rig.rotation.y = atan2(-fwd.x, -fwd.z)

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
	_area_process(delta)
	# interaction prompt
	var n := player.nearest
	if n and not busy and not GameState.changing:
		prompt_label.text = "[E] %s" % (("Talk to " + n.display_name) if n is NPC else n.prompt)
		prompt_label.show()
	else:
		prompt_label.hide()


func _unhandled_input(event: InputEvent) -> void:
	if volume_panel == null or GameState.changing:
		return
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
	var s := {"joshpyn": player.model}
	for n in get_tree().get_nodes_in_group("npc"):
		s[n.npc_id] = n.model
	return s


## Plays a block and follows its choices and jumps until the conversation ends.
func play_block(block_name: String) -> void:
	busy = true
	player.frozen = true
	help_label.hide()
	box.open(_speakers())
	var current := block_name
	while current != "" and current != "end":
		if not dialogue.blocks.has(current):
			push_error("No dialogue block '%s' in %s" % [current, dialogue_file])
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

