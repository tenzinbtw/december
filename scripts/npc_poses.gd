class_name NpcPoses
extends RefCounted
## Extra NPC clips built in code from the townsfolk rig's bones (root, hips, spine,
## head, arm_L/R, leg_L/R, foot_L/R), so nobody needs re-exporting. The rig has no
## knees or elbows: sitting means legs straight out in front, chibi style.
##
## Bone space (same as the dive in character_model.gd): every bone points up at
## rest; a negative X angle swings an arm or leg forward, positive X tips the head
## or spine forward/down. Z spreads a limb sideways (positive = outward for _L;
## the R side is mirrored automatically). Y twists (head turning left/right).
##
##   sit    sitting on the ground or a bench, legs out, hands at the sides
##   fish   sitting, both hands on a rod in the lap, a little tug now and then
##   dig    sitting, leaning in and patting the sand (the kid at the sandcastle)
##   lookout  sitting leaning back on their hands, looking slowly left and right
##            (the lifeguard on her tower's deck, legs out over the edge)
##   ledge  lookout without looking around (while being talked to)
## Standing ones (the Green District militia, 2026-11-30):
##   watch       on guard, at ease, head slowly scanning left and right
##   salute      right paw up at the helmet brim (at the flag)
##   load        bent over a mortar tube, dropping a round in
##   binoculars  both paws up at the face, looking out (the scout on the tower)
##   gesture     talking with one paw, nodding (J. Otter pleading his case, the fox sentry)
## Downtown, the pig boss's door (2026-11-30):
##   crossed     big arms folded across the chest, eyes slowly sweeping the street (her bear bouncers)
##   loom        arms still folded, leaning in and glaring down (a bouncer while Joshpyn talks to him)
## Industry Island workers (2026-11-30):
##   clipboard  ticking crates off a clipboard (the dockhand)
##   tinker     bent over a job, both paws busy (the mechanic, the raccoon tinkerer)
##   weld       torch held steady at a seam (the welder)
##   rummage    bent right over a scrap pile, now and then holding something up
##   crank      turning a big valve wheel paw over paw (the pipe fitter)
## Downtown streets and inside the Golden Snout (2026-11-30):
##   slots   sitting at a slot machine: pull the lever, watch the reels, tap the button
##   cards   sitting at a card table, paws on the felt, now and then peeking at the hand
##   deal    a dealer behind the table, dealing out to each side
##   spin    the croupier: hand out over the wheel, a flick, watching it go round
##   shake   the bartender shaking a cocktail by the shoulder, then pouring
##   sip     standing with a drink, raising it now and then
##   slump   sitting at the bar, bent right over it, head hanging (lost it all)
##   phone   standing, head down over something held in both paws
##   sing    arms spread, head back, swaying (the busker in the rain)
##   mope    standing, head hung low, a slow shake of the head
## Marakkis, the desert bazaar (2026-11-30):
##   scoop   spice seller scooping from a basket into a paper cone held in the other paw
##   polish  holding a lantern up in the left paw, rubbing it with the right, now and then admiring it
##   pour    tea seller: teapot raised high in the right paw, a long pour down into the glass in the left
##   beat    beating a hanging rug with a stick, then a pause to look at it
##   drum    sitting on a rug, slapping a drum in the lap with both paws, head bobbing
##   sitsip  sitting on a cushion, a tea glass that comes up to the beak now and then
##   fill    bent right over the oasis lip, dipping a jug, then lifting it out
## Valxendo Keep guards (2026-12-01):
##   aim         archer: bow arm up level (the bow, carried flat, stands upright), string paw drawn
##               back to the chin, hold, loose, lower, look around
##   guard       swordsman: sword paw a little forward, shield arm up across the body, eyes scanning
##   sword_rest  the knight: both paws forward on the pommel of the planted sword, slow look round
## Joshpyn fishing (the fishing minigame, 2026-12-01):
##   rod    standing, both paws forward on the rod, now and then a little twitch
##   reel   standing, rod up, winding the reel hard, leaning back
## The Green District (2026-12-02):
##   march  the militia patrols: stiff legs kicked out, arms swinging high, chin up
##   climb  hand over hand up a ladder, knees up (Joshpyn; paused mid-step while he hangs still)
##   read   sitting, a book up in both paws, head bowed over it, now and then a page turned
##          (the open book itself: GreenDistrictLife.give_book, held by the left paw)
##   read_look  the same, looking up from the book (while being talked to)
##   beg    sitting on the ground, one paw held out, head low; now and then looks up at passers-by
##   tend   bent over the vegetable bed, both paws busy; now and then straightens up and stretches
##   paint  dabbing at the easel, palette paw out in front; steps back to squint at it
##   pick   bent right down over a plant, plucks it, pops it in the satchel at the side
## The general's speech (2026-12-02):
##   orate  the general on her crates: chin up, one paw jabbing out at the crowd, then a
##          sweep across them, the other paw behind her back
##   rally  fist punched up into the air, again and again (and the soldiers' answer)
## (In practice a POSITIVE Z brings an arm in across the body, as in "crossed".)

const BONES := ["root", "hips", "spine", "head", "arm_L", "arm_R", "leg_L", "leg_R", "foot_L", "foot_R"]
const SIT_LEGS := {"leg": [-88, 4], "foot": [0, 0]}

