class_name QuestMarker
extends Sprite3D
## A chunky yellow "!" bobbing over someone (or something) Joshpyn should go and
## talk to next. Shown while `needs` holds (flags, same as needs: in the dialogue
## files), hidden during conversations and cutscenes.
##
##   QuestMarker.add(npc, "!met_reporter", 1.9)

@export var needs := ""
var _base_y := 0.0
var _t := 0.0

static var _tex: ImageTexture


static func add(to: Node3D, needs_flags: String, height: float) -> QuestMarker:
	var m := QuestMarker.new()
	m.name = "QuestMarker"
	m.needs = needs_flags
	m.position = Vector3(0, height, 0)
	to.add_child(m)
	return m


func _ready() -> void:
	if _tex == null:
		_tex = _make_tex()
	texture = _tex
	pixel_size = 0.03
	billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	shaded = false
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_base_y = position.y
	_t = randf() * TAU


func _process(delta: float) -> void:
	_t += delta
	position.y = _base_y + absf(sin(_t * 2.6)) * 0.12
	var game := get_tree().current_scene
	var on := DialogueScript.needs_met(DialogueScript.split_flags(needs), GameState.flags)
	visible = on and not (game and game.get("busy"))


## 7x15 pixels: a yellow "!" with a dark outline, so it reads against sky and walls.
static func _make_tex() -> ImageTexture:
	var rows := [
		".......",
		".XXXXX.",
		".XYYYX.",
		".XYYYX.",
		".XYYYX.",
		".XYYYX.",
		".XYYYX.",
		"..XYX..",
		"..XYX..",
		"..XXX..",
		".......",
		".XXXXX.",
		".XYYYX.",
		".XXXXX.",
		".......",
	]
	var img := Image.create(7, rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in 7:
			var c: String = rows[y][x]
			img.set_pixel(x, y, Color("#f8d030") if c == "Y" else Color("#2a1a0a") if c == "X" else Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(img)
