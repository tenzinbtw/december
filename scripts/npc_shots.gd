extends Node
## Dev only: `-- --npc-shots=DIR` takes a picture of every NPC in the area from the front
## (and one from further back), then quits. Used to check where the townsfolk stand.

var dir := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--npc-shots="):
			dir = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().create_timer(1.5).timeout
	var game := get_parent() as Game
	var c := Camera3D.new()
	c.fov = 60
	c.far = 500
	game.add_child(c)
	c.make_current()
	for n: NPC in get_tree().get_nodes_in_group("npc"):
		var fwd := n.model.global_basis.z
		fwd.y = 0
		fwd = fwd.normalized()
		for pair in [["near", 3.0, 1.4], ["far", 9.0, 3.5]]:
			c.global_position = n.global_position + fwd * pair[1] + Vector3.UP * pair[2]
			c.look_at(n.global_position + Vector3.UP * 0.8)
			await get_tree().create_timer(0.3).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [dir, n.npc_id, pair[0]])
	# and one conversation, to check the dialogue file and the portrait
	var first := get_tree().get_first_node_in_group("npc") as NPC
	if first:
		game.player.global_position = first.global_position + first.model.global_basis.z * 1.6
		c.queue_free()
		game.talk_to(first, game.player)
		await get_tree().create_timer(2.5).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/_talk_%s.png" % [dir, first.npc_id])
	get_tree().quit()
