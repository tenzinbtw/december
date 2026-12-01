class_name Snacks
extends RefCounted
## What the walrus's snack stand (daytime Lone Cove) sells for beads.
## The dialogue buys one with  "@ buy Kelp Chips"  (the name as written here):
## if Joshpyn has enough beads they're taken, the snack goes into his items and
## the flag "bought" switches on; if not, "cant_afford" switches on instead.
## Prices and names are placeholders: change them here and in the menu lines in
## dialogue/beach_day.txt. Snacks don't do anything yet besides sit in his items.

const MENU := {
	"Kelp Chips": {"price": 3, "icon": preload("res://assets/props/snacks/kelp_chips.png"),
		"description": "(PLACEHOLDER) Crunchy, salty, faintly green. From the walrus's snack stand."},
	"Sea Pop": {"price": 5, "icon": preload("res://assets/props/snacks/sea_pop.png"),
		"description": "(PLACEHOLDER) A fizzy can of sea pop. Ice cold, somehow."},
	"Clam Bun": {"price": 10, "icon": preload("res://assets/props/snacks/clam_bun.png"),
		"description": "(PLACEHOLDER) A sweet bun shaped like a clam, with jam inside. The walrus's pride."},
}
