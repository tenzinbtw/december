extends Node
## Autoload "DevWarp" (TEMPORARY, for testing): press F9 anywhere in the game for a little
## list of areas, then a number key to travel there through the normal loading screen.
## It reaches areas that aren't joined to the rest of the map yet. Remove before release.
## New areas: add a line to AREAS (title, scene, spawn marker under that scene's "Spawns").

const AREAS := [
	["Lone Cove", "res://scenes/main.tscn", "from_city"],
	["Lone Cove (morning)", "res://scenes/beach_day.tscn", "morning"],
	["The Green District", "res://scenes/overgrown_1.tscn", "from_beach"],
	["Marakkis", "res://scenes/dune_bazaar_1.tscn", "from_highkeep"],
	["Industry Island", "res://scenes/rust_yards_1.tscn", "from_city"],
	["Downtown Vancouver", "res://scenes/neon_1.tscn", "from_city"],
	["Valxendo Keep", "res://scenes/valxendo_keep_1.tscn", "from_city"],
	["Kart Park", "res://scenes/kart_park_1.tscn", "from_keep"],
	["Bangboo City", "res://scenes/bangboo_city_1.tscn", "from_city"],
	["Mount Muji", "res://scenes/mount_muji_1.tscn", "from_bangboo"],
]

var _layer: CanvasLayer
var _panel: ColorRect
var _label: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.layer = 90
	add_child(_layer)
	_panel = ColorRect.new()
	_panel.color = Color(0.05, 0.05, 0.08, 0.85)
	_panel.position = Vector2(140, 60)
	_panel.size = Vector2(200, 30 + 14 * AREAS.size())
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_panel)
	_label = Label.new()
	_label.position = Vector2(10, 6)
	_label.add_theme_font_size_override("font_size", 11)
	_label.add_theme_color_override("font_color", Color(0.98, 0.88, 0.62))
	_label.add_theme_font_override("font", DialogueBox.HUD_FONT)
	var lines := ["DEV WARP (F9 closes)"]
	for i in AREAS.size():
		lines.append("%d  %s" % [(i + 1) % 10, AREAS[i][0]])   # the tenth is key 0
	_label.text = "\n".join(lines)
	_panel.add_child(_label)
	_layer.visible = false


func is_open() -> bool:
	return _layer.visible


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var k: Key = event.physical_keycode
	if k == KEY_F9:
		_layer.visible = not _layer.visible and not GameState.changing
		get_viewport().set_input_as_handled()
	elif _layer.visible and ((k >= KEY_1 and k <= KEY_9) or k == KEY_0) and (9 if k == KEY_0 else k - KEY_1) < AREAS.size():
		get_viewport().set_input_as_handled()
		_layer.visible = false
		PauseMenu.resume(true)   # warping from the pause menu: unpause first
		var a: Array = AREAS[9 if k == KEY_0 else k - KEY_1]
		GameState.flags["woke_up"] = true   # don't replay the beach opening when warping there
		if a[1].ends_with("beach_day.tscn"):
			# the morning comes after the night's story: skip ahead past it
			for f in ["met_tenturong", "has_phone", "saw_reflection", "tenturong_left", "slept"]:
				GameState.flags[f] = true
		GameState.change_area(a[1], a[2], a[0], "dev warp")
