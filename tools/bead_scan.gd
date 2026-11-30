extends RefCounted
## Finds spots for beads in the current area and prints them as lines for the
## PLACES table in scripts/beads.gd. Run an area's scene with
##   godot --path . res://scenes/kart_park_1.tscn -- --bead-scan=12
## (headless works too). It looks around the spawn points and the townsfolk
## for open, walkable ground at about the same height that you can see from
## there (so nothing ends up inside a wall, on a roof or behind a fence),
## then spreads the picks out over the area. The most out-of-the-way spots
## get the yellow beads, the next ones blue, the rest green.

const MASK := 1 | 8          # world + invisible walls / ramps
const BODY_MASK := 1 | 2 | 8 # ... + people


func run(g: Game, n: int) -> void:
	await g.get_tree().physics_frame
	await g.get_tree().physics_frame
	var space := g.get_world_3d().direct_space_state
	var anchors: Array[Vector3] = [g.player.global_position]
	var spawns := g.get_node_or_null("Spawns")
	if spawns:
		for m in spawns.get_children():
			if m is Node3D:
				anchors.append(m.global_position)
	for npc in g.find_children("*", "NPC", true, false):
		anchors.append((npc as Node3D).global_position)
	print("BEAD_SCAN anchors: %d" % anchors.size())
	var cands: Array[Vector3] = []
	for a in anchors:
		var g0 := _down(space, Vector3(a.x, a.y + 1.5, a.z), 4.0)
		if is_nan(g0):
			continue
		var from := Vector3(a.x, g0 + 0.5, a.z)
		for r: float in [2.5, 4.0, 6.0, 8.5, 11.0]:
			for k in 12:
				var ang: float = k * TAU / 12.0 + r
				var x: float = a.x + cos(ang) * r
				var z: float = a.z + sin(ang) * r
				var gy := _down(space, Vector3(x, g0 + 2.0, z), 5.0)
				if is_nan(gy) or absf(gy - g0) > 0.5:
					continue
				var p := Vector3(x, gy, z)
				if not _clear(space, p, g):
					continue
				# visible from the anchor: not behind a wall
				var los := PhysicsRayQueryParameters3D.create(from, p + Vector3.UP * 0.5, MASK)
				if not space.intersect_ray(los).is_empty():
					continue
				cands.append(p)
	print("BEAD_SCAN candidates: %d" % cands.size())
	if cands.is_empty():
		print("BEAD_SCAN %s: no spots found" % g.scene_file_path)
		g.get_tree().quit()
		return
	# spread them out: farthest-point picks, starting away from where Joshpyn appears
	var picks: Array[Vector3] = []
	var start := g.player.global_position
	var dist: Array[float] = []
	for c in cands:
		dist.append(c.distance_to(start))
	while picks.size() < n:
		var best := -1
		var bd := 1.5   # never closer than this to another bead
		for i in cands.size():
			if dist[i] > bd:
				bd = dist[i]
				best = i
		if best < 0:
			break
		var p := cands[best]
		picks.append(p)
		for i in cands.size():
			dist[i] = minf(dist[i], cands[i].distance_to(p))
	var key := g.scene_file_path.get_file().get_basename()
	var lines := PackedStringArray()
	for i in picks.size():
		var v := 10 if i < maxi(1, picks.size() / 8) else (5 if i < picks.size() * 3 / 8 else 1)
		var p := picks[i]
		lines.append("\t\t[%.1f, %.2f, %.1f, %d]," % [p.x, p.y, p.z, v])
	print("BEAD_SCAN_BEGIN\n\t\"%s\": [\n%s\n\t],\nBEAD_SCAN_END" % [key, "\n".join(lines)])
	g.get_tree().quit()


## Ground height straight down from `from` (NAN if nothing within `depth`).
func _down(space: PhysicsDirectSpaceState3D, from: Vector3, depth: float) -> float:
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * depth, MASK)
	var hit := space.intersect_ray(q)
	return NAN if hit.is_empty() else hit.position.y


## Room for Joshpyn: nothing overlapping a body-sized sphere, no low ceiling.
func _clear(space: PhysicsDirectSpaceState3D, p: Vector3, g: Game) -> bool:
	var s := SphereShape3D.new()
	s.radius = 0.4
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = s
	q.collision_mask = BODY_MASK
	q.exclude = [g.player.get_rid()]
	for h in [0.55, 1.1]:
		q.transform = Transform3D(Basis(), p + Vector3.UP * h)
		if not space.intersect_shape(q, 1).is_empty():
			return false
	var up := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.2, p + Vector3.UP * 2.5, MASK)
	return space.intersect_ray(up).is_empty()


## Dev check: a screenshot of every bead in this area from a few metres away,
## then Joshpyn walks into the first one (shows the counter going up). Run with
##   godot --path . res://scenes/x.tscn -- --bead-shots=/some/folder
func shots(g: Game, dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await g.get_tree().create_timer(1.0).timeout
	var holder := g.get_node_or_null("Beads")
	if holder == null:
		print("BEAD_SHOTS no beads here")
		g.get_tree().quit()
		return
	var key := g.scene_file_path.get_file().get_basename()
	var cam := Camera3D.new()
	cam.fov = 60
	g.add_child(cam)
	var beads := holder.get_children()
	for i in beads.size():
		var b: Node3D = beads[i]
		var p := b.global_position + Vector3.UP * 0.3
		var away := Vector3(p.x - g.player.global_position.x, 0, p.z - g.player.global_position.z)
		away = Vector3.BACK if away.length() < 0.1 else away.normalized()
		cam.global_position = p - away * 3.2 + Vector3.UP * 1.4
		cam.look_at(p)
		cam.current = true
		await g.get_tree().create_timer(0.15).timeout
		await RenderingServer.frame_post_draw
		g.get_viewport().get_texture().get_image().save_png(dir.path_join("%s_%02d.png" % [key, i]))
	cam.current = false
	for c in g.rig.find_children("*", "Camera3D", true, false):
		(c as Camera3D).current = true
	var first: Node3D = beads[0]
	var before := GameState.beads
	g.player.frozen = false
	g.busy = false
	g.player.global_position = first.global_position + Vector3.UP * 0.1
	await g.get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	g.get_viewport().get_texture().get_image().save_png(dir.path_join("%s_pickup.png" % key))
	print("BEAD_SHOTS %s: %d beads, total %d -> %d" % [key, beads.size(), before, GameState.beads])
	g.get_tree().quit()
