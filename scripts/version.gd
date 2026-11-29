extends CanvasLayer
## Autoload "Version": the build number in the top-right corner, always on
## top (even over the loading screen and pause menu).
##
## The number is the pull request that ships the build, written with a dot and
## four digits: PR 14 = ".0014". BUMP IT in every PR: set NUMBER to that PR's number.

const NUMBER := 22


static func text() -> String:
	return "v.%04d" % NUMBER


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	var l := Label.new()
	l.text = text()
	l.position = Vector2(380, 3)
	l.size = Vector2(94, 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", DialogueBox.HUD_FONT)
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_color", Color(0.95, 0.9, 0.75, 0.85))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0))
	add_child(l)