## name -> [fps, drop (true = hips down to the ground), frames]
## Each frame: part -> [x, z] or [x, z, y] degrees; "head" etc. "arm" covers both arms.
const CLIPS := {
	"watch": [1.5, false, [
		{"arm": [4, 8], "head": [0, 0, 0]},
		{"arm": [4, 8], "head": [0, 0, 18]},
		{"arm": [4, 8], "head": [0, 0, 18]},
		{"arm": [4, 8], "head": [0, 0, 0]},
		{"arm": [4, 8], "head": [0, 0, -18]},
		{"arm": [4, 8], "head": [0, 0, -18]},
	]],
	"salute": [2.0, false, [
		{"arm_R": [-152, -34], "arm_L": [0, 5], "head": [-3, 0], "spine": [-3, 0]},
		{"arm_R": [-152, -34], "arm_L": [0, 5], "head": [-3, 0], "spine": [-3, 0]},
	]],
	"load": [3.0, false, [
		{"arm": [-78, -12], "spine": [26, 0], "head": [14, 0]},
		{"arm": [-78, -12], "spine": [26, 0], "head": [14, 0]},
		{"arm": [-62, -12], "spine": [30, 0], "head": [18, 0]},
		{"arm": [-20, 6], "spine": [4, 0], "head": [-6, 0]},
		{"arm": [-20, 6], "spine": [2, 0], "head": [-10, 0]},
		{"arm": [-50, -4], "spine": [12, 0], "head": [4, 0]},
	]],
	"binoculars": [1.5, false, [
		{"arm": [-138, -24], "head": [-6, 0, 0], "spine": [-2, 0]},
		{"arm": [-138, -24], "head": [-6, 0, 12], "spine": [-2, 0, 6]},
		{"arm": [-138, -24], "head": [-6, 0, 12], "spine": [-2, 0, 6]},
		{"arm": [-138, -24], "head": [-6, 0, -12], "spine": [-2, 0, -6]},
		{"arm": [-138, -24], "head": [-6, 0, -12], "spine": [-2, 0, -6]},
	]],
	"gesture": [3.0, false, [
		{"arm_R": [-40, -8], "arm_L": [-6, 6], "head": [4, 0]},
		{"arm_R": [-58, -4], "arm_L": [-6, 6], "head": [0, 0]},
		{"arm_R": [-34, -14], "arm_L": [-10, 6], "head": [5, 0, 6]},
		{"arm_R": [-52, -2], "arm_L": [-6, 6], "head": [2, 0, 6]},
		{"arm_R": [-12, 4], "arm_L": [-6, 6], "head": [0, 0]},
		{"arm_R": [-12, 4], "arm_L": [-6, 6], "head": [3, 0]},
	]],
	"crossed": [1.2, false, [
		{"arm": [-74, 40], "spine": [-4, 0], "head": [-2, 0, 0]},
		{"arm": [-74, 40], "spine": [-4, 0], "head": [-2, 0, 0]},
		{"arm": [-74, 40], "spine": [-4, 0, 4], "head": [-2, 0, 14]},
		{"arm": [-74, 40], "spine": [-4, 0, 4], "head": [-2, 0, 14]},
		{"arm": [-74, 40], "spine": [-4, 0], "head": [-2, 0, 0]},
		{"arm": [-74, 40], "spine": [-4, 0, -4], "head": [-2, 0, -14]},
		{"arm": [-74, 40], "spine": [-4, 0, -4], "head": [-2, 0, -14]},
	]],
	"loom": [1.0, false, [
		{"arm": [-74, 40], "spine": [8, 0], "head": [12, 0]},
		{"arm": [-74, 40], "spine": [9, 0], "head": [14, 0, 4]},
	]],
	# Industry Island workers (2026-11-30)
	"clipboard": [2.0, false, [   # left paw holds the board, right paw writes, looks up now and then
		{"arm_L": [-62, -22], "arm_R": [-52, -8], "head": [18, 0]},
		{"arm_L": [-62, -22], "arm_R": [-58, -14], "head": [18, 0]},
		{"arm_L": [-62, -22], "arm_R": [-52, -8], "head": [18, 0]},
		{"arm_L": [-62, -22], "arm_R": [-58, -14], "head": [18, 0]},
		{"arm_L": [-58, -22], "arm_R": [-20, 4], "head": [-4, 0, 14]},
		{"arm_L": [-58, -22], "arm_R": [-20, 4], "head": [-4, 0, 14]},
	]],
	"tinker": [4.0, false, [      # bent over a job, both paws busy
		{"arm_L": [-62, -12], "arm_R": [-48, -8], "spine": [22, 0], "head": [14, 0]},
		{"arm_L": [-50, -10], "arm_R": [-64, -12], "spine": [22, 0], "head": [16, 0]},
		{"arm_L": [-62, -12], "arm_R": [-56, -6], "spine": [24, 0], "head": [14, 0, 6]},
		{"arm_L": [-56, -10], "arm_R": [-66, -14], "spine": [22, 0], "head": [16, 0, 6]},
		{"arm_L": [-60, -12], "arm_R": [-48, -8], "spine": [20, 0], "head": [10, 0]},
		{"arm_L": [-60, -12], "arm_R": [-48, -8], "spine": [20, 0], "head": [10, 0]},
	]],
	"weld": [6.0, false, [        # torch in the right paw held steady, a tiny jitter
		{"arm_R": [-72, -10], "arm_L": [-46, -2], "spine": [26, 0], "head": [20, 0]},
		{"arm_R": [-73, -11], "arm_L": [-46, -2], "spine": [26, 0], "head": [20, 0]},
		{"arm_R": [-72, -9], "arm_L": [-47, -2], "spine": [27, 0], "head": [20, 0]},
		{"arm_R": [-74, -10], "arm_L": [-46, -2], "spine": [26, 0], "head": [21, 0]},
	]],
	"rummage": [3.0, false, [     # bent right over, digging through a scrap pile
		{"arm_L": [-38, -8], "arm_R": [-22, -6], "spine": [36, 0], "head": [18, 0]},
		{"arm_L": [-24, -6], "arm_R": [-40, -8], "spine": [38, 0], "head": [20, 0, 8]},
		{"arm_L": [-40, -10], "arm_R": [-26, -4], "spine": [36, 0], "head": [18, 0]},
		{"arm_L": [-26, -6], "arm_R": [-42, -10], "spine": [38, 0], "head": [20, 0, -8]},
		{"arm_L": [-70, -16], "arm_R": [-8, 6], "spine": [10, 0], "head": [-4, 0]},   # holds something up to look at it
		{"arm_L": [-70, -16], "arm_R": [-8, 6], "spine": [10, 0], "head": [-2, 0, 10]},
	]],
	"crank": [3.0, false, [       # turning a big valve wheel round, paw over paw
		{"arm_L": [-96, -20], "arm_R": [-66, -6], "spine": [6, 0]},
		{"arm_L": [-82, -10], "arm_R": [-80, -10], "spine": [8, 0]},
		{"arm_L": [-66, -6], "arm_R": [-96, -20], "spine": [6, 0]},
		{"arm_L": [-80, -10], "arm_R": [-82, -10], "spine": [8, 0]},
	]],
	# Downtown and the Golden Snout casino (2026-11-30)
	"slots": [3.0, true, [        # right paw up on the lever, pull, then watch the reels spin
		{"arm_R": [-128, -26], "arm_L": [-62, -6], "head": [-6, 0]},
		{"arm_R": [-96, -22], "arm_L": [-62, -6], "head": [-6, 0]},
		{"arm_R": [-60, -14], "arm_L": [-62, -6], "head": [-8, 0]},
		{"arm_R": [-30, -4], "arm_L": [-62, -6], "head": [-10, 0]},
		{"arm_R": [-30, -4], "arm_L": [-62, -6], "head": [-10, 0, 6]},
		{"arm_R": [-30, -4], "arm_L": [-62, -6], "head": [-10, 0, -6]},
		{"arm_R": [-30, -4], "arm_L": [-78, -10], "head": [-6, 0]},
		{"arm_R": [-30, -4], "arm_L": [-62, -6], "head": [-6, 0]},
		{"arm_R": [-128, -26], "arm_L": [-62, -6], "head": [-6, 0]},
	]],
	"cards": [2.0, true, [        # paws on the table, a peek at the hand
		{"arm": [-62, -14], "head": [8, 0], "spine": [6, 0]},
		{"arm": [-62, -14], "head": [8, 0], "spine": [6, 0]},
		{"arm_L": [-62, -14], "arm_R": [-96, -18], "head": [14, 0, 6], "spine": [8, 0]},
		{"arm_L": [-62, -14], "arm_R": [-96, -18], "head": [14, 0, 6], "spine": [8, 0]},
		{"arm": [-62, -14], "head": [2, 0, -10], "spine": [6, 0]},
		{"arm": [-62, -14], "head": [6, 0], "spine": [6, 0]},
	]],
	"deal": [3.0, false, [         # deals out to the left and the right of the table
		{"arm": [-64, -10], "spine": [10, 0], "head": [10, 0]},
		{"arm_L": [-64, -10], "arm_R": [-76, 18], "spine": [10, 0, -6], "head": [10, 0, -14]},
		{"arm_L": [-64, -10], "arm_R": [-80, 36], "spine": [10, 0, -8], "head": [10, 0, -20]},
		{"arm": [-64, -10], "spine": [10, 0], "head": [10, 0]},
		{"arm_R": [-64, -10], "arm_L": [-76, 18], "spine": [10, 0, 6], "head": [10, 0, 14]},
		{"arm_R": [-64, -10], "arm_L": [-80, 36], "spine": [10, 0, 8], "head": [10, 0, 20]},
	]],
	"spin": [3.0, false, [         # croupier: a flick of the wheel, then watching the ball
		{"arm_R": [-74, -14], "arm_L": [-10, 6], "spine": [10, 0], "head": [16, 0]},
		{"arm_R": [-80, 26], "arm_L": [-10, 6], "spine": [10, 0], "head": [16, 0, -8]},
		{"arm_R": [-30, 4], "arm_L": [-10, 6], "spine": [8, 0], "head": [18, 0, -14]},
		{"arm_R": [-30, 4], "arm_L": [-10, 6], "spine": [8, 0], "head": [18, 0, 0]},
		{"arm_R": [-30, 4], "arm_L": [-10, 6], "spine": [8, 0], "head": [18, 0, 14]},
		{"arm_R": [-30, 4], "arm_L": [-10, 6], "spine": [8, 0], "head": [18, 0, 0]},
		{"arm_R": [-58, 30], "arm_L": [-10, 6], "spine": [10, 0], "head": [-2, 0, 10]},   # waves the bets closed
		{"arm_R": [-30, 4], "arm_L": [-10, 6], "spine": [8, 0], "head": [6, 0]},
	]],
	"shake": [6.0, false, [        # the cocktail shaker going by his shoulder, then a pour
		{"arm": [-140, -26], "head": [-4, 0]},
		{"arm": [-112, -18], "head": [-2, 0]},
		{"arm": [-140, -26], "head": [-4, 0]},
		{"arm": [-112, -18], "head": [-2, 0]},
		{"arm": [-140, -26], "head": [-4, 0, 6]},
		{"arm": [-112, -18], "head": [-2, 0, 6]},
		{"arm": [-140, -26], "head": [-4, 0]},
		{"arm": [-112, -18], "head": [-2, 0]},
		{"arm_R": [-84, -6], "arm_L": [-50, -10], "spine": [10, 0], "head": [18, 0]},
		{"arm_R": [-84, -6], "arm_L": [-50, -10], "spine": [10, 0], "head": [18, 0]},
		{"arm_R": [-84, -6], "arm_L": [-50, -10], "spine": [10, 0], "head": [18, 0]},
		{"arm": [-50, -10], "head": [4, 0]},
	]],
	"sip": [1.5, false, [          # drink in the right paw, now and then up to the mouth
		{"arm_R": [-46, -8], "arm_L": [-6, 6], "head": [2, 0]},
		{"arm_R": [-46, -8], "arm_L": [-6, 6], "head": [2, 0, 10]},
		{"arm_R": [-46, -8], "arm_L": [-6, 6], "head": [2, 0, 10]},
		{"arm_R": [-124, -34], "arm_L": [-6, 6], "head": [-10, 0]},
		{"arm_R": [-46, -8], "arm_L": [-6, 6], "head": [2, 0]},
		{"arm_R": [-46, -8], "arm_L": [-6, 6], "head": [2, 0, -10]},
	]],
	"slump": [1.0, true, [         # bent over the bar, head hanging
		{"arm": [-70, -16], "spine": [26, 0], "head": [24, 0]},
		{"arm": [-70, -16], "spine": [26, 0], "head": [24, 0]},
		{"arm": [-70, -16], "spine": [28, 0], "head": [30, 0, 6]},
		{"arm": [-70, -16], "spine": [26, 0], "head": [24, 0]},
		{"arm": [-70, -16], "spine": [22, 0], "head": [10, 0]},   # a sigh
	]],
	"phone": [2.0, false, [        # head down over something in both paws
		{"arm": [-56, -22], "head": [22, 0]},
		{"arm_L": [-56, -22], "arm_R": [-60, -24], "head": [22, 0]},
		{"arm": [-56, -22], "head": [22, 0]},
		{"arm_L": [-60, -24], "arm_R": [-56, -22], "head": [24, 0, 4]},
		{"arm": [-56, -22], "head": [22, 0]},
		{"arm": [-56, -22], "head": [6, 0, -16]},   # looks up the street
	]],
	"sing": [2.0, false, [         # arms out, head back, swaying in the rain
		{"arm": [-50, 42], "head": [-14, 0], "spine": [-4, 6]},
		{"arm": [-58, 48], "head": [-16, 0, 6], "spine": [-4, 8]},
		{"arm": [-50, 42], "head": [-14, 0], "spine": [-4, 0]},
		{"arm": [-58, 48], "head": [-16, 0, -6], "spine": [-4, -8]},
		{"arm_R": [-150, -10], "arm_L": [-40, 40], "head": [-18, 0], "spine": [-6, 0]},
		{"arm": [-50, 42], "head": [-14, 0], "spine": [-4, -6]},
	]],
	"mope": [1.2, false, [         # head hung low, shakes it slowly
		{"arm": [2, 4], "spine": [10, 0], "head": [20, 0]},
		{"arm": [2, 4], "spine": [10, 0], "head": [20, 0]},
		{"arm": [2, 4], "spine": [10, 0], "head": [20, 0, 10]},
		{"arm": [2, 4], "spine": [10, 0], "head": [20, 0, -10]},
		{"arm": [2, 4], "spine": [10, 0], "head": [20, 0]},
	]],
	# Marakkis (2026-11-30)
	"scoop": [3.0, false, [
		{"arm_R": [-42, -6], "arm_L": [-54, -12], "spine": [14, 0], "head": [14, 0]},
		{"arm_R": [-30, -2], "arm_L": [-54, -12], "spine": [18, 0], "head": [16, 0]},
		{"arm_R": [-30, -2], "arm_L": [-54, -12], "spine": [18, 0], "head": [16, 0]},
		{"arm_R": [-62, -12], "arm_L": [-56, -14], "spine": [10, 0], "head": [10, 0]},
		{"arm_R": [-70, -22], "arm_L": [-58, -14], "spine": [8, 0], "head": [12, 0, -6]},
		{"arm_R": [-70, -22], "arm_L": [-58, -14], "spine": [8, 0], "head": [12, 0, -6]},
		{"arm_R": [-20, 2], "arm_L": [-46, -10], "spine": [2, 0], "head": [0, 0, 8]},
		{"arm_R": [-20, 2], "arm_L": [-46, -10], "spine": [2, 0], "head": [0, 0, 8]},
	]],
	"polish": [4.0, false, [
		{"arm_L": [-70, -14], "arm_R": [-66, -26], "head": [12, 0]},
		{"arm_L": [-70, -14], "arm_R": [-58, -8], "head": [12, 0]},
		{"arm_L": [-70, -14], "arm_R": [-66, -26], "head": [12, 0]},
		{"arm_L": [-70, -14], "arm_R": [-58, -8], "head": [12, 0]},
		{"arm_L": [-70, -14], "arm_R": [-66, -26], "head": [12, 0, 4]},
		{"arm_L": [-70, -14], "arm_R": [-58, -8], "head": [12, 0, 4]},
		{"arm_L": [-124, -18], "arm_R": [-10, 4], "head": [-14, 0]},
		{"arm_L": [-124, -18], "arm_R": [-10, 4], "head": [-14, 0, 8]},
		{"arm_L": [-124, -18], "arm_R": [-10, 4], "head": [-14, 0, 8]},
	]],
	"pour": [2.0, false, [
		{"arm_R": [-150, -22], "arm_L": [-50, -14], "head": [12, 0], "spine": [-2, 0]},
		{"arm_R": [-150, -22], "arm_L": [-50, -14], "head": [14, 0], "spine": [-2, 0]},
		{"arm_R": [-150, -22], "arm_L": [-50, -14], "head": [14, 0], "spine": [-2, 0]},
		{"arm_R": [-104, -16], "arm_L": [-50, -14], "head": [10, 0], "spine": [0, 0]},
		{"arm_R": [-60, -14], "arm_L": [-50, -14], "head": [6, 0], "spine": [2, 0]},
		{"arm_R": [-60, -14], "arm_L": [-74, -18], "head": [-2, 0, 8], "spine": [0, 0]},
	]],
	"beat": [4.0, false, [
		{"arm_R": [-160, -12], "arm_L": [-10, 6], "spine": [-4, 0], "head": [-4, 0]},
		{"arm_R": [-70, -10], "arm_L": [-10, 6], "spine": [8, 0], "head": [2, 0]},
		{"arm_R": [-160, -12], "arm_L": [-10, 6], "spine": [-4, 0], "head": [-4, 0]},
		{"arm_R": [-70, -10], "arm_L": [-10, 6], "spine": [8, 0], "head": [2, 0]},
		{"arm_R": [-160, -12], "arm_L": [-10, 6], "spine": [-4, 0], "head": [-4, 0]},
		{"arm_R": [-70, -10], "arm_L": [-10, 6], "spine": [8, 0], "head": [2, 0]},
		{"arm_R": [-30, -4], "arm_L": [-10, 6], "spine": [0, 0], "head": [-2, 0, 10]},
		{"arm_R": [-30, -4], "arm_L": [-10, 6], "spine": [0, 0], "head": [-2, 0, 10]},
		{"arm_R": [-30, -4], "arm_L": [-10, 6], "spine": [0, 0], "head": [-2, 0, -10]},
		{"arm_R": [-30, -4], "arm_L": [-10, 6], "spine": [0, 0], "head": [-2, 0, -10]},
	]],
	"drum": [6.0, true, [
		{"arm_L": [-52, -16], "arm_R": [-34, -16], "head": [6, 0], "spine": [6, 0]},
		{"arm_L": [-34, -16], "arm_R": [-34, -16], "head": [2, 0], "spine": [4, 0]},
		{"arm_L": [-34, -16], "arm_R": [-52, -16], "head": [6, 0, 6], "spine": [6, 0]},
		{"arm_L": [-34, -16], "arm_R": [-34, -16], "head": [2, 0, 6], "spine": [4, 0]},
		{"arm_L": [-52, -16], "arm_R": [-34, -16], "head": [6, 0], "spine": [6, 0]},
		{"arm_L": [-52, -16], "arm_R": [-52, -16], "head": [8, 0], "spine": [6, 0]},
		{"arm_L": [-34, -16], "arm_R": [-34, -16], "head": [2, 0, -6], "spine": [4, 0]},
		{"arm_L": [-34, -16], "arm_R": [-34, -16], "head": [2, 0, -6], "spine": [4, 0]},
	]],
	"sitsip": [1.5, true, [
		{"arm_R": [-46, -10], "arm_L": [-20, 14], "head": [2, 0]},
		{"arm_R": [-46, -10], "arm_L": [-20, 14], "head": [2, 0, 10]},
		{"arm_R": [-46, -10], "arm_L": [-20, 14], "head": [2, 0, 10]},
		{"arm_R": [-118, -32], "arm_L": [-20, 14], "head": [-10, 0]},
		{"arm_R": [-46, -10], "arm_L": [-20, 14], "head": [2, 0]},
		{"arm_R": [-46, -10], "arm_L": [-20, 14], "head": [4, 0, -12]},
	]],
	"fill": [1.5, false, [
		{"arm": [-62, -10], "spine": [40, 0], "head": [18, 0]},
		{"arm": [-56, -10], "spine": [44, 0], "head": [20, 0]},
		{"arm": [-56, -10], "spine": [44, 0], "head": [20, 0]},
		{"arm": [-80, -12], "spine": [18, 0], "head": [6, 0]},
		{"arm": [-70, -12], "spine": [4, 0], "head": [-2, 0, 8]},
	]],
	# Valxendo Keep guards (2026-12-01)
	"aim": [1.5, false, [
		{"arm_L": [-40, 2], "arm_R": [-40, 14], "head": [0, 0]},
		{"arm_L": [-88, 0], "arm_R": [-86, 30], "head": [2, 0, 4]},
		{"arm_L": [-90, 0], "arm_R": [-96, 46], "spine": [0, 0, 6], "head": [2, 0, 8]},
		{"arm_L": [-90, 0], "arm_R": [-96, 46], "spine": [0, 0, 6], "head": [2, 0, 8]},
		{"arm_L": [-90, 0], "arm_R": [-96, 46], "spine": [0, 0, 6], "head": [2, 0, 8]},
		{"arm_L": [-92, 0], "arm_R": [-78, -14], "spine": [0, 0, 4], "head": [0, 0, 6]},   # loose!
		{"arm_L": [-60, 0], "arm_R": [-30, 4], "head": [-4, 0]},
		{"arm_L": [-10, 4], "arm_R": [-6, 6], "head": [0, 0, 14]},
		{"arm_L": [-10, 4], "arm_R": [-6, 6], "head": [0, 0, -10]},
	]],
	"guard": [1.2, false, [
		{"arm_R": [-30, -4], "arm_L": [-50, 8], "head": [0, 0, 0]},
		{"arm_R": [-30, -4], "arm_L": [-50, 8], "head": [0, 0, 0]},
		{"arm_R": [-30, -4], "arm_L": [-50, 8], "head": [0, 0, 16]},
		{"arm_R": [-30, -4], "arm_L": [-50, 8], "head": [0, 0, 16]},
		{"arm_R": [-30, -4], "arm_L": [-50, 8], "head": [0, 0, 0]},
		{"arm_R": [-30, -4], "arm_L": [-50, 8], "head": [0, 0, -16]},
		{"arm_R": [-30, -4], "arm_L": [-50, 8], "head": [0, 0, -16]},
	]],
	"sword_rest": [1.0, false, [
		{"arm_R": [-24, 16], "arm_L": [-30, 34], "spine": [-3, 0], "head": [-2, 0, 0]},
		{"arm_R": [-24, 16], "arm_L": [-30, 34], "spine": [-3, 0], "head": [-2, 0, 0]},
		{"arm_R": [-24, 16], "arm_L": [-30, 34], "spine": [-3, 0], "head": [-2, 0, 14]},
		{"arm_R": [-24, 16], "arm_L": [-30, 34], "spine": [-3, 0], "head": [-2, 0, 14]},
		{"arm_R": [-24, 16], "arm_L": [-30, 34], "spine": [-3, 0], "head": [-2, 0, 0]},
		{"arm_R": [-24, 16], "arm_L": [-30, 34], "spine": [-3, 0], "head": [-2, 0, -14]},
	]],
	# The Green District (2026-12-02)
	"orate": [3.0, false, [
		{"arm_R": [-70, -18], "arm_L": [14, 24], "head": [-8, 0], "spine": [-4, 0]},
		{"arm_R": [-86, -10], "arm_L": [14, 24], "head": [-4, 0], "spine": [2, 0]},
		{"arm_R": [-86, -10], "arm_L": [14, 24], "head": [-2, 0], "spine": [4, 0]},
		{"arm_R": [-64, -34, 20], "arm_L": [14, 24], "head": [-6, 0, 14], "spine": [-2, 0, 6]},
		{"arm_R": [-64, -40, -24], "arm_L": [14, 24], "head": [-6, 0, -14], "spine": [-2, 0, -6]},
		{"arm_R": [-30, -12], "arm_L": [14, 24], "head": [-8, 0], "spine": [-4, 0]},
	]],
	"rally": [4.0, false, [
		{"arm_R": [-176, -10], "arm_L": [-10, 8], "head": [-14, 0], "spine": [-6, 0]},
		{"arm_R": [-176, -10], "arm_L": [-10, 8], "head": [-14, 0], "spine": [-6, 0]},
		{"arm_R": [-140, -18], "arm_L": [-10, 8], "head": [-8, 0], "spine": [-2, 0]},
		{"arm_R": [-176, -10], "arm_L": [-10, 8], "head": [-14, 0], "spine": [-6, 0]},
	]],
	"march": [5.0, false, [
		{"leg_L": [-34, 0], "leg_R": [22, 0], "foot_L": [18, 0], "arm_L": [34, 4], "arm_R": [-56, 2], "spine": [-3, 0], "head": [-4, 0]},
		{"leg_L": [-6, 0], "leg_R": [4, 0], "arm_L": [8, 4], "arm_R": [-14, 4], "spine": [-3, 0], "head": [-4, 0]},
		{"leg_R": [-34, 0], "leg_L": [22, 0], "foot_R": [18, 0], "arm_R": [34, 4], "arm_L": [-56, 2], "spine": [-3, 0], "head": [-4, 0]},
		{"leg_R": [-6, 0], "leg_L": [4, 0], "arm_R": [8, 4], "arm_L": [-14, 4], "spine": [-3, 0], "head": [-4, 0]},
	]],
	"climb": [6.0, false, [
		{"arm_L": [-176, -4], "arm_R": [-112, -8], "leg_L": [-58, 0], "foot_L": [40, 0], "leg_R": [6, 0], "spine": [6, 0], "head": [-16, 0]},
		{"arm_L": [-150, -6], "arm_R": [-138, -6], "leg_L": [-30, 0], "foot_L": [22, 0], "leg_R": [-22, 0], "foot_R": [16, 0], "spine": [6, 0], "head": [-12, 0]},
		{"arm_R": [-176, -4], "arm_L": [-112, -8], "leg_R": [-58, 0], "foot_R": [40, 0], "leg_L": [6, 0], "spine": [6, 0], "head": [-16, 0]},
		{"arm_R": [-150, -6], "arm_L": [-138, -6], "leg_R": [-30, 0], "foot_R": [22, 0], "leg_L": [-22, 0], "foot_L": [16, 0], "spine": [6, 0], "head": [-12, 0]},
	]],
	"read": [1.0, true, [
		{"arm": [-84, 10], "head": [14, 0], "spine": [6, 0]},
		{"arm": [-84, 10], "head": [14, 0, 4], "spine": [6, 0]},
		{"arm": [-84, 10], "head": [15, 0, -3], "spine": [6, 0]},
		{"arm": [-84, 10], "head": [14, 0], "spine": [6, 0]},
		{"arm_L": [-84, 10], "arm_R": [-96, 24], "head": [14, 0, -6], "spine": [6, 0]},   # turns the page
		{"arm_L": [-84, 10], "arm_R": [-88, 16], "head": [12, 0], "spine": [6, 0]},
		{"arm": [-84, 10], "head": [14, 0, 4], "spine": [6, 0]},
		{"arm": [-84, 10], "head": [14, 0], "spine": [6, 0]},
	]],
	# the librarian looking up from her book while she talks (the book stays up in her paws)
	"read_look": [1.0, true, [
		{"arm": [-84, 10], "head": [-2, 0], "spine": [3, 0]},
		{"arm": [-84, 10], "head": [-3, 0, 3], "spine": [3, 0]},
	]],
	"beg": [1.2, true, [
		{"arm_R": [-56, -6], "arm_L": [-24, 16], "head": [20, 0], "spine": [10, 0]},
		{"arm_R": [-56, -6], "arm_L": [-24, 16], "head": [22, 0, 6], "spine": [10, 0]},
		{"arm_R": [-56, -6], "arm_L": [-24, 16], "head": [20, 0], "spine": [10, 0]},
		{"arm_R": [-72, -10], "arm_L": [-24, 16], "head": [-2, 0, -10], "spine": [4, 0]},   # looks up, paw out to a passer-by
		{"arm_R": [-74, -10], "arm_L": [-24, 16], "head": [-2, 0, 8], "spine": [4, 0]},
		{"arm_R": [-56, -6], "arm_L": [-24, 16], "head": [16, 0], "spine": [8, 0]},
		{"arm_R": [-30, 6], "arm_L": [-24, 16], "head": [24, 0], "spine": [12, 0]},      # gives up, paw back in the lap
	]],
	"tend": [3.0, false, [
		{"arm_L": [-42, -8], "arm_R": [-26, -6], "spine": [34, 0], "head": [16, 0]},
		{"arm_L": [-28, -6], "arm_R": [-44, -8], "spine": [36, 0], "head": [18, 0, 6]},
		{"arm_L": [-42, -8], "arm_R": [-26, -6], "spine": [34, 0], "head": [16, 0]},
		{"arm_L": [-28, -6], "arm_R": [-44, -8], "spine": [36, 0], "head": [18, 0, -6]},
		{"arm_L": [-42, -8], "arm_R": [-26, -6], "spine": [34, 0], "head": [16, 0]},
		{"arm_L": [-28, -6], "arm_R": [-44, -8], "spine": [36, 0], "head": [18, 0]},
		{"arm_L": [-10, 6], "arm_R": [-150, -18], "spine": [-4, 0], "head": [-6, 0]},    # straightens up, wipes the brow
		{"arm_L": [-10, 6], "arm_R": [-150, -18], "spine": [-6, 0], "head": [-8, 0, 8]},
		{"arm": [-6, 6], "spine": [0, 0], "head": [6, 0, -10]},                          # admires the bed
	]],
	"paint": [2.0, false, [
		{"arm_L": [-52, -24], "arm_R": [-86, -8], "head": [2, 0, 6]},
		{"arm_L": [-52, -24], "arm_R": [-80, -4], "head": [2, 0, 6]},
		{"arm_L": [-52, -24], "arm_R": [-90, -12], "head": [0, 0, 6]},
		{"arm_L": [-52, -24], "arm_R": [-80, -4], "head": [2, 0, 4]},
		{"arm_L": [-52, -24], "arm_R": [-60, -14], "head": [6, 0]},                     # brush to the palette
		{"arm_L": [-52, -24], "arm_R": [-86, -8], "head": [2, 0, 6]},
		{"arm_L": [-52, -24], "arm_R": [-80, -4], "head": [2, 0, 6]},
		{"arm_L": [-40, -20], "arm_R": [-34, 4], "spine": [-6, 0], "head": [-4, 0, -12]}, # leans back and squints at it
		{"arm_L": [-40, -20], "arm_R": [-34, 4], "spine": [-6, 0], "head": [-4, 0, -12]},
	]],
	# the rebel tagger and the militia's clean-up crew (v.0044)
	"spray": [4.0, false, [   # can up at the wall, sweeping side to side; now and then a nervous look back
		{"arm_R": [-112, -18], "arm_L": [-18, 8], "head": [-6, 0, 4]},
		{"arm_R": [-114, -6], "arm_L": [-18, 8], "head": [-6, 0, 2]},
		{"arm_R": [-112, 8], "arm_L": [-18, 8], "head": [-6, 0, -2]},
		{"arm_R": [-108, 16], "arm_L": [-18, 8], "head": [-6, 0, -4]},
		{"arm_R": [-104, 6], "arm_L": [-18, 8], "head": [-4, 0, -2]},
		{"arm_R": [-104, -8], "arm_L": [-18, 8], "head": [-4, 0, 2]},
		{"arm_R": [-108, -18], "arm_L": [-18, 8], "head": [-6, 0, 4]},
		{"arm_R": [-112, -6], "arm_L": [-18, 8], "head": [-6, 0, 2]},
		{"arm_R": [-112, 8], "arm_L": [-18, 8], "head": [-6, 0, -2]},
		{"arm_R": [-60, -6], "arm_L": [-14, 8], "head": [2, 0, 70], "spine": [0, 0, 18]},   # looks back over his shoulder
		{"arm_R": [-60, -6], "arm_L": [-14, 8], "head": [2, 0, 70], "spine": [0, 0, 18]},
		{"arm_R": [-60, -6], "arm_L": [-14, 8], "head": [2, 0, 60], "spine": [0, 0, 14]},
	]],
	"scrub": [5.0, false, [   # brush on the wall in little circles, leaning in
		{"arm_R": [-96, -10], "arm_L": [-24, 8], "spine": [8, 0], "head": [-4, 0]},
		{"arm_R": [-104, -2], "arm_L": [-24, 8], "spine": [8, 0], "head": [-5, 0]},
		{"arm_R": [-100, 8], "arm_L": [-24, 8], "spine": [8, 0], "head": [-4, 0]},
		{"arm_R": [-90, 4], "arm_L": [-24, 8], "spine": [8, 0], "head": [-3, 0]},
		{"arm_R": [-88, -6], "arm_L": [-24, 8], "spine": [8, 0], "head": [-3, 0]},
	]],
	"roll": [2.5, false, [    # a paint roller on a pole, up the wall and down again
		{"arm": [-128, -8], "spine": [-4, 0], "head": [-10, 0]},
		{"arm": [-112, -8], "spine": [-2, 0], "head": [-6, 0]},
		{"arm": [-92, -8], "spine": [2, 0], "head": [-2, 0]},
		{"arm": [-80, -8], "spine": [4, 0], "head": [0, 0]},
		{"arm": [-92, -8], "spine": [2, 0], "head": [-2, 0]},
		{"arm": [-112, -8], "spine": [-2, 0], "head": [-6, 0]},
	]],
	"pick": [3.0, false, [
		{"arm_L": [-20, 4], "arm_R": [-34, -8], "spine": [40, 0], "head": [20, 0]},
		{"arm_L": [-20, 4], "arm_R": [-26, -10], "spine": [42, 0], "head": [22, 0]},
		{"arm_L": [-20, 4], "arm_R": [-40, -8], "spine": [40, 0], "head": [20, 0, 6]},
		{"arm_L": [-20, 4], "arm_R": [-26, -10], "spine": [42, 0], "head": [22, 0]},
		{"arm_L": [-16, 4], "arm_R": [-70, -14], "spine": [8, 0], "head": [10, 0]},     # looks at what he's got
		{"arm_L": [-16, 4], "arm_R": [-14, 18], "spine": [4, 0], "head": [6, 0, -14]},  # into the satchel
		{"arm": [-6, 6], "spine": [0, 0], "head": [0, 0]},
	]],
	"sit": [3.0, true, [
		{"arm": [-8, 18], "head": [0, 0]},
		{"arm": [-8, 18], "head": [3, 0], "spine": [2, 0]},
	]],
	"fish": [4.0, true, [
		{"arm": [-55, -14], "head": [8, 0], "spine": [4, 0]},
		{"arm": [-55, -14], "head": [8, 0], "spine": [4, 0]},
		{"arm": [-55, -14], "head": [10, 0], "spine": [5, 0]},
		{"arm": [-55, -14], "head": [8, 0], "spine": [4, 0]},
		{"arm": [-55, -14], "head": [8, 0], "spine": [4, 0]},
		{"arm": [-70, -14], "head": [2, 0], "spine": [-2, 0]},   # tug!
		{"arm": [-62, -14], "head": [4, 0], "spine": [0, 0]},
		{"arm": [-55, -14], "head": [8, 0], "spine": [4, 0]},
	]],
	"dig": [4.0, true, [
		{"arm_L": [-50, -6], "arm_R": [-30, -6], "head": [18, 0], "spine": [16, 0]},
		{"arm_L": [-38, -6], "arm_R": [-48, -6], "head": [16, 0], "spine": [18, 0]},
		{"arm_L": [-30, -6], "arm_R": [-50, -6], "head": [18, 0], "spine": [16, 0]},
		{"arm_L": [-48, -6], "arm_R": [-38, -6], "head": [20, 0], "spine": [18, 0]},
	]],
	"ledge": [2.0, true, [
		{"arm": [24, 22], "spine": [-6, 0], "head": [4, 0, 0]},
	]],
	"lookout": [2.0, true, [
		{"arm": [24, 22], "spine": [-6, 0], "head": [4, 0, 0]},
		{"arm": [24, 22], "spine": [-6, 0], "head": [4, 0, 16]},
		{"arm": [24, 22], "spine": [-6, 0], "head": [4, 0, 26]},
		{"arm": [24, 22], "spine": [-6, 0], "head": [4, 0, 16]},
		{"arm": [24, 22], "spine": [-6, 0], "head": [4, 0, 0]},
		{"arm": [24, 22], "spine": [-6, 0], "head": [4, 0, -16]},
		{"arm": [24, 22], "spine": [-6, 0], "head": [4, 0, -26]},
		{"arm": [24, 22], "spine": [-6, 0], "head": [4, 0, -16]},
	]],
	"rod": [4.0, false, [
		{"arm": [-50, -14], "head": [10, 0], "spine": [3, 0]},
		{"arm": [-50, -14], "head": [10, 0], "spine": [3, 0]},
		{"arm": [-50, -14], "head": [12, 0], "spine": [4, 0]},
		{"arm": [-50, -14], "head": [10, 0], "spine": [3, 0]},
		{"arm": [-50, -14], "head": [10, 0], "spine": [3, 0]},
		{"arm": [-58, -14], "head": [6, 0], "spine": [1, 0]},
		{"arm": [-52, -14], "head": [8, 0], "spine": [2, 0]},
		{"arm": [-50, -14], "head": [10, 0], "spine": [3, 0]},
	]],
	"reel": [10.0, false, [
		{"arm_R": [-72, -14], "arm_L": [-48, -18], "head": [0, 0], "spine": [-8, 0]},
		{"arm_R": [-68, -14], "arm_L": [-40, -10], "head": [2, 0], "spine": [-7, 0]},
		{"arm_R": [-72, -14], "arm_L": [-52, -22], "head": [0, 0], "spine": [-8, 0]},
		{"arm_R": [-76, -14], "arm_L": [-44, -14], "head": [-2, 0], "spine": [-9, 0]},
]],
}


