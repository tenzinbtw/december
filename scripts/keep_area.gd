extends Game
## Valxendo Keep, area 1: the grey wolf king's toy castle on a bright, breezy day.
## Arrive from the south (the road from Downtown Vancouver) through a meadow village, cross the
## moat on the drawbridge, through the gatehouse into the courtyard, up the grand stair to the keep.
## The west road leads to Marakkis; the east road to Kart Park.
## The model comes from environments/source/valxendo_keep_1.py (mesh names: col_* = collision,
## inv_* = hidden collision (stair ramps, railings), deco_* = looks only, far_* = backdrop).

@onready var castle: Node3D = $Castle

## How much each kind of card sways in the breeze, and which end stays put (see ps1.gdshaderinc).
## Banners hang from the top (anchor 1); flags, pennants and flowers are held at the bottom/pole.
const SWAY := {"banner_blue": [0.05, 1.0], "banner_red": [0.05, 1.0], "banner_gold": [0.05, 1.0],
		"flag": [0.07, 0.0], "pennant": [0.08, 0.0], "bunting": [0.05, 1.0], "flowers": [0.05, 0.0],
		"valance_red": [0.03, 1.0], "valance_blue": [0.03, 1.0]}
## What Joshpyn's feet are on (the rest comes from Surfaces.MATERIALS).
const STEPS := {"cobbles": "rock", "keep_paving": "rock", "castle_stone": "rock", "keep_stone": "rock",
		"stone_dark": "rock", "merlon": "rock", "moat_bank": "rock", "statue": "rock", "dirt": "mud",
		"grass": "grass", "planks": "wood", "drawbridge": "wood", "hay": "grass", "crate": "wood"}
## Walkable ground, Blender (x0, x1, y0, y1): same as PLAY in the build script.
const PLAY := Rect2(-76, -116, 152, 172)

var sails: MeshInstance3D


