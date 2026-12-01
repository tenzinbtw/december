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

## Things the walrus swaps for an item instead of beads. "@ trade Jawbreaker"
## takes the item named in "for" out of Joshpyn's items and gives him this one:
## the flag "traded" switches on, or "cant_trade" if he hasn't got it.
## After a trade the "for" item's has_ flag goes off and has_<name> goes on
## (has_pink_shell off, has_jawbreaker on).
const TRADES := {
	"Jawbreaker": {"for": "Pink Shell", "icon": preload("res://assets/props/snacks/jawbreaker.png"),
		"description": "(PLACEHOLDER) A jawbreaker as big as Joshpyn's fist, striped like a beach ball. Swapped for the Beach Kid's pink shell."},
}


## "Pink Shell" -> "has_pink_shell"
static func flag_for(item_name: String) -> String:
	return "has_" + item_name.to_lower().replace(" ", "_")
