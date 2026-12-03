class_name GreenWar
extends RefCounted
## The Green District's war questline (Tenzin, 2026-12-03): pick a side, the
## militia or the rebels. All the talking is in dialogue/green_district.txt
## (the "THE WAR" section); this script puts the people and things in the world.
##
##   * the Reporter (armadillo, bright yellow tee and red cap) stands right in front
##     of Joshpyn when the general's speech ends, a "!" over his head. He tells
##     Joshpyn the rebels aren't dead and that both sides want people. (flag met_reporter)
##   * then a "!" over the General (at the camp) and the Rebel Leader (on the roof):
##     each makes an offer. Joining one sets side_militia or side_rebels (+ picked_side).
##   * militia: bring the general the rebels' flag off their roof as proof they're alive
##     ([E] "Take the flag" by the flagpole -> has_rebel_flag; she takes it -> militia_done)
##   * rebels: take the general's battle plans off her map table
##     ([E] "Take the plans" -> has_militia_plans; the leader takes them -> rebels_done)
##   Each side pays WAR_REWARD beads (the "@ earn_beads" cue in the dialogue file).
##
## Cues used by the dialogue (city_area.gd passes them here): take_rebel_flag, take_plans,
## and "@ get_item <name>" / "@ take_item <name>" for the items in ITEMS.

## Where the reporter stands after the speech: just in front of Joshpyn (green_speech.gd
## JOSHPYN_AT 13.6, -47.4), off to the left of the camera's line to the podium so
## Joshpyn's head doesn't hide him, turned to face him.
const REPORTER_AT := Vector2(12.1, -49.7)
const REPORTER_LOOK := Vector2(13.6, -47.4)
## The rebels' flagpole on their roof (green_district_life.gd _rebel_camp) and where to stand.
const FLAG_SPOT := Vector2(-22.0, -36.3)

const ITEMS := {
	"Rebel Flag": "The rebels' flag, pulled off their pole on the roof. (PLACEHOLDER description)",
	"Battle Plans": "The general's battle plans, rolled up off her map table. (PLACEHOLDER description)",
}


static func spawn(game: Node3D) -> void:
	var rep: NPC = AreaNPCs.spawn(game, [{"id": "armadillo", "name": "Reporter", "x": REPORTER_AT.x, "z": REPORTER_AT.y,
		"look": [REPORTER_LOOK.x, REPORTER_LOOK.y], "anim": "gesture", "talk_anim": "gesture", "y": 3.0}])[0]
	QuestMarker.add(rep, "!met_reporter", 1.75)
	# the two leaders' offers, then whoever Joshpyn is working for
	for n: NPC in game.get_tree().get_nodes_in_group("npc"):
		match n.display_name:
			"General":
				QuestMarker.add(n, "met_reporter, !picked_side", 1.75)
				QuestMarker.add(n, "has_rebel_flag, !militia_done", 1.75)
			"Rebel Leader":
				QuestMarker.add(n, "met_reporter, !picked_side", 2.0)
				QuestMarker.add(n, "has_militia_plans, !rebels_done", 2.0)
	var ry := GreenDistrictLife._ground_y(game, GreenDistrictLife.ROOF_PROBE.x, GreenDistrictLife.ROOF_PROBE.y)
	var flag := _spot(game, "RebelFlagSpot", Vector3(FLAG_SPOT.x, ry, FLAG_SPOT.y), "Take the flag", "take_rebel_flag",
		"side_militia, !has_rebel_flag, !militia_done")
	QuestMarker.add(flag, "side_militia, !has_rebel_flag, !militia_done", 2.0)
	var table := game.get_node("Spots/MapTable") as Node3D
	var plans := _spot(game, "PlansSpot", table.global_position, "Take the plans", "take_militia_plans",
		"side_rebels, !has_militia_plans, !rebels_done")
	QuestMarker.add(plans, "side_rebels, !has_militia_plans, !rebels_done", 1.6)


static func _spot(game: Node3D, name: String, at: Vector3, prompt: String, block: String, needs: String) -> StorySpot:
	var s := StorySpot.new()
	s.name = name
	s.prompt = prompt
	s.block = block
	s.needs = needs
	game.add_child(s)
	s.global_position = at + Vector3(0, 0.6, 0)
	return s


# ------------------------------------------------------------------ items

static func give(game: Node3D, item: String) -> void:
	game.inventory.append({"name": item, "description": ITEMS.get(item, ""), "icon": icon(item)})
	game._update_items()
	Sound.play("pickup")


static func icon(item: String) -> ImageTexture:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	if item == "Rebel Flag":
		# the rebels' flag folded over a stick: deep red, black band, a broken white ring
		for y in range(3, 13):
			img.set_pixel(2, y, Color("#5a4a3a"))
		for y in range(3, 11):
			for x in range(3, 14):
				img.set_pixel(x, y, Color("#1e1a1a") if x < 5 else Color("#b8302a"))
		for p in [[8, 4], [9, 4], [11, 4], [7, 5], [12, 5], [7, 6], [12, 6], [7, 7], [12, 7], [7, 8], [12, 8], [8, 9], [9, 9], [10, 9], [11, 9]]:
			img.set_pixel(p[0], p[1], Color("#f0e8d8"))
	else:
		# a rolled-up map: cream paper, a red tie, blue and red marks
		for y in range(4, 12):
			for x in range(2, 14):
				img.set_pixel(x, y, Color("#e8dcb8") if (x + y) % 5 else Color("#d0c098"))
		for x in range(2, 14):
			img.set_pixel(x, 4, Color("#a89870"))
			img.set_pixel(x, 11, Color("#a89870"))
		for y in range(4, 12):
			img.set_pixel(7, y, Color("#b8302a"))
		for p in [[4, 6], [5, 7], [10, 6], [11, 8], [4, 9]]:
			img.set_pixel(p[0], p[1], Color("#3a5a8a"))
	return ImageTexture.create_from_image(img)


## "@ take_rebel_flag": the flag comes down off the pole and goes in his items.
static func take_rebel_flag(game: Node3D) -> void:
	var camp := game.get_node_or_null("GreenDistrictLife/RebelCamp")
	if camp:
		for n in ["RebelFlag", "RebelFlagBack"]:
			var f := camp.get_node_or_null(n) as Node3D
			if f:
				f.hide()
	give(game, "Rebel Flag")
	game.flags["has_rebel_flag"] = true
	await game.get_tree().create_timer(0.5, false).timeout


## "@ take_plans": the general's plans off the map table.
static func take_plans(game: Node3D) -> void:
	give(game, "Battle Plans")
	game.flags["has_militia_plans"] = true
	await game.get_tree().create_timer(0.5, false).timeout
