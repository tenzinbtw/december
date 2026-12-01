class_name Bead
extends Node3D
## Beads: the money. Little glowing pixel circles lying around the areas.
## Walk into one to pick it up: green = 1, blue = 5, yellow = 10.
## Each bead is only ever picked up once (GameState.beads_taken remembers it
## by id, so it stays gone after leaving the area and coming back).
##
## WHERE THEY ARE: the PLACES table below, one list per scene file (by its
## file name, e.g. "beach_day" = scenes/beach_day.tscn). Each entry is
## [x, y, z, value]; y is the ground height there. Night Lone Cove (main.tscn)
## has none on purpose. A bead's id is "scene:position in the list", so adding
## beads at the END of a list keeps the others' ids.
##
## The positions were picked by a scan (run the game with
##   -- --bead-scan=12
## on an area's scene to print 12 fresh spots for it; see tools/bead_scan.gd),
## then checked by hand. Move or delete any of them freely.

const VALUES := {1: Color(0.36, 0.86, 0.38), 5: Color(0.32, 0.6, 1.0), 10: Color(1.0, 0.84, 0.24)}
const PX := 0.026          # metres per texture pixel (core is 10 px across)
const HOVER := 0.32        # how high the bead floats above the ground
const REACH := 0.65        # how close Joshpyn has to get (horizontally)

