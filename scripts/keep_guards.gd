class_name KeepGuards
extends RefCounted
## The wolf king's guard in Valxendo Keep (2026-12-01): a knight-captain at the top of the
## grand stair, swordsmen at the keep's great door, the stair foot and the gate, archers up on
## the south wall walk, on the keep's roof and at the training-yard targets, plus a few on patrol.
## The guards are hounds (models in assets/characters/<id>/, built by the generator in
## /mnt/project-files/characters/keep-guards/source). Dialogue: dialogue/valxendo_keep.txt.
##
## Same table format as Militia (area_npcs.gd for the keys). Coordinates are Godot x, z in
## Valxendo Keep: the gate is at z 26, the courtyard z 24..-4, the terrace (y 4.5) z -4..-28,
## the keep's front wall z -12. "y" = where the ground ray starts (under the wall-walk / roof).

const POSTS := [
	# the knight-captain, sword planted, at the top of the grand stair looking down the courtyard
	{"id": "knight-mastiff", "name": "Knight", "x": -1.6, "z": -4.9, "look": [-1.6, 20.0], "anim": "sword_rest", "talk_anim": "sword_rest", "y": 9.0},
	# two swordsmen either side of the keep's great door
	{"id": "swordsman-shepherd", "name": "Swordsman", "x": -2.9, "z": -9.7, "look": [-2.9, 0.0], "anim": "watch", "y": 9.0},
	{"id": "swordswoman-husky", "name": "Swordswoman", "x": 2.9, "z": -9.7, "look": [2.9, 0.0], "anim": "watch", "y": 9.0},
	# at the foot of the grand stair, shields up
	{"id": "swordswoman-husky", "name": "Swordswoman", "x": -7.0, "z": 2.7, "look": [-7.0, 12.0], "anim": "guard"},
	{"id": "swordsman-shepherd", "name": "Swordsman", "x": 7.0, "z": 2.7, "look": [7.0, 12.0], "anim": "guard"},
	# in the gate passage, across from the bear guard
	{"id": "swordsman-shepherd", "name": "Swordsman", "x": -2.4, "z": 26.0, "look": [-2.4, 40.0], "anim": "watch", "y": 3.0},
	# archers on the south wall walk, in the gaps between the merlons (merlon centres every
	# 2.61 m from x -28.7 / +28.7), watching the meadow and the drawbridge
	{"id": "archer-corgi", "name": "Archer", "x": -11.73, "z": 26.3, "look": [-11.73, 60.0], "anim": "watch", "y": 12.0},
	{"id": "archer-collie", "name": "Archer", "x": -22.17, "z": 26.3, "look": [-23.5, 60.0], "anim": "aim", "y": 12.0},
	{"id": "archer-collie", "name": "Archer", "x": 11.73, "z": 26.3, "look": [11.73, 60.0], "anim": "watch", "y": 12.0},
	# up on the keep's roof in the merlon gaps at x +-4.71 (out of reach: look up from the terrace)
	{"id": "archer-corgi", "name": "Archer", "x": -4.71, "z": -12.2, "look": [-4.71, 10.0], "anim": "watch", "at_y": 18.0, "turn": false},
	{"id": "archer-collie", "name": "Archer", "x": 4.71, "z": -12.2, "look": [4.71, 10.0], "anim": "watch", "at_y": 18.0, "turn": false},
	# practising at the training-yard targets
	{"id": "archer-corgi", "name": "Archer", "x": -25.5, "z": 5.2, "look": [-25.5, 1.0], "anim": "aim"},
]

const PATROLS := [
	# round the courtyard, either side of the fountain
	{"id": "swordsman-shepherd", "name": "Swordsman", "route": [[-8.0, 20.0], [-8.0, 6.0], [8.0, 6.0], [8.0, 20.0]], "loop": true, "speed": 1.0},
	# along the terrace, one each side of the knight
	{"id": "swordswoman-husky", "name": "Swordswoman", "route": [[-6.8, -5.6], [-15.5, -5.6]], "y": 9.0},
	{"id": "swordsman-shepherd", "name": "Swordsman", "route": [[6.8, -5.6], [15.5, -5.6]], "y": 9.0},
	# along the east half of the wall walk
	{"id": "archer-corgi", "name": "Archer", "route": [[14.0, 24.9], [24.0, 24.9]], "speed": 0.9, "y": 12.0},
]


static func spawn(game: Node3D) -> void:
	AreaNPCs.spawn(game, POSTS)
	var walkers := []
	for p: Dictionary in PATROLS:
		var e := p.duplicate()
		e.x = p.route[0][0]
		e.z = p.route[0][1]
		e.anim = "walk"
		var nxt: Array = p.route[1]
		e.look = [nxt[0], nxt[1]]
		walkers.append(e)
	var npcs := AreaNPCs.spawn(game, walkers)
	for i in npcs.size():
		var p: Dictionary = PATROLS[i]
		Patrol.attach(npcs[i], game, p.route, p.get("loop", false), p.get("speed", 1.1))