## Adds the clips to a townsperson's model (call once it's in the tree).
static func add_to(model: Node3D) -> void:
	var ap := model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var skel := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if ap == null or skel == null or skel.find_bone("hips") < 0 or not ap.has_animation("idle"):
		return
	var skel_path := String(ap.get_animation("idle").track_get_path(0)).get_slice(":", 0)
	var lib := ap.get_animation_library("")
	var hips_y := skel.get_bone_global_rest(skel.find_bone("hips")).origin.y
	var root_rest := skel.get_bone_rest(skel.find_bone("root")).origin
	for clip: String in CLIPS:
		if lib.has_animation(clip):
			continue
		var fps: float = CLIPS[clip][0]
		var drop: float = hips_y * 0.86 if CLIPS[clip][1] else 0.0
		var frames: Array = CLIPS[clip][2]
		var a := Animation.new()
		a.length = frames.size() / fps
		a.loop_mode = Animation.LOOP_LINEAR
		var tracks := {}
		for b: String in BONES:
			var t := a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(t, NodePath("%s:%s" % [skel_path, b]))
			a.track_set_interpolation_type(t, Animation.INTERPOLATION_NEAREST)
			tracks[b] = t
		var tp := a.add_track(Animation.TYPE_POSITION_3D)
		a.track_set_path(tp, NodePath("%s:root" % skel_path))
		a.track_set_interpolation_type(tp, Animation.INTERPOLATION_NEAREST)
		var ts := a.add_track(Animation.TYPE_SCALE_3D)
		a.track_set_path(ts, NodePath("%s:root" % skel_path))
		for i in frames.size():
			var pose: Dictionary = frames[i]
			var time := i / fps
			for b: String in BONES:
				a.track_insert_key(tracks[b], time, bone_rot(clip, pose, b))
			a.track_insert_key(tp, time, root_rest + Vector3(0, -drop, 0))
			a.track_insert_key(ts, time, Vector3.ONE)
		lib.add_animation(clip, a)


