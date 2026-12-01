class_name PixelUI
extends RefCounted
## Chunky pixel-art rounded boxes for the minigame and shop screens (v.0039).
## Everything is drawn from whole-pixel rectangles on the 480 x 270 canvas, so
## the corners come out as little stair steps (no smoothing), just like the
## rest of the game once it's scaled up.
##
##   PixelUI.round_rect(canvas, rect, colour, radius)
##   PixelUI.inset(radius, row, height)   # how far row `row` is cut in at the sides


## How many pixels a row is cut in at each end, for a box `h` rows tall with
## corners of `radius` pixels. Row 0 is the top.
static func inset(radius: int, row: int, h: int) -> int:
	if radius <= 0:
		return 0
	var r := mini(row, h - 1 - row)   # distance from the nearest edge
	if r >= radius:
		return 0
	# a stepped quarter circle: how far in the arc is at this row
	var dy := float(radius) - r - 0.5
	return int(ceil(radius - sqrt(maxf(0.0, float(radius * radius) - dy * dy)) - 0.25))


## A filled box with stepped round corners.
static func round_rect(c: CanvasItem, r: Rect2, col: Color, radius: int) -> void:
	var x := roundi(r.position.x)
	var y := roundi(r.position.y)
	var w := roundi(r.size.x)
	var h := roundi(r.size.y)
	radius = mini(radius, mini(w, h) / 2)
	if radius <= 0:
		c.draw_rect(Rect2(x, y, w, h), col)
		return
	# the middle band in one go, then the corner rows one by one
	c.draw_rect(Rect2(x, y + radius, w, h - radius * 2), col)
	for row in radius:
		var i := inset(radius, row, h)
		c.draw_rect(Rect2(x + i, y + row, w - i * 2, 1), col)
		c.draw_rect(Rect2(x + i, y + h - 1 - row, w - i * 2, 1), col)


## A wooden panel (the fishing meter, the catch card, the snack shop): dark
## outline, light top-left edge, rope ties on the top and bottom edges.
static func wood_panel(c: CanvasItem, r: Rect2, radius := 6, hi := Color8(170, 120, 70),
		lo := Color8(120, 80, 46), edge := Color8(60, 38, 22), ties := true) -> void:
	round_rect(c, r.grow(1), edge, radius + 1)
	round_rect(c, r, hi, radius)
	round_rect(c, Rect2(r.position + Vector2(2, 2), r.size - Vector2(2, 2)), lo, maxi(radius - 1, 0))
	if not ties:
		return
	# rope lashings, in from the corners so the rounding shows
	var xs := [r.position.x + radius + 2, r.end.x - radius - 7]
	if r.size.x < radius * 2 + 16:
		xs = [r.position.x + r.size.x * 0.5 - 2.5]
	for x: float in xs:
		for y: float in [r.position.y - 1, r.end.y - 4]:
			c.draw_rect(Rect2(roundf(x), roundf(y), 5, 5), Color8(214, 190, 140))
			c.draw_rect(Rect2(roundf(x), roundf(y) + 2, 5, 1), Color8(150, 120, 80))


## Paint the corners of `r` (outside a `radius` rounding) in `col`: rounds off
## something already drawn square, by covering its corners in the colour
## around it.
static func mask_corners(c: CanvasItem, r: Rect2, col: Color, radius: int) -> void:
	var x := roundi(r.position.x)
	var y := roundi(r.position.y)
	var w := roundi(r.size.x)
	var h := roundi(r.size.y)
	for row in mini(radius, h / 2):
		var i := inset(radius, row, h)
		if i <= 0:
			continue
		for yy: int in [y + row, y + h - 1 - row]:
			c.draw_rect(Rect2(x, yy, i, 1), col)
			c.draw_rect(Rect2(x + w - i, yy, i, 1), col)
