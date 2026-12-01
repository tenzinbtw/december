class_name Fish
extends RefCounted
## Everything that bites off Lone Cove, for the fishing minigame
## (scripts/fishing_game.gd). The fisherman buys each catch for its beads.
##
## TUNING, per fish:
##   beads    what the fisherman pays for it
##   weight   how often it bites compared with the others (bigger = more often)
##   diff     0..100, how hard it fights: how often it changes direction and how
##            far and fast it swims in the meter. Rarer fish are harder.
##   moves    how it swims:
##              calm     slow, easy drifts
##              wobbly   short wiggles up and down
##              darting  sudden long dashes
##              sinker   keeps diving for the bottom
##              floater  keeps bobbing up to the top
##   size     how big it's drawn on the catch card (1 = a sprat)
##   body / belly / fin   its colours (the sprite is drawn in code: draw_sprite)
##   marks    "", "stripes", "spots", "bands" or "glow"
## Names and descriptions are placeholders for Tenzin.

const LIST := [
	{"id": "sand_sprat", "name": "Sand Sprat", "beads": 1, "weight": 30.0, "diff": 14, "moves": "calm", "size": 0.7,
		"body": Color8(196, 190, 170), "belly": Color8(236, 232, 218), "fin": Color8(170, 160, 136), "marks": "",
		"text": "(PLACEHOLDER) Tiny, silver, everywhere."},
	{"id": "stripy_grunt", "name": "Stripy Grunt", "beads": 2, "weight": 22.0, "diff": 24, "moves": "wobbly", "size": 0.85,
		"body": Color8(232, 200, 80), "belly": Color8(246, 234, 170), "fin": Color8(70, 96, 150), "marks": "stripes",
		"text": "(PLACEHOLDER) Grunts when you pick it up. Rude."},
	{"id": "puffball", "name": "Puffball", "beads": 4, "weight": 15.0, "diff": 34, "moves": "floater", "size": 0.85,
		"body": Color8(200, 170, 110), "belly": Color8(240, 228, 196), "fin": Color8(160, 120, 70), "marks": "spots",
		"text": "(PLACEHOLDER) Puffs up when it's cross, which is always."},
	{"id": "flat_flounder", "name": "Flat Flounder", "beads": 5, "weight": 12.0, "diff": 40, "moves": "sinker", "size": 1.0,
		"body": Color8(150, 120, 90), "belly": Color8(200, 176, 140), "fin": Color8(120, 94, 70), "marks": "spots",
		"text": "(PLACEHOLDER) Lies flat on the sea bed and hopes you'll go away."},
	{"id": "silver_mackerel", "name": "Silver Mackerel", "beads": 8, "weight": 9.0, "diff": 58, "moves": "darting", "size": 1.0,
		"body": Color8(70, 120, 150), "belly": Color8(214, 226, 230), "fin": Color8(50, 84, 110), "marks": "bands",
		"text": "(PLACEHOLDER) Quick as a flicked coin."},
	{"id": "coral_snapper", "name": "Coral Snapper", "beads": 12, "weight": 6.0, "diff": 68, "moves": "wobbly", "size": 1.1,
		"body": Color8(222, 82, 74), "belly": Color8(246, 170, 150), "fin": Color8(180, 50, 54), "marks": "",
		"text": "(PLACEHOLDER) Snaps at the line, the rod, and you."},
	{"id": "needlenose", "name": "Needlenose", "beads": 18, "weight": 4.0, "diff": 74, "moves": "darting", "size": 1.15,
		"body": Color8(60, 150, 140), "belly": Color8(190, 230, 210), "fin": Color8(40, 104, 110), "marks": "stripes",
		"text": "(PLACEHOLDER) All nose. Goes like an arrow."},
	{"id": "moonfin", "name": "Moonfin", "beads": 30, "weight": 1.6, "diff": 84, "moves": "sinker", "size": 1.25,
		"body": Color8(190, 200, 226), "belly": Color8(236, 240, 250), "fin": Color8(150, 160, 200), "marks": "glow",
		"text": "(PLACEHOLDER) Pale as the moon. The fisherman says he's seen one twice."},
	{"id": "old_whiskers", "name": "Old Whiskers", "beads": 60, "weight": 0.5, "diff": 93, "moves": "darting", "size": 1.4,
		"body": Color8(84, 92, 70), "belly": Color8(160, 156, 120), "fin": Color8(60, 64, 50), "marks": "spots",
		"text": "(PLACEHOLDER) The biggest fish in the cove. Older than the fisherman. Possibly older than the cove."},
]