## How high the hips sit above the feet's ground level in a sitting pose (the root drops
## by 86% of the hip height), so a sitter can be lifted onto a stool: feet y = seat - this.
static func seated_hips(model: Node3D) -> float:
	var skel := model.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null or skel.find_bone("hips") < 0:
		return 0.0
	var hips_y := skel.get_bone_global_rest(skel.find_bone("hips")).origin.y
	return hips_y * 0.14 * skel.global_basis.get_scale().y


## The rotation a pose gives one bone (also used to aim held props).
static func bone_rot(clip: String, pose: Dictionary, b: String) -> Quaternion:
	var part := b.get_slice("_", 0)
	var v: Array = pose.get(b, pose.get(part, [0, 0]))
	if part in ["leg", "foot"] and CLIPS[clip][1] and not (pose.has(b) or pose.has(part)):
		v = SIT_LEGS[part]
	var right := b.ends_with("_R")
	var spread: float = v[1] * (-1.0 if right else 1.0)
	if part == "leg":
		spread = -spread   # legs hang down from the hip: same sign, opposite way
	var twist: float = v[2] if v.size() > 2 else 0.0
	return Quaternion(Vector3(0, 0, 1), deg_to_rad(spread)) * Quaternion(Vector3(0, 1, 0), deg_to_rad(twist)) \
		* Quaternion(Vector3(1, 0, 0), deg_to_rad(v[0]))