const PLACES := {
	# Lone Cove, daytime
	"beach_day": [
		[-16.0, 3.69, 18.6, 10],
		[27.3, -0.07, 7.4, 5],
		[-20.6, 1.22, -0.4, 5],
		[3.4, 3.69, 19.6, 5],
		[-8.2, 0.02, 7.2, 5],
		[8.5, 0.0, 4.5, 1],
		[12.6, -0.10, 10.4, 1],
		[-6.3, -0.03, -2.6, 1],
		[-6.5, 3.69, 16.6, 1],
		[0.6, 0.56, 11.3, 1],
		[-16.5, 0.29, 10.2, 1],
		[-3.0, 0.0, 5.0, 1],
		[20.1, 0.55, 11.8, 1],
		[11.9, -0.16, 2.2, 1],
	],
	# The Green District
	"overgrown_1": [
		[88.5, 0.00, -67.7, 10],
		[-4.3, 0.00, -101.2, 10],
		[-41.0, 0.00, -49.4, 5],
		[37.9, 0.08, -46.5, 5],
		[-0.7, 0.09, -60.4, 5],
		[75.3, 0.00, -33.1, 5],
		[57.4, 0.00, -72.7, 1],
		[7.2, 0.66, -34.5, 1],
		[60.9, 0.00, -50.5, 1],
		[-19.3, 0.08, -45.3, 1],
		[52.5, 0.00, -31.0, 1],
		[-4.4, 0.00, -81.0, 1],
		[90.4, 0.00, -48.1, 1],
		[-4.0, 0.00, -18.5, 1],
		[13.1, 0.00, -50.7, 1],
		[72.0, 0.00, -64.6, 1],
		[46.2, 0.00, -59.5, 1],
		[-28.4, 0.08, -57.5, 1],
	],
	# Industry Island
	"rust_yards_1": [
		[-64.2, 0.00, -0.2, 10],
		[-29.7, 0.00, -39.0, 10],
		[-16.3, 0.00, -14.2, 5],
		[-16.3, 0.00, 7.8, 5],
		[-14.1, 0.00, -31.9, 5],
		[1.9, 0.00, 16.5, 5],
		[-47.4, 0.00, -1.9, 1],
		[-38.9, 0.00, -27.2, 1],
		[-26.0, 0.00, -26.0, 1],
		[-5.8, 0.00, -4.3, 1],
		[-3.8, 0.00, 7.2, 1],
		[3.7, 0.00, -9.8, 1],
		[-39.5, 0.00, -38.8, 1],
		[-18.3, 0.00, -1.7, 1],
		[9.2, 0.00, 10.8, 1],
		[-57.3, 0.00, -5.9, 1],
	],
	# Downtown Vancouver
	"neon_1": [
		[1.4, 0.00, -96.8, 10],
		[32.8, 0.00, -46.7, 10],
		[-14.9, 0.00, -47.9, 5],
		[4.3, 0.08, -27.5, 5],
		[4.2, 0.08, -69.6, 5],
		[9.7, 0.00, -49.5, 5],
		[-2.8, 0.00, -14.3, 1],
		[-4.3, 0.08, -83.3, 1],
		[-1.6, 0.09, -41.0, 1],
		[-3.1, 0.09, -54.7, 1],
		[21.2, 0.08, -44.7, 1],
		[7.0, 0.08, -80.8, 1],
		[-4.5, 0.08, -65.3, 1],
		[3.0, 0.00, -6.9, 1],
		[-3.8, 0.08, -23.0, 1],
		[6.6, 0.08, -89.3, 1],
		[-3.3, 0.08, -73.7, 1],
		[24.7, 0.08, -52.2, 1],
	],
	# Golden Snout casino (inside)
	"golden_snout": [
		[-3.9, 0.25, -23.1, 10],
		[7.9, 0.00, -15.2, 5],
		[-6.0, 0.00, -11.3, 1],
		[7.8, 0.00, -5.5, 1],
		[-8.3, 0.00, -2.9, 1],
		[-0.2, 0.00, -16.6, 1],
		[1.4, 0.93, -9.3, 1],
	],
	# Marakkis
	"dune_bazaar_1": [
		[-50.3, 0.00, -9.0, 10],
		[-10.0, 0.00, 33.6, 10],
		[17.5, 0.00, -3.6, 5],
		[-15.8, 0.00, -30.3, 5],
		[-19.9, 0.00, 1.8, 5],
		[-39.6, 0.06, 24.8, 5],
		[40.4, 0.00, 11.5, 1],
		[-37.6, 0.00, -32.9, 1],
		[42.2, 0.00, -9.1, 1],
		[-28.8, 0.00, -15.8, 1],
		[-1.3, 0.00, 2.4, 1],
		[-21.6, 0.00, 20.4, 1],
		[-35.5, 0.00, 9.8, 1],
		[-6.2, 0.00, 16.6, 1],
		[-24.6, 0.06, 34.9, 1],
		[31.3, 0.00, 0.2, 1],
	],
	# Valxendo Keep
	"valxendo_keep_1": [
		[8.5, 0.00, -0.5, 10],
		[-74.5, 0.00, 68.4, 10],
		[74.1, 0.00, 71.2, 5],
		[-14.6, 0.00, 51.5, 5],
		[-15.1, 0.00, 20.5, 5],
		[11.0, 0.00, 24.0, 5],
		[-63.5, 0.00, 87.6, 1],
		[6.0, 0.00, 46.0, 1],
		[63.5, 0.00, 87.5, 1],
		[-2.7, 0.00, 32.8, 1],
		[-4.1, 0.00, 9.2, 1],
		[22.0, 0.00, 13.0, 1],
		[-59.4, 0.00, 72.5, 1],
		[59.5, 0.00, 72.5, 1],
		[8.7, 0.00, 12.0, 1],
		[-0.5, 0.00, 20.6, 1],
	],
	# Kart Park
	"kart_park_1": [
		[93.5, 0.00, 39.6, 10],
		[-52.5, 0.00, 89.5, 10],
		[0.0, 0.00, 33.0, 5],
		[-13.0, 0.00, -17.0, 5],
		[-29.1, 0.00, 15.3, 5],
		[-23.6, 0.00, 42.5, 5],
		[-71.5, 0.00, 78.5, 1],
		[82.5, 0.00, 20.4, 1],
		[-14.0, 0.01, 2.4, 1],
		[-29.5, 0.00, -1.1, 1],
		[-17.8, 0.00, 27.9, 1],
		[-56.5, 0.00, 74.5, 1],
		[78.4, 0.00, 35.5, 1],
		[-11.0, 0.00, 44.0, 1],
		[-66.2, 0.00, 88.3, 1],
		[93.8, 0.00, 28.3, 1],
	],
	# Bangboo City
	"bangboo_city_1": [
		[82.1, 0.00, -56.8, 10],
		[-38.6, 0.00, -85.8, 10],
		[29.2, 0.00, 35.8, 5],
		[-23.7, 0.00, 27.0, 5],
		[7.5, 0.00, 3.0, 5],
		[-49.7, 0.00, 34.0, 5],
		[5.3, 0.00, 28.8, 1],
		[67.4, 0.00, -44.5, 1],
		[-7.5, 0.00, 15.5, 1],
		[-40.0, 0.00, -69.0, 1],
		[27.5, 0.00, 19.0, 1],
		[82.5, 0.00, -40.4, 1],
		[-40.8, 0.00, 22.1, 1],
		[-11.0, 0.00, 32.8, 1],
		[-51.0, 0.00, -80.0, 1],
		[-61.5, 0.00, 27.5, 1],
	],
	# Mount Muji
	"mount_muji_1": [
		[4.2, 16.00, -98.3, 10],
		[-52.8, 16.20, -24.7, 10],
		[7.0, 5.00, 26.0, 5],
		[11.3, 16.00, -35.8, 5],
		[10.8, 1.38, 68.3, 5],
		[-6.1, 5.00, 49.5, 5],
		[14.5, 5.00, 44.0, 1],
		[-35.4, 16.00, -33.5, 1],
		[-10.0, 0.28, 74.0, 1],
		[-5.5, 16.00, -84.5, 1],
		[-2.5, 16.00, -45.5, 1],
		[-21.0, 0.00, 85.0, 1],
		[12.5, 16.00, -49.5, 1],
		[1.8, 5.00, 38.2, 1],
		[9.5, 16.00, -88.5, 1],
		[1.5, 16.00, -30.5, 1],
	],
}