func _area_setup() -> void:
	if GameState.next_spawn == "":
		GameState.next_spawn = "from_city"   # run on its own (F6): start on the road from the city
	# late-morning sun from the south-east: crisp shadows, the keep's front lit
	$Sun.basis = Basis.looking_at(Vector3(-0.45, -0.8, -0.55).normalized())
	PS1Materials.apply(castle)
	for mi: MeshInstance3D in castle.find_children("*", "MeshInstance3D", true, false):
		var n := String(mi.name)
		var hidden := n.begins_with("inv_")
		if n.begins_with("col_") or hidden:
			mi.create_trimesh_collision()
			Surfaces.tag(mi, STEPS, "rock" if n.begins_with("inv_ramp") else "")
		if hidden:
			# stair ramps and railings: walked on / bumped into, never seen, and on the wall
			# layer so the camera doesn't bump into them
			mi.visible = false
			for b: StaticBody3D in mi.find_children("*", "StaticBody3D", false, false):
				b.collision_layer = WALL_LAYER
				for c: CollisionShape3D in b.find_children("*", "CollisionShape3D", false, false):
					(c.shape as ConcavePolygonShape3D).backface_collision = true
		if n == "deco_windmill_sail":
			sails = mi
		if n.begins_with("far_") or n.contains("flowers") or n.contains("bunting") or n.contains("water"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			if m == null:
				continue
			if SWAY.has(m.resource_name):
				m.set_shader_parameter("sway", SWAY[m.resource_name][0])
				m.set_shader_parameter("sway_anchor", SWAY[m.resource_name][1])
	$CityExit.body_entered.connect(_on_city_exit)
	$BazaarExit.body_entered.connect(_on_bazaar_exit)
	$KartExit.body_entered.connect(_on_kart_exit)
	_build_walls()


## The townsfolk (dialogue/valxendo_keep.txt). Face: degrees, 0 = looking north toward the keep,
## 180 = south toward the gate, 90 = west. y = roughly the ground height there.
const PEOPLE := [
	{"id": "guard", "name": "Guard", "model": "bear_guard", "at": Vector3(2.4, 0.5, 26), "face": 180},
	{"id": "jester", "name": "Jester", "model": "monkey_jester", "at": Vector3(-5.5, 0.5, 15), "face": -60},
	{"id": "lady", "name": "Lady", "model": "deer_lady", "at": Vector3(3, 0.5, 9), "face": 160},
	{"id": "smith", "name": "Smith", "model": "badger_smith", "at": Vector3(11, 0.5, 13), "face": 90},
	{"id": "bard", "name": "Bard", "model": "goat_bard", "at": Vector3(-5, 0, 46), "face": -90},
	{"id": "page", "name": "Page", "model": "mouse_page", "at": Vector3(2.5, 0.5, 18), "face": 120},
]


func _area_after_ground() -> void:
	AmbientNPCs.spawn(self, PEOPLE)
	KeepGuards.spawn(self)


func _area_ambience() -> void:
	Sound.ambience("res://assets/audio/ambience/breeze_loop.wav", -12.0)


func _area_process(delta: float) -> void:
	# safety net: if Joshpyn ever ends up in the moat or below the ground, put him back on the road
	if player.global_position.y < -6.0 and not busy:
		player.global_position = $Spawns/from_city.global_position + Vector3.UP * 0.5
		player.velocity = Vector3.ZERO
	if sails:
		sails.rotate_object_local(Vector3.RIGHT, delta * 0.6)


func _start() -> void:
	fade.color.a = 0.0
	player.frozen = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--keep-capture="):
			add_child(load("res://scripts/keep_capture.gd").new())
		if a.begins_with("--area-capture="):
			add_child(load("res://scripts/area_capture.gd").new())   # --npc-check: every NPC's portrait


## Screenshot tour for scripts/area_capture.gd (dev only): `-- --area-capture=DIR [--npc-check]`.
func capture_plan() -> Dictionary:
	return {"cams": [
		["guards_courtyard", Vector3(0, 5, 22), Vector3(0, 1.5, 4)],
		["guards_gate", Vector3(0, 2.5, 17), Vector3(0, 1.5, 26)],
		["guards_terrace", Vector3(0, 6.8, 3), Vector3(0, 5.2, -8)],
		["guards_keep_roof", Vector3(0, 9, -1), Vector3(0, 17, -12)],
		["guards_wall_walk", Vector3(-6, 11, 18), Vector3(-17, 8, 26)],
		["guards_wall_from_meadow", Vector3(-15, 5, 42), Vector3(-17, 8.5, 26)],
		["guards_training", Vector3(-22, 2.5, 10), Vector3(-25.5, 1, 4)],
	]}


## The fog on the south road leads back to Downtown Vancouver.
func _on_city_exit(body: Node3D) -> void:
	if body != player or busy:
		return
	player.frozen = true
	GameState.change_area("res://scenes/neon_1.tscn", "from_keep", "Downtown Vancouver")


## The fog on the west road leads to Marakkis.
func _on_bazaar_exit(body: Node3D) -> void:
	if body != player or busy:
		return
	player.frozen = true
	GameState.change_area("res://scenes/dune_bazaar_1.tscn", "from_highkeep", "Marakkis")


## The fog on the east road leads to Kart Park.
func _on_kart_exit(body: Node3D) -> void:
	if body != player or busy:
		return
	player.frozen = true
	GameState.change_area("res://scenes/kart_park_1.tscn", "from_keep", "Kart Park")


## Invisible walls round the edge of the walkable meadow (the hills beyond are backdrop).
func _build_walls() -> void:
	var walls := StaticBody3D.new()
	walls.name = "EdgeWalls"
	walls.collision_layer = WALL_LAYER
	walls.collision_mask = 0
	add_child(walls)
	var r := PLAY.grow(-0.6)
	# Blender (x, y) -> Godot (x, -y)
	var edges := [[Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.position.y)],
			[Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.end.y)],
			[Vector2(r.end.x, r.end.y), Vector2(r.position.x, r.end.y)],
			[Vector2(r.position.x, r.end.y), Vector2(r.position.x, r.position.y)]]
	for e: Array in edges:
		var a: Vector2 = e[0]
		var b: Vector2 = e[1]
		var c := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3((b - a).length() + 2.0, 30.0, 1.0)
		c.shape = box
		var mid := (a + b) * 0.5
		c.position = Vector3(mid.x, 10.0, -mid.y)
		var d := (b - a).normalized()
		c.rotation.y = atan2(d.y, d.x)
		walls.add_child(c)
