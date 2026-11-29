extends Game
## Kart Park, area 1: an everyday North American go-kart track on a sunny afternoon.
## Arrive on the west road from Valxendo Keep into the parking lot; the clubhouse (snack window,
## tickets), the grandstand and race-control tower (the horse waits by its door), the kart garage
## and the track itself, where four rental karts lap and brake for Joshpyn if he wanders on.
## Exits: west road = Valxendo Keep, south road = Bangboo City ("the road round the mountain"),
## east trail = Mount Muji.
## The model comes from environments/source/kart_park_1.py (col_* = collision, inv_* = hidden
## collision (the fence), deco_* = looks only, far_* = backdrop).

@onready var park: Node3D = $Park

const KART := preload("res://assets/env/kart-park-1/kart.glb")
const TRACK := preload("res://assets/env/kart-park-1/kart_track.tres")
const ENGINE := preload("res://assets/audio/sfx/kart_engine.wav")
## What Joshpyn's feet are on (the rest comes from Surfaces.MATERIALS).
const STEPS := {"asphalt": "asphalt", "lot": "asphalt", "kerb": "concrete", "apron": "concrete",
		"pads": "concrete", "concrete": "concrete", "grass": "grass", "gravel": "rubble", "dirt": "rubble",
		"bleacher": "metal", "steel": "metal", "picnic": "wood", "kart": "metal", "vehicle": "metal",
		"car": "metal", "corrugated": "tin", "siding": "wood", "tyre": "rug"}
## Painted lines and the checkered start line lie flat on the asphalt: pull them toward the camera.
const DECALS := {"lot_line": 0.05, "checker": 0.05, "asphalt": 0.02}
const SWAY := {"flag_checker": [0.07, 0.0], "awning": [0.02, 1.0]}
## Walkable ground, Blender (x0, x1, y0, y1) = PLAY in the build script.
const PLAY := Rect2(-86, -92, 182, 176)
const KART_COLORS := [Color(0.85, 0.2, 0.17), Color(0.18, 0.42, 0.75), Color(0.95, 0.76, 0.22), Color(0.24, 0.62, 0.3)]
const KART_SPEED := [9.5, 10.5, 8.8, 10.0]

var karts: Array[Dictionary] = []   # {follow, speed, top, sound}
var _path: Path3D

## Townsfolk (see AreaNPCs). Names are placeholders: Tenzin names them in dialogue/kart_park.txt
## and here (the name plate = the speaker name in the dialogue file).
const TOWNSFOLK := [
	{"id": "duck", "name": "Snack Bar Clerk", "x": -24.0, "z": 8.5, "look": [-30.0, 8.0], "anim": "idle"},
	{"id": "hamster", "name": "Little Fan", "x": -12.5, "z": 2.0, "look": [0.0, 2.0], "anim": "cheer"},
	{"id": "coyote", "name": "Race Announcer", "x": -13.0, "z": -6.0, "look": [0.0, -6.0], "anim": "idle", "y": 1.0},
	{"id": "beaver", "name": "Track Marshal", "x": -12.0, "z": -26.0, "look": [0.0, -26.0], "anim": "idle", "y": 1.5},
	{"id": "moose", "name": "Pit Mechanic", "x": -11.0, "z": 33.0, "look": [-6.0, 32.0], "anim": "idle"},
	{"id": "skunk", "name": "Kart Racer", "x": -14.0, "z": 37.0, "look": [-11.0, 33.0], "anim": "chat"},
]


func _area_setup() -> void:
	if GameState.next_spawn == "":
		GameState.next_spawn = "from_keep"   # run on its own (F6): start on the road from the castle
	# mid-afternoon sun from the south-west
	$Sun.basis = Basis.looking_at(Vector3(0.5, -0.75, -0.45).normalized())
	AreaUtil.setup_model(park, STEPS, DECALS, SWAY)
	$KeepExit.body_entered.connect(_on_exit.bind("res://scenes/valxendo_keep_1.tscn", "from_kartpark", "Valxendo Keep"))
	$BangbooExit.body_entered.connect(_on_exit.bind("res://scenes/bangboo_city_1.tscn", "from_kartpark", "Bangboo City"))
	$MujiExit.body_entered.connect(_on_exit.bind("res://scenes/mount_muji_1.tscn", "from_kartpark", "Mount Muji"))
	AreaUtil.edge_walls(self, PLAY)
	_add_karts()


func _area_after_ground() -> void:
	AreaNPCs.spawn(self, TOWNSFOLK)


func _area_ambience() -> void:
	Sound.ambience("res://assets/audio/ambience/kart_loop.wav", -10.0)


func _start() -> void:
	fade.color.a = 0.0
	player.frozen = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--area-capture="):
			add_child(load("res://scripts/area_capture.gd").new())


func _on_exit(body: Node3D, scene: String, spawn: String, title: String) -> void:
	if body != player or busy:
		return
	player.frozen = true
	GameState.change_area(scene, spawn, title)


# ------------------------------------------------------------ karts doing laps