var id := ""
var value := 1
var game: Game
var _t := 0.0
var _taken := false
var _core: MeshInstance3D
var _halo: MeshInstance3D
var _base_y := 0.0

static var _mats := {}   # [kind, value] -> material


## Puts this area's beads down (the ones not picked up yet).
static func spawn(g: Game) -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bead-scan="):
			var scan: RefCounted = load("res://tools/bead_scan.gd").new()
			g.set_meta("bead_scan", scan)   # keep it alive while it waits
			scan.run(g, int(a.trim_prefix("--bead-scan=")))
			return
		if a.begins_with("--bead-shots="):
			var scan: RefCounted = load("res://tools/bead_scan.gd").new()
			g.set_meta("bead_scan", scan)
			scan.shots.call_deferred(g, a.trim_prefix("--bead-shots="))
	var key := g.scene_file_path.get_file().get_basename()
	var list: Array = PLACES.get(key, [])
	if list.is_empty():
		return
	var holder := Node3D.new()
	holder.name = "Beads"
	g.add_child(holder)
	for i in list.size():
		var e: Array = list[i]
		var bid := "%s:%d" % [key, i]
		if GameState.beads_taken.has(bid):
			continue
		var b := Bead.new()
		b.id = bid
		b.value = int(e[3]) if VALUES.has(int(e[3])) else 1
		b.game = g
		b.position = _on_ground(g, Vector3(e[0], e[1], e[2]))
		b._t = float(i) * 0.37   # so they don't all bob in step
		holder.add_child(b)


## Settles a spot onto whatever ground is within a metre of its listed height
## (so a hand-typed y of 0 is fine); leaves it where it is if there's none.
static func _on_ground(g: Game, p: Vector3) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 1.0, p + Vector3.DOWN * 1.0, 1 | 8)
	var hit := g.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position if hit else p


func _ready() -> void:
	_halo = _quad(16 * PX * 1.6, _mat("halo"))
	_core = _quad(10 * PX, _mat("core"))
	_halo.position.y = HOVER
	_core.position.y = HOVER
	_base_y = position.y


