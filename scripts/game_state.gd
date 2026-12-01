extends Node
## Autoload "GameState": what carries over from one area to the next (story
## flags, the items Joshpyn has, where to appear) and the loading screen that
## plays while the next area loads.

## Flags the dialogue files check with needs:/sets: (e.g. has_phone, woke_up).
var flags: Dictionary = {}
var inventory: Array[Dictionary] = []   # {name, description, icon}
## Name of the Marker3D (under the area's "Spawns" node) to appear at in the next area.
var next_spawn := ""

## Beads, the money (green 1, blue 5, yellow 10; see beads.gd). Picked-up beads
## are remembered by id so each one only ever gets picked up once.
signal beads_changed(total: int, added: int)
var beads := 0
var beads_taken: Dictionary = {}   # bead id -> true


## Collect bead `id` worth `value`. False if it was already taken.
func take_bead(id: String, value: int) -> bool:
	if beads_taken.has(id):
		return false
	beads_taken[id] = true
	beads += value
	beads_changed.emit(beads, value)
	return true


## Beads paid to him (the fisherman buying a fish).
func earn_beads(value: int) -> void:
	beads += value
	beads_changed.emit(beads, value)


## Pay `price` beads. False (and nothing taken) if he hasn't got that many.
func spend_beads(price: int) -> bool:
	if price > beads:
		return false
	beads -= price
	beads_changed.emit(beads, -price)
	return true

var changing := false
var _layer: CanvasLayer
var _bg: ColorRect
var _title: Label
var _bar_back: ColorRect
var _bar: ColorRect
var _hint: Label

const MIN_SHOW := 1.4   # seconds the loading screen stays up, even if loading is instant
const BAR_W := 160.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = 100
	add_child(_layer)
	_bg = ColorRect.new()
	_bg.color = Color(0.05, 0.05, 0.08, 1)
	_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_bg)
	var font: Font = DialogueBox.TEXT_FONT
	_title = _label(Vector2(0, 104), 22, Color(0.98, 0.88, 0.62), font)
	_hint = _label(Vector2(0, 176), 11, Color(0.62, 0.64, 0.75), font)
	_bar_back = ColorRect.new()
	_bar_back.color = Color(0.2, 0.2, 0.26)
	_bar_back.position = Vector2(240 - BAR_W / 2 - 2, 148)
	_bar_back.size = Vector2(BAR_W + 4, 10)
	_bg.add_child(_bar_back)
	_bar = ColorRect.new()
	_bar.color = Color(0.98, 0.78, 0.4)
	_bar.position = Vector2(2, 2)
	_bar.size = Vector2(0, 6)
	_bar_back.add_child(_bar)
	_layer.visible = false


func _label(pos: Vector2, size: int, col: Color, font: Font) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = Vector2(480, 30)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	if font:
		l.add_theme_font_override("font", font)
	_bg.add_child(l)
	return l


## Fade out, show the loading screen while `scene_path` loads in the
## background, then swap to it and appear at the Marker3D called `spawn`.
func change_area(scene_path: String, spawn: String, title: String, hint := "") -> void:
	if changing:
		return
	changing = true
	next_spawn = spawn
	_title.text = title
	_hint.text = hint
	_bar.size.x = 0
	ResourceLoader.load_threaded_request(scene_path)
	# fade to black
	_layer.visible = true
	_bg.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(_bg, "modulate:a", 1.0, 0.5)
	await t.finished
	Sound.clear_ambience()
	var shown := 0.0
	var progress := []
	while true:
		var st := ResourceLoader.load_threaded_get_status(scene_path, progress)
		var p: float = progress[0] if progress.size() > 0 else 0.0
		# the bar is chunky: fills in 8-pixel steps
		var want := minf(p, shown / MIN_SHOW) * BAR_W
		_bar.size.x = floorf(want / 8.0) * 8.0
		if st == ResourceLoader.THREAD_LOAD_LOADED and shown >= MIN_SHOW:
			break
		if st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			push_error("Couldn't load " + scene_path)
			break
		await get_tree().process_frame
		shown += get_process_delta_time()
	_bar.size.x = BAR_W
	var packed: PackedScene = ResourceLoader.load_threaded_get(scene_path)
	get_tree().change_scene_to_packed(packed)
	await get_tree().process_frame
	await get_tree().process_frame
	# the new area snaps people to the ground over two physics frames; wait for that
	await get_tree().create_timer(0.25).timeout
	var t2 := create_tween()
	t2.tween_property(_bg, "modulate:a", 0.0, 0.6)
	await t2.finished
	_layer.visible = false
	changing = false