func _add_karts() -> void:
	_path = Path3D.new()
	_path.name = "KartLine"
	_path.curve = TRACK
	add_child(_path)
	var length := TRACK.get_baked_length()
	for k in KART_COLORS.size():
		var f := PathFollow3D.new()
		f.loop = true
		f.rotation_mode = PathFollow3D.ROTATION_Y
		f.progress = length * (0.12 + 0.2 * k)
		_path.add_child(f)
		var model: Node3D = KART.instantiate()
		f.add_child(model)
		PS1Materials.apply(model)
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				var m := mi.get_surface_override_material(i) as ShaderMaterial
				if m and m.resource_name == "kart_body":
					var c := m.duplicate() as ShaderMaterial
					c.set_shader_parameter("albedo_color", KART_COLORS[k])
					mi.set_surface_override_material(i, c)
				elif m and m.resource_name == "helmet":
					var h := m.duplicate() as ShaderMaterial
					h.set_shader_parameter("albedo_color", KART_COLORS[(k + 2) % KART_COLORS.size()].lightened(0.3))
					mi.set_surface_override_material(i, h)
		var s := AudioStreamPlayer3D.new()
		var st := ENGINE.duplicate() as AudioStreamWAV
		st.loop_mode = AudioStreamWAV.LOOP_FORWARD
		st.loop_begin = 0
		st.loop_end = int(st.get_length() * st.mix_rate)
		s.stream = st
		s.bus = "Effects"
		s.unit_size = 5.0
		s.max_distance = 70.0
		s.volume_db = -14.0
		s.position = Vector3(0, 0.5, 0)
		f.add_child(s)
		s.play(randf() * 0.9)
		karts.append({"follow": f, "speed": KART_SPEED[k], "top": KART_SPEED[k], "sound": s})


func _area_process(delta: float) -> void:
	if karts.is_empty():
		return
	var length := TRACK.get_baked_length()
	for k in karts.size():
		var d: Dictionary = karts[k]
		var f: PathFollow3D = d.follow
		var want: float = d.top
		# slow for the corners: look at how much the line turns a few metres ahead
		var here := TRACK.sample_baked(f.progress)
		var a := TRACK.sample_baked(fmod(f.progress + 5.0, length)) - here
		var b := TRACK.sample_baked(fmod(f.progress + 12.0, length)) - here
		var bend := a.normalized().angle_to(b.normalized()) if a.length() > 0.1 and b.length() > 0.1 else 0.0
		want *= clampf(1.0 - bend * 1.6, 0.45, 1.0)
		# don't run into the kart ahead
		for j in karts.size():
			if j == k:
				continue
			var gap := fposmod((karts[j].follow as PathFollow3D).progress - f.progress, length)
			if gap < 6.0:
				want = minf(want, float(karts[j].speed) * (gap / 6.0))
		# brake for Joshpyn if he's on the line ahead
		var ahead := f.global_position + (-f.global_basis.z) * 4.0
		var to_p := player.global_position - f.global_position
		if to_p.length() < 7.0 and to_p.normalized().dot(-f.global_basis.z) > 0.3:
			want = 0.0
		elif player.global_position.distance_to(ahead) < 3.0:
			want = 0.0
		d.speed = move_toward(float(d.speed), want, (14.0 if want < float(d.speed) else 4.0) * delta)
		f.progress = fmod(f.progress + float(d.speed) * delta, length)
		(d.sound as AudioStreamPlayer3D).pitch_scale = 0.7 + 0.45 * float(d.speed) / 10.0


## Screenshot tour / walk test for scripts/area_capture.gd (dev only).
func capture_plan() -> Dictionary:
	return {
		"cams": [
			["cam_aerial", Vector3(-40, 45, 70), Vector3(25, 0, 0)],
			["cam_track_east", Vector3(95, 22, -10), Vector3(30, 0, 0)],
			["cam_grandstand", Vector3(2, 6, 10), Vector3(-20, 2, 0)],
		],
		"views": [
			["arrival", -76, 10, -90, 4],
			["lot", -62, 0, -60, 6],
			["clubhouse", -26, 2, 90, 4],
			["snack_window", -26, 6, 100, 2],
			["grandstand", -10, -6, 75, 4],
			["race_control", -15, -30, 60, 4],
			["gantry", -5, 14, 0, 4],
			["main_straight", -5, 30, 180, 4],
			["garage", -8, 32, 90, 4],
			["infield", 30, 0, -30, 4],
			["hairpin", 70, -55, 30, 6],
			["east_trail", 86, 30, -90, 4],
			["south_road", -62, 80, 0, 4],
		],
		"walks": [
			["up_the_bleachers", -14, 0, 90, 3.5],      # step up the rows (expect y ~2.3)
			["into_the_fence", -6, -10, 90, 3.0],       # fence stops him (expect x ~ -11.6)
			["through_fence_gap", -6, -34, 90, 4.0],    # gap at y=-34 lets him through
			["to_west_fog", -72, 10, 90, 4.0],          # into the west fog (loads Valxendo Keep)
		],
	}
