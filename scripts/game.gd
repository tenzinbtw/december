extends Node3D
## Night beach: sets up the imported beach (PS1 materials, collision, lights),
## runs the intro, conversations, item pickups and the story flags.

const DIALOGUE_FILE := "res://dialogue/beach_night.txt"

## Flags the dialogue file checks with needs:/sets: (e.g. has_phone).
var flags: Dictionary = {}
var inventory: Array[String] = []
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
@onready var fade: ColorRect = $UI/Fade

var _fire_base := 0.0
var _foam: Array[Node3D] = []
var _foam_z: Array[float] = []
var _t := 0.0

# Which parts of the beach .glb get collision.
const TRIMESH := ["sand", "wet_sand", "merged_rock", "merged_rock_moss", "merged_palm_trunk"]
const CONVEX := ["castle_base", "castle_keep", "castle_tower", "chair_back", "chair_seat",
		"umbrella_pole", "driftwood", "beach_ball"]


func _ready() -> void:
	dialogue = DialogueScript.load_file(DIALOGUE_FILE)
	# moonlight comes from the moon in the sky shader (low over the sea, -Z)
	$Moon.basis = Basis.looking_at(Vector3(-0.25, -0.35, 1.0))
	_setup_beach()
	player.camera_rig = rig
	_fire_base = fire_light.light_energy
	for f: Label in [prompt_label, items_label, help_label]:
		f.add_theme_font_override("font", DialogueBox.TEXT_FONT)
	_update_items()
	# drop everyone onto the sand once collision exists
	await get_tree().physics_frame
	await get_tree().physics_frame
	for n: Node3D in [player, $Tenturong, $Phone]:
		_snap_to_ground(n)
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
		if base.begins_with("foam_"):
			_foam.append(mi)
			_foam_z.append(mi.position.z)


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
		prompt_label.text = "[Space] %s" % (("Talk to " + n.display_name) if n is NPC else n.prompt)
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
	elif event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		get_tree().quit()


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
				box.say(st)
				await box.line_done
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
	npc.face_towards(who.global_position)
	player.face_towards(npc.global_position)
	rig.frame_conversation(player, npc)
	await play_block(b)
	rig.end_conversation()


func pick_up(item: PickupItem, _who: Node3D) -> void:
	if busy:
		return
	item.remove_from_group("interactable")
	item.hide()
	inventory.append(item.item_name)
	_update_items()
	await play_block(item.pickup_block)


func _update_items() -> void:
	items_label.text = "Items: " + (", ".join(inventory) if inventory.size() else "-")


func _intro() -> void:
	busy = true
	player.frozen = true
	help_label.hide()
	# Joshpyn starts lying on his back in the sand
	var body: Node3D = player.model.get_child(0)
	player.model.hold_pose = true
	body.rotation.x = -PI / 2
	body.position.y = 0.25
	player.model.set_expression("sad")
	fade.color.a = 1.0
	var t := create_tween()
	t.tween_property(fade, "color:a", 0.0, 2.0)
	await t.finished
	await get_tree().create_timer(0.6).timeout
	player.model.set_expression("surprised")
	t = create_tween().set_parallel()
	t.tween_property(body, "rotation:x", 0.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(body, "position:y", 0.0, 0.5)
	await t.finished
	player.model.hold_pose = false
	await play_block("intro")
