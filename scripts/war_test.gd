extends Node
## Dev only: plays through the Green District war questline (green_war.gd) by itself,
## with screenshots, and prints the flags and beads at each step.
##   godot res://scenes/overgrown_1.tscn -- --war-test=<dir> [--rebels]
## Starts as if the speech has just ended (Joshpyn at the back of the crowd).

var out := ""
var n := 0
var game: Node3D
var picks: Array = []


func _ready() -> void:
	game = get_parent()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--war-test="):
			out = a.trim_prefix("--war-test=")
	DirAccess.make_dir_recursive_absolute(out)
	_run()


func shot(label: String) -> void:
	await RenderingServer.frame_post_draw
	n += 1
	get_viewport().get_texture().get_image().save_png(out.path_join("%02d_%s.png" % [n, label]))


func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func press() -> void:
	for on in [true, false]:
		var e := InputEventAction.new()
		e.action = "advance"
		e.pressed = on
		Input.parse_input_event(e)
		await get_tree().process_frame


## Interact with `who`, answer menus with `answers` (option indices, in order), shoot `label`.
func talk(who: Node3D, answers: Array, label: String) -> void:
	picks = answers.duplicate()
	var to := who.global_position
	var p: Player = game.player
	var d := p.global_position - to
	d.y = 0
	if d.length() > 1.6 or d.length() < 0.5:
		p.global_position = to + Vector3(1.2, 0.3, 0.4)
	await wait(0.4)
	who.interact(p)
	var k := 0
	var shot_taken := false
	while k < 200:
		await wait(0.25)
		if not game.busy:
			break
		if not shot_taken and game.box.visible:
			await wait(0.5)
			await shot(label)
			shot_taken = true
		if game.box._choosing:
			await shot(label + "_menu")
			var i: int = picks.pop_front() if picks.size() else 0
			game.box.chosen.emit(i)
			await wait(0.2)
		else:
			await press()
		k += 1
	print("after %s: beads=%d items=%s flags=%s" % [label, GameState.beads, game.inventory.map(func(x): return x.name),
		GameState.flags.keys().filter(func(f): return GameState.flags[f])])


func find_npc(name: String) -> NPC:
	for x: NPC in get_tree().get_nodes_in_group("npc"):
		if x.display_name == name:
			return x
	return null


func _run() -> void:
	var rebels := "--rebels" in OS.get_cmdline_user_args()
	await wait(2.0)
	var p: Player = game.player
	# just after the speech: Joshpyn at the back of the crowd looking at the podium
	p.global_position = Vector3(GreenSpeech.JOSHPYN_AT.x, 0.4, GreenSpeech.JOSHPYN_AT.y)
	game.rig.global_position = p.global_position + Vector3(0, game.rig.height_offset, 0)
	game.rig.rotation.y = atan2(-(GreenSpeech.PODIUM.x - p.global_position.x), -(GreenSpeech.PODIUM.y - p.global_position.z))
	await wait(1.0)
	await shot("after_speech")
	var rep := find_npc("Reporter")
	await talk(rep, [0, 1, 2, 3], "reporter")
	var lib := find_npc("Librarian")
	var bk := lib.find_child("OpenBook", true, false) as Node3D
	print("librarian at ", lib.global_position, " anim ", lib.model.find_child("AnimationPlayer", true, false).current_animation,
		" book ", bk.global_position if bk else "NONE", " scale ", bk.global_basis.get_scale() if bk else Vector3.ZERO)
	for h in lib.find_children("BookHand_*", "", true, false):
		print(h.name, " ", h.global_position, " child0 ", h.get_child(0).global_position if h.get_child_count() else "-")
	var cam := Camera3D.new()
	game.add_child(cam)
	var face := lib.global_position + Vector3(0, 0.9, 0)
	var fwd := lib.model.global_basis.z.normalized()
	for v in [["librarian_front", fwd * 1.6 + Vector3(0, 0.6, 0)], ["librarian_side", fwd.cross(Vector3.UP) * 1.5 + fwd * 0.6 + Vector3(0, 0.4, 0)],
			["librarian_above", fwd * 2.4 + Vector3(0, 2.0, 0) + fwd.cross(Vector3.UP) * 0.8]]:
		cam.global_position = face + v[1]
		cam.look_at(face + Vector3(0, -0.15, 0))
		cam.make_current()
		await wait(0.3)
		await shot(v[0])
	(game.rig.get_node("SpringArm3D/Camera3D") as Camera3D).make_current()
	var gen := find_npc("General")
	var leader := find_npc("Rebel Leader")
	if not rebels:
		await talk(gen, [0], "general_offer")
		await talk(leader, [], "rebel_leader_traitor")
		var spot := game.get_node("RebelFlagSpot")
		p.global_position = spot.global_position + Vector3(0.6, 0.0, 0.6)
		await wait(0.6)
		await shot("flag_spot")
		print("nearest at the flag: ", p.nearest.name if p.nearest else "none")
		await talk(spot, [], "take_flag")
		await shot("flag_gone")
		await talk(gen, [], "general_proof")
		await talk(gen, [], "general_done")
	else:
		await talk(leader, [0], "rebel_offer")
		await talk(gen, [], "general_traitor")
		var spot := game.get_node("PlansSpot")
		p.global_position = spot.global_position + Vector3(-0.8, 0.0, 0.5)
		await wait(0.6)
		await shot("plans_spot")
		print("nearest at the table: ", p.nearest.name if p.nearest else "none")
		await talk(spot, [], "take_plans")
		await talk(leader, [], "rebel_plans")
		await talk(leader, [], "rebel_done")
	await talk(rep, [], "reporter_after")
	get_tree().quit()