## A random fish. `cast` (0..1) is how good the cast was: a long cast reaches
## deeper water, where the rarer fish (8 beads and up) are a bit more likely.
static func pick(cast: float, rng: RandomNumberGenerator) -> Dictionary:
	var total := 0.0
	var ws: Array[float] = []
	for f: Dictionary in LIST:
		var w: float = f.weight
		if int(f.beads) >= 8:
			w *= 0.6 + cast * 0.9
		ws.append(w)
		total += w
	var r := rng.randf() * total
	for i in LIST.size():
		r -= ws[i]
		if r <= 0.0:
			return LIST[i]
	return LIST[0]


static func by_id(id: String) -> Dictionary:
	for f: Dictionary in LIST:
		if f.id == id:
			return f
	return {}


## Draws the fish as chunky pixels on `c`, centred on `at`, facing right.
## `px` = screen pixels per fish pixel. `t` wiggles the tail.
static func draw_sprite(c: CanvasItem, f: Dictionary, at: Vector2, px: float, t := 0.0, silhouette := false) -> void:
	var s: float = f.get("size", 1.0)
	var hl := roundi(7 * s)     # half length of the body
	var hh := roundi(3.4 * s)   # half height
	var body: Color = f.body
	var belly: Color = f.belly
	var fin: Color = f.fin
	var outline := Color(0.1, 0.09, 0.12)
	if silhouette:
		body = Color(0.1, 0.16, 0.22)
		belly = body
		fin = body
	var wag := 1 if sin(t * 9.0) > 0 else 0
	var cells := {}   # Vector2i -> Color
	for y in range(-hh, hh + 1):
		for x in range(-hl, hl + 1):
			var nx := float(x) / hl
			var ny := float(y) / hh
			# a fish body: fatter towards the head (right), thinner at the tail
			var k := 1.0 - pow(absf(nx - 0.15), 2.0) * (1.25 if nx < 0 else 1.6)
			if ny * ny > k:
				continue
			var col := belly if y > hh * 0.25 else body
			match String(f.marks):
				"stripes":
					if not silhouette and y <= hh * 0.25 and posmod(x, 4) == 0:
						col = fin
				"spots":
					if not silhouette and posmod(x * 3 + y * 5, 7) == 0 and y < hh * 0.4:
						col = fin.darkened(0.15)
				"bands":
					if not silhouette and y < 0 and posmod(x + (y * 2), 5) < 2:
						col = fin
				"glow":
					if not silhouette and posmod(x + y, 3) == 0:
						col = col.lightened(0.25)
			cells[Vector2i(x, y)] = col
	# tail fan behind the body
	for i in range(1, roundi(4 * s) + 1):
		for y in range(-i - wag, i + 1 - wag):
			cells[Vector2i(-hl - i + 1, y)] = fin
	# back fin and belly fin
	for i in roundi(3 * s):
		cells[Vector2i(-1 + i - roundi(s), -hh - 1 + (i / 2))] = fin
	cells[Vector2i(1, hh)] = fin
	# eye
	if not silhouette:
		var ex := roundi(hl * 0.6)
		cells[Vector2i(ex, -1)] = Color(1, 1, 1)
		cells[Vector2i(ex + 1, -1)] = outline
		if f.id == "old_whiskers":   # whiskers
			for i in 4:
				cells[Vector2i(hl + i, 1 + i / 2)] = Color(0.85, 0.82, 0.7)
		if f.id == "needlenose":
			for i in 5:
				cells[Vector2i(hl + i, 0)] = fin
	# outline round the whole thing
	var out := {}
	for p: Vector2i in cells:
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not cells.has(p + d):
				out[p + d] = true
	for p: Vector2i in out:
		c.draw_rect(Rect2(at + Vector2(p) * px - Vector2(px, px) * 0.5, Vector2(px, px)), outline)
	for p: Vector2i in cells:
		c.draw_rect(Rect2(at + Vector2(p) * px - Vector2(px, px) * 0.5, Vector2(px, px)), cells[p])