func _quad(size: float, m: Material) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _process(delta: float) -> void:
	if _taken:
		return
	_t += delta
	# a stepped bob (8 steps a second, like the rest of the animation)
	var st := floorf(_t * 8.0) / 8.0
	var bob := sin(st * 2.6) * 0.035
	_core.position.y = HOVER + bob
	_halo.position.y = HOVER + bob
	_halo.scale = Vector3.ONE * (1.0 + 0.12 * sin(st * 3.3))
	# a little pixel glint now and then
	var g := fmod(_t + float(value) * 0.3, 2.4)
	_core.material_override = _mat("glint" if g < 0.2 else "core")


func _physics_process(_delta: float) -> void:
	if _taken or game == null or not is_instance_valid(game.player):
		return
	var p := game.player
	if p.frozen or game.busy or GameState.changing:
		return
	var d := p.global_position - global_position
	if Vector2(d.x, d.z).length() < REACH and d.y > -0.8 and d.y < 1.2:
		_pick_up()


func _pick_up() -> void:
	if not GameState.take_bead(id, value):
		queue_free()
		return
	_taken = true
	Sound.play("bead_%d" % value, 0.03, -2.0)
	_core.material_override = _mat("glint")
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(self, "position:y", _base_y + 0.5, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "scale", Vector3.ONE * 1.5, 0.12)
	t.chain().tween_property(self, "scale", Vector3.ZERO, 0.1)
	t.finished.connect(queue_free)


# ------------------------------------------------------------ looks

## Billboard materials with tiny pixel-art textures, shared by every bead.
func _mat(kind: String) -> Material:
	var key := [kind, value]
	if _mats.has(key):
		return _mats[key]
	var col: Color = VALUES[value]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	m.disable_receive_shadows = true
	match kind:
		"core", "glint":
			m.albedo_texture = ImageTexture.create_from_image(_core_image(col, kind == "glint"))
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.5
		"halo":
			m.albedo_texture = ImageTexture.create_from_image(_halo_image(col))
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			m.no_depth_test = false
			m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mats[key] = m
	return m


## 10x10: a dark rim, the bead colour, a darker lower-right and a white shine
## top-left. `glint` adds a little four-point star over the shine.
static func _core_image(col: Color, glint := false) -> Image:
	var img := Image.create(10, 10, false, Image.FORMAT_RGBA8)
	var c := Vector2(4.5, 4.5)
	for y in 10:
		for x in 10:
			var p := Vector2(x, y)
			var d := p.distance_to(c)
			if d > 4.9:
				continue
			var px := col
			if d > 3.9:
				px = col.darkened(0.55)
			elif (p - c).dot(Vector2(1, 1).normalized()) > 1.4:
				px = col.darkened(0.22)
			img.set_pixel(x, y, px)
	for s in [Vector2i(3, 2), Vector2i(2, 3), Vector2i(3, 3)]:
		img.set_pixel(s.x, s.y, Color(1, 1, 1))
	img.set_pixel(4, 2, col.lightened(0.6))
	img.set_pixel(2, 4, col.lightened(0.6))
	if glint:
		for i in range(0, 7):
			img.set_pixel(3, i, Color(1, 1, 0.92))
			img.set_pixel(i, 3, Color(1, 1, 0.92))
	return img


## 16x16 soft glow, dithered in chunky steps (added on top of whatever is behind).
static func _halo_image(col: Color) -> Image:
	const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var c := Vector2(7.5, 7.5)
	for y in 16:
		for x in 16:
			var f := 1.0 - Vector2(x, y).distance_to(c) / 7.8
			if f <= 0.0:
				continue
			var lvl := f * f * 1.4
			var th: float = (BAYER[(y % 4) * 4 + (x % 4)] + 0.5) / 16.0
			var a := 0.55 if lvl > th else (0.18 if lvl > th * 0.5 else 0.0)
			img.set_pixel(x, y, Color(col.r, col.g, col.b, a))
	return img
