# December: Lone Cove + Green District + Industry Island + Downtown Vancouver + Marakkis + Valxendo Keep + Kart Park + Bangboo City + Mount Muji prototype (Godot 4.7)

First walk-around + dialogue test. Joshpyn wakes up in Lone Cove, can walk around,
talk to Tenturong by the bonfire, and find his phone in the sand, which changes what
Tenturong says. **All dialogue is placeholder** (marked `(PLACEHOLDER)`).

## Area names vs file names
Player-facing names (loading screens, F9 warp menu) use the final area names. Scene and script
files keep their original working names so nothing else has to move:

| Area | Scenes / scripts | Leader |
|---|---|---|
| Lone Cove (night) | `main.tscn`, `beach_area.gd` | goldfish |
| Lone Cove (the next morning) | `beach_day.tscn`, `beach_day_area.gd`, `dialogue/beach_day.txt` | goldfish |
| The Green District | `overgrown_1.tscn`, `city_area.gd` | turtle general |
| Industry Island | `rust_yards_1.tscn`, `rust_yards_area.gd` | raccoon tinkerer |
| Downtown Vancouver | `neon_1.tscn`, `neon_area.gd` | pig |
| Marakkis | `dune_bazaar_1.tscn`, `bazaar_area.gd` | meerkat elder |
| Bangboo City | `bangboo_city_1.tscn`, `bangboo_area.gd` | octopus |
| Mount Muji | `mount_muji_1.tscn`, `mount_muji_area.gd` | snow leopard + panther |
| Valxendo Keep | `valxendo_keep_1.tscn`, `keep_area.gd` | wolf king |
| Kart Park | `kart_park_1.tscn`, `kart_park_area.gd` | horse |

## Townsfolk
Six ambient NPCs per area, spawned at runtime from the `TOWNSFOLK` table at the top of each area
script (`scripts/area_npcs.gd` drops them onto the ground and makes them talkable). Their
placeholder lines are in `dialogue/mount_muji.txt`, `dialogue/bangboo_city.txt` and
`dialogue/kart_park.txt`. Names are job titles for now: rename one in both its dialogue file and the
`TOWNSFOLK` table. The models come from one shared generator (project files
`characters/npcs/source/`: `roster.py` holds every character's spec), rigged with idle/walk plus
`chat`, `sweep`, `cheer` and `bow` loops; each is one atlas texture + a face (2 draw calls).

Lone Cove (daytime beach), The Green District and Industry Island have their own six each
(`beach_day_area.gd`, `city_area.gd`, `rust_yards_area.gd`; lines in `dialogue/beach_day.txt`,
`dialogue/green_district.txt`, `dialogue/industry_island.txt`). Their models come from a second
generator in project files `characters/npcs-west/source/` (`npcs.py` holds the specs). On the
daytime beach the Spiker and the Surfer play volleyball (`scripts/volleyball.gd`): a built-in net
and ball, a rally that loops, and it pauses while Joshpyn talks to either of them.
The Lone Cove folk also do their jobs: the lifeguard sits on her tower's deck scanning the sea,
the fisherman fishes from the beached rowboat (at night too, by lantern light: the only one out
then), the snack vendor wipes the counter of his stand and the beach kid pats the sandcastle.
Those poses (`sit`, `fish`, `dig`, `lookout`) are built in code from the townsfolk rig in
`scripts/npc_poses.gd`; the rod, lantern and stand are in `scripts/lone_cove_folk.gd`.

## Beads (the money)
Beads lie around every area except night Lone Cove: green = 1, blue = 5, yellow = 10. Walk
over one to pick it up; the total shows top left under the items. Each bead can only be picked
up once (they stay gone when you come back to an area). The walrus Snack Vendor on daytime Lone
Cove explains them (`dialogue/beach_day.txt`) and sells snacks for them: Kelp Chips 3, Sea Pop 5,
Clam Bun 10 (placeholders in `scripts/snacks.gd`; the dialogue buys one with `@ buy <name>`).
Snacks just go into his items for now.
Where they lie is the `PLACES` table at the top of `scripts/beads.gd` (`[x, y, z, value]` per
bead, one list per scene file). `tools/bead_scan.gd` picked the spots: run an area's scene with
`-- --bead-scan=12` to print fresh ones, or `-- --bead-shots=<folder>` to screenshot every bead.
The pickup chimes come from `tools/make_bead_sfx.py`.
Like the story flags, beads last for one play session: there is no save game yet.

## Version number
The top-right corner shows the build's version: the number of the pull request that shipped it,
as a dot and four digits (PR 14 = `v.0014`). It lives in `scripts/version.gd` (`NUMBER`): every
PR sets it to its own number.

Line endings: `.gitattributes` keeps every text file LF, so Git on Windows doesn't check files
out as CRLF and make Godot "change" project.godot and the scenes on every open.

## Open and run it
1. Install **Godot 4.7.2** (standard version, not .NET): https://godotengine.org/download
2. Start Godot, click **Import**, pick this folder's `project.godot`, then **Import & Edit**.
   The first open takes a minute while it imports the models.
3. Press **F5** (or the play button, top right) to run.

Or just run `build/December-Beach.exe` (Windows build, no install needed).

## Controls
| | Keyboard | Gamepad |
|---|---|---|
| Walk | WASD | left stick |
| Jump | Space | A |
| Dive (belly flop) | Space again in mid-air | A |
| Talk / pick up | E or Enter | X |
| Next line / pick a choice | Space, E, Enter or left click (W/S or arrows to move between choices) | A |
| Items | I or Tab (Esc closes) | Y |
| Look around (camera) | mouse (left/right arrows also swing it) | right stick |
| PS1 vertex wobble on/off | V | |
| Fullscreen | F11 | |
| Pause menu (resume, settings: volume, fullscreen, wobble; quit) | Esc (Esc again resumes) | Start |
| Free the mouse | open the pause menu; Resume (or a click in the game) grabs it again | |

Space used to be "talk"; it's jump now, so talking moved to E (standard for walk-around games).

## Lone Cove (the beach)
- Bigger beach with a rocky cliff at the back; the wooden stairs between the two tiki torches go
  up to the cliff top (an invisible ramp in the .glb, `stair_ramp`, is what you actually walk on).
- The phone (after talking to Tenturong) is tucked in the sandy gap between the rocks at the east
  end, past the lifeguard tower.
- You can wade into the shallows; an invisible wall stops you where the water gets deeper than
  `MAX_WADE_DEPTH` in `scripts/beach_area.gd`.
- A fog wall (`FogWall` node in `scenes/main.tscn`, `scripts/fog_wall.gd`) sits on the cliff top
  just past the stairs: it's the edge of this area, with an invisible wall inside it. Move it, or
  add more FogWall nodes, to separate other areas later.
- Walk into the beach ball to kick it (`scripts/beach_ball.gd`; it bounces and floats).
- Rebuild the beach: `NORENDER=1 python3 beach.py night` in `environments/source/`, then copy
  `beach-night.glb` to `assets/env/`.

## Lone Cove, the next morning (the gold shell quest)
- Sleeping on the beach chair (after Tenturong leaves) now wakes Joshpyn on the same beach in
  daylight (`scenes/beach_day.tscn`, model `assets/env/beach-day.glb` from `beach.py day`).
  Coming back from the Green District after that also lands you here, not on the night beach.
  Last night's bonfire is a burnt-out ring of stones, ash and charred logs with a wisp of smoke
  (made in code: `_add_burnt_bonfire()` in `beach_day_area.gd`).
- The Green District militia (fox = "Corporal", squirrel = "Private") stand in front of the cliff
  stairs. Walking up to them the first time plays `soldiers_stop`: a fine of one gold sea shell for
  sleeping on the beach. An invisible wall (`StairBlock`) keeps you off the stairs until you pay.
- The gold shell on the sand (near the stairs) won't be picked up: every [E] makes it pop into the
  sand and come up further east (`ShellTrail` markers P0..P3 in the scene, `scripts/hopping_shell.gd`).
  The fourth time it surfaces at the goldfish's feet on the open sand behind the east rocks, an
  eel snaps it up, and Joshpyn runs over.
- Shell game (`scripts/shell_game.gd`): three half coconut shells on an upturned crate. Watch which
  one the shell goes under, follow the shuffle, then **A/D or the arrow keys** to choose and
  **E / Space / Enter** (or 1, 2, 3) to pick. Three rounds in a row, each shuffle longer and faster
  (6, then 9 fast swaps, then 9 slightly slower ones for the final round). The shell starts each round
  under the coconut it finished the last one in, so it never jumps.
  One wrong pick: the eels shock Joshpyn and the game is over; talk to the goldfish to play again
  from round 1. Winning puts the Gold Sea Shell in your items; give it to either soldier.
- The goldfish is **Bubbly Guppo** (`npc_id` "bubbly guppo"). Talking to him opens a menu: play for
  the shell, "Where am I?", and "Can you charge my phone?" (the eel will, but only for a gun: flag
  `eel_wants_gun`; nothing gives a gun yet, `has_gun` is the hook). His eels talk as "Eel" with an
  eel-head portrait (`scripts/eel_speaker.gd`); `Eel [angry]:` swaps the eels' faces.
- Chase the shell to him BEFORE the soldiers fine you and he just says it's his: no game, nothing
  more to say (`guppo_mine`) until the soldiers have told Joshpyn about the fine.
- Everything said is in `dialogue/beach_day.txt` (all PLACEHOLDER). New stage directions there:
  `@ shell_game`, `@ eel_shock`, `@ get_gold_shell`, `@ take_item Gold Sea Shell`,
  `@ soldiers_step_aside`, `@ eel_face happy`. Area scripts can add their own cues by writing a `cue_<name>(args)` function.
- The goldfish's bowl and water are see-through now (`shaders/ps1_blend.gdshader`, switched on per
  model with `see_through` on its Model node).
- Dev: F9 has "Lone Cove (morning)" (key 2; Mount Muji moved to key 0). Autopilot test:
  `godot --path . res://scenes/beach_day.tscn -- --capture=/tmp/sq --shell-quest`.
  Sounds for it: `python3 tools/make_sfx_quest.py`.

## The Green District (area 1)
- Townsfolk at work (v.0041, `scripts/green_district_life.gd`): the Gardener tends two raised vegetable
  beds in the plaza's south-west corner, the Plant Collector walks a loop round the plaza picking wild
  herbs (each grows back after 30 s), the Painter paints the tree at her easel at the top of the plaza,
  the Librarian reads on the fountain rim, and the Veteran sits against the fountain begging for food
  (give him a snack from the walrus's stand: `@ give_snack`).
- The rebels (v.0041): a band in balaclavas and bandanas, ordinary clothes, AK-style rifles and pistols, camped on the flat roof at the plaza's
  south-west corner (ladders from the cross street and the main street). Leader = maned wolf, rebels =
  skunk, badger, magpie (the magpie walks the roof's edge). They never come down.
- The war questline (v.0047, `scripts/green_war.gd`, lines in the "THE WAR" part of
  `dialogue/green_district.txt`): when the general's speech ends, the Reporter (armadillo, yellow tee,
  red cap, a "!" over his head) is right in front of Joshpyn and tells him the rebels aren't gone. Then
  the General (camp) and the Rebel Leader (roof) each make an offer. Militia: take the rebels' flag off
  their pole and bring it to the general. Rebels: take the general's battle plans off her map table
  and bring them up to the roof. A yellow "!" (`scripts/quest_marker.gd`) marks who or what is next.
  Dev: `godot res://scenes/overgrown_1.tscn -- --war-test=<dir> [--rebels]` plays it through with screenshots.
- The Librarian holds an open book up in both paws (`GreenDistrictLife.give_book`, pose `read`).
- The militia's gun stockpile shows real-looking guns (`scripts/stockpile_guns.gd`: AK-style rifles,
  Makarov-style pistols on a table, drum-magazine SMGs, pump shotguns; the baked rifle cards are hidden).
- Militia patrols march (`march` in `scripts/npc_poses.gd`); Joshpyn climbs ladders hand over hand (`climb`).
- Walk into the fog on the cliff top (past the stairs) to go to the city. A loading screen
  (`scripts/game_state.gd`) covers the trip; the fog at the city's south end takes you back.
- Golden afternoon (the city opens after Joshpyn sleeps; that sleep scene isn't written yet, so the
  fog is open for testing). Grass, leaves and vines sway in the breeze, leaves fall around Joshpyn
  (`FallingLeaves` in `scenes/overgrown_1.tscn`) and a soft breeze loop plays.
- Layout: a long main street north from the beach, a cross street with a plaza in the middle (a dry
  fountain with a big tree growing out of it). The fog at the north, west and east street ends is
  where the next city areas join (north = Downtown Vancouver; slums, Bangboo City later), each its own scene so the
  game only loads one area at a time.
- Rebuild it: `NORENDER=1 python3 overgrown_1.py` in `environments/source/`, then copy
  `overgrown-1/overgrown-1.glb` to `assets/env/overgrown-1/`. Meshes named `col_*` get collision.
- Story flags and items carry between areas (`GameState`).

## Industry Island (area 1, "the Stilts")
- **How to get there:** F9 (dev warp) and pick Industry Island, or in the Green District walk west along the cross street into the
  fog at its west end. The fog on the Industry Island quay (east end) takes you back.
- Industrial slums west of Downtown Vancouver: a stilt-shack village over dirty water, smoggy dusk.
  You arrive on an old concrete quay (rail line from the city, containers, a crane). The main
  boardwalk runs west to a little market deck with red lanterns; branch walkways (wood and steel
  grating) loop north and south between the shacks.
- **Rooftop route:** some rows of shacks have flat tar roofs at 3 m. Wooden stairs go up from the
  walkways (step onto the landing at the bottom), planks join the roofs, and steel catwalks with
  railings cross over the walkways and the junctions. The longest stretch runs about 20 m along the
  main boardwalk.
- **Falling in:** jump or walk off an edge and you splash into the water; the screen fades and puts
  you back on the last walkway you stood on (`scripts/rust_yards_area.gd`).
- **The raccoon tinkerer's workshop** is on the concrete pier to the north, across the steel bridge:
  a brick workshop with a FIX-IT sign, three smokestacks, a half-built little plane and a scrap
  yard. The `WorkshopSpot` marker in front of the shutter door is where he'll stand.
- Smog: fog plus slow dithered smog puffs drifting around Joshpyn; smoke columns from every
  chimney (empties named `smoke_*` in the .glb); a burning oil drum on the market deck. Dithered
  fades come from `shaders/smoke_puff.gdshader`; the water slowly drifts (`shaders/murky_water.gdshader`).
- Sound: `yards_loop.wav` (rumble, distant machine hum, water lapping at the stilts, far-off clanks)
  and `splash.wav`, both made by `tools/make_yards_sfx.py`.
- Beyond the fog: Downtown Vancouver's lit towers to the east, more stilt shacks, cranes and
  smokestacks, and a rusted cargo ship run aground in the south with people living on its deck.
- The fog at the west end of the market walkway is where the deeper yards (a later area) will join.
- Rebuild it: `NORENDER=1 python3 rust_yards_1.py` in the project's `environments/source/`
  (textures in `rytex.py`), then copy `rust-yards-1/rust-yards-1.glb` and `smoke_puff.png` to
  `assets/env/rust-yards-1/`. Meshes named `col_*` get collision, `inv_*` get invisible collision
  (stair ramps, railing walls), `deco_*`/`far_*` none.

## Downtown Vancouver (area 1, "the Avenue")
- **How to get there:** in the Green District walk north up the main street into the fog at its
  north end, or press F9 (dev warp) and pick Downtown Vancouver. The fog at the south end of the
  avenue takes you back to the Green District.
- The hub north of the Green District, at night in the rain. Laid out like the Green District (an
  avenue north, a cross street, a square where they meet) but with thinner streets (6 m road and
  2 m pavements) and lived in: shopfronts with lit windows, neon and lightbox signs (all made-up
  names), shutters with graffiti, vending machines, AC units under the windows, balconies with
  laundry and plants, laundry lines and cables over the street, parked scooters and bikes, bins,
  beer crates, two vans, rooftop billboards and blinking antenna lights.
- Lighting: apartment windows and signs glow; street lamps and coloured shop light spill are real
  lights (no shadows, they fade out with distance). Rain falls round Joshpyn, with ripples.
- **Wet roads:** a mirrored camera renders the lights into a tiny 160x90 picture and the road,
  pavement and square read it back as chunky, posterised, dashed reflections
  (`shaders/neon_wet.gdshader`, set up in `scripts/neon_area.gd`). Puddles reflect the most.
- **The square:** a neon pylon with ad screens, three food carts (two steaming), benches and paper
  lanterns strung across it.
- **Two dead-end alleys:** west off the avenue just past the start, and north off the cross street
  on the east side. Bins, crates, laundry and a single bulb over a back door.
- **The pig's casino** (the Golden Snout, placeholder name) is on the east side of the avenue north
  of the square: marquee canopy with chaser bulbs, red carpet, velvet ropes, two gold pig statues
  and glowing gold doors. The `CasinoSpot` marker by the doors is where the pig boss will stand.
- The fog at the north end of the avenue goes to Valxendo Keep, the one at the east end of the cross
  street to Bangboo City. The west fog is closed for now.
- Sound: `neon_rain_loop.wav` (rain hiss, drips, low city hum, faint neon buzz) from
  `tools/make_neon_sfx.py`.
- Rebuild it: `python3 neon_1.py` in the project's `environments/source/` (textures in `ntex.py`),
  then copy `neon-1/neon-1.glb` and the three `*_wet.png` masks to `assets/env/neon-1/`.
  Meshes are merged per material in 16 m (ground) / 32 m (everything else) pieces. Empties
  `lamp_*` and `glow_RRGGBB_*` become lights, `steam_*` food-cart steam, `spot_casino` the marker.
- Dev: `godot res://scenes/overgrown_1.tscn -- --capture=DIR --neon-trip` walks there and back;
  `godot res://scenes/neon_1.tscn -- --neon-capture=DIR` takes a screenshot tour.

## Marakkis (area 1)
- **Getting there for now (temporary):** press **F9** anywhere in the game and then **3**
  (dev warp, `scripts/dev_warp.gd`, an autoload). Or open `scenes/dune_bazaar_1.tscn` in the
  editor and press Run Current Scene (F6 / Cmd+R). It isn't joined to the map yet: on the world map
  it sits in the far north-west, reached from the castle road.
- A sandstone market town on a mesa above a vast dune sea. Bright desert day, pixel sky with thin
  clouds (`shaders/desert_sky.gdshader`), heat shimmer on the horizon (`shaders/heat_haze.gdshader`,
  a band around Joshpyn that shifts what's behind it by whole pixels), sand grains blowing past.
- Walk-through: arrive on the road from the east (walk into the fog there to go to Valxendo Keep) > east gate with lanterns, a striped stall and a palm > the covered, lantern-lit souk >
  the market square (stalls, rugs, obelisk, oasis pool, the closed south gate = future sand road to
  Industry Island) > the domed hall on the north side (closed doors and two meerkat statues: the
  meerkat elder's spot, marker `Markers/LeaderSpot_MeerkatElder`) > west gate > ruined colonnade >
  temple pylon > the overlook at the cliff edge.
- Backdrop (looks only): the dune sea 40 m below, an avenue of meerkat statues leading to a giant
  meerkat sphinx about 1.25 km west (its head ~230 m up, wearing the striped royal headcloth),
  pyramids, temple ruins and a fallen obelisk.
- Rebuild it: `NORENDER=1 python3 dune_bazaar_1.py` in `environments/source/` (textures in
  `dtex.py`), then copy `dune-bazaar-1/dune-bazaar-1.glb` to `assets/env/dune-bazaar-1/`.
  `col_*` meshes get collision, `far_*` cast no shadows. Invisible walls follow the cliff edges
  (`scripts/bazaar_area.gd`).

## Where things are
- `dialogue/beach_night.txt`: **all the lines**, in plain text. The format is explained at the top
  of the file. Edit it in any text editor; no code needed. Lines look like
  `Tenturong [happy]: Hello!` and the `[happy]` swaps the face on the model and in the portrait.
  Flags (`needs:` / `sets:`) decide which conversation plays, which is how the phone changes the chat.
- `scenes/main.tscn`: the beach scene. Move Tenturong, the phone, lights etc. in the editor.
  `scenes/overgrown_1.tscn`: the first city area.
- `scripts/`: game logic (`game.gd` = shared by every area: talking, items, camera, spawning;
  `beach_area.gd` / `city_area.gd` = each area's own setup; `game_state.gd` = flags, items, loading screen; `player.gd`, `npc.gd`, `item.gd`,
  `dialogue_box.gd`, `character_model.gd` = faces and walk bob, `ps1_materials.gd` = the PS1 look).
- `shaders/`: PS1 surface shader (nearest-neighbour texels, vertex snapping) and the night sky.
- `assets/`: copies of the beach and character .glb files and face textures from the project folders.
  If a character is updated, copy the new .glb / faces over the old ones.

## How the PS1 look is done
- The whole game renders at **480x270** and is scaled up with nearest-neighbour (window 1440x810, 3x;
  fullscreen 1080p is exactly 4x). UI is drawn at the same low resolution with pixel fonts.
- Every imported material is swapped for a small shader: nearest texture filtering, flat lambert light,
  no specular, and vertices snapped to the low-res pixel grid (the wobble; V toggles it).
- Compatibility renderer (OpenGL), so it runs on older and low-end Windows PCs too.
- Bonfire embers are a particle effect. No rain on this beach yet (it would also be particles).

## Guesses and shortcuts to review
- **Tenturong is the one on the beach**: a guess. Any character can stand in (swap the model and faces).
- **The item is Joshpyn's phone** (no signal): a guess that fits "he's from the human world".
- **Joshpyn is rigged** with a simple shared skeleton (`tools/rig.py`, also in the project's
  `characters/rig/`): rigid parts, PS1-style. He has a choppy 12 fps skippy hop-walk (squash on landing, stretch on take-off) and a 6 fps idle.
  Tenturong is rigged the same way (idle at the fire, hop-walks over in the opening).
  "Waking up" is still a simple tip up from lying on his back.
- During a conversation the camera swings side-on to both characters; the portrait in the dialogue box
  is a live close-up of the speaker's 3D face.
- Footprints: small pixel prints on the sand and wet sand that fade after 30 s (`scripts/footprints.gd`).
- Inventory: items keep a picture and description (set on the item in the scene). The phone is a real
  little model now (`assets/props/phone/`, built by the project's `props/phone/source/build.py`).
- The deck chair was rebuilt as a proper folding chair (wood frame + striped sling) in the beach source.
- The moon is painted in the sky shader. No moon-path reflection on the sea yet.
- Invisible walls keep you out of the sea and off the far ends of the beach.

## Rigging another character
```
pip install bpy
python3 tools/rig.py path/to/samoyed.glb assets/characters/samoyed/samoyed.glb
```
The script reads the parts' names (Sleeve, Shoe, Head...) to decide which bone moves them, and
measures the hips, shoulders and neck from the model itself. A model with an AnimationPlayer
that has `walk` and `idle` plays them automatically; one without just bobs.

## Rebuilding the Windows .exe
Editor: **Project > Export > Windows Desktop > Export Project** (install export templates when it asks).
Command line: `godot --headless --path . --export-release "Windows Desktop" build/December-Beach.exe`

Fonts: Pixelify Sans and Press Start 2P, both SIL Open Font License (licences in `assets/fonts/`).

## Sound
- **Effects** (`assets/audio/sfx/`): made from scratch by `tools/make_sfx.py` (square/triangle
  waves and filtered noise, no samples), so they're ours. Change a function there and run
  `python3 tools/make_sfx.py` to regenerate.
- **Footsteps** sound different on every kind of ground, and landing after a jump or a drop
  does too. `tools/make_step_sfx.py` makes three takes of each (`step_<surface>_1..3.wav`) plus
  a landing (`land_<surface>.wav`): sand, wood, wooden stairs, rock, concrete, asphalt, grass,
  rubble, metal, steel grating, tin roofs, wet pavement, puddles, mud, rugs and sandstone.
  Which ground is which is decided in `scripts/surfaces.gd`: collision is made from meshes that
  are merged per material, so the material name says what you're standing on (`MATERIALS`
  there; an area can override, e.g. the overgrown city's building material is rubble when you
  stand on it). Flat decals with no collision (rugs, the casino carpet, manholes, grass
  patches) get a thin walk-through "patch" the foot ray sees. In the Neon District the step
  splashes where the road's puddle mask is bright (the same mask the reflections use).
  Stepping onto a wooden staircase (Rust Yards, beach) creaks once (`stairs_onto.wav`) and
  then each tread is a hollow knock. Volumes per surface: `STEP_TRIM` in `scripts/sound.gd`.
- **Voices** (`assets/audio/voice/`): babble syllables, also made by `tools/make_sfx.py` (a buzz
  shaped into a, e, i, o, u). As text types out, every other letter plays a syllable. Each
  character's pitch, timbre (soft / buzzy / chirpy) and volume are set with `voice:` lines at the
  top of `dialogue/beach_night.txt`. "Me" (Joshpyn's thoughts) uses Joshpyn's voice, quieter.
- **Ambience** (`assets/audio/ambience/`): CC0 recordings from OpenGameArt, cut into seamless
  loops (waves layered from three one-shots, fire crossfaded at the loop point, wind layered):

| File | Source | Author | Licence |
|---|---|---|---|
| waves_loop.ogg | https://opengameart.org/content/beach-ocean-waves (jasinski "alkaibeach" waves 1 to 3) | jasinski, uploaded by qubodup | CC0 |
| fire_loop.ogg | https://opengameart.org/content/fireplace-sound-loop | pagdev | CC0 |
| wind_loop.ogg (not used in Lone Cove) | https://opengameart.org/content/short-wind-sound | remaxim | CC0 |

- **Music** (`assets/audio/music/`): ours, written and synthesised for December by
  `tools/make_speech_music.py` (no samples). `green_speech_march.ogg` is the triumphant march
  under the general's speech: a fanfare, then a march that loops. Dialogue cues
  `@ music <name>` / `@ music_stop <seconds>` start and fade it (loop points in `MUSIC` in
  `scripts/cues.gd`). It has its own **Music** volume in the pause menu's Settings.
- Volume levels are saved in Godot's user folder (`settings.cfg`), so they stick between plays.

## Valxendo Keep (area 1)
- **How to get there:** walk north up the Downtown Vancouver avenue into the fog at its north end,
  or east out of Marakkis along the road into the fog, or press **F9** and pick Valxendo Keep.
  The fog on the south road goes back to Downtown Vancouver, the west road's fog to Marakkis and
  the east road's fog to Kart Park.
- The grey wolf king's castle: a chunky, toy-like, bold-coloured castle on a bright breezy day.
  Pale stone, fat round towers with tall royal-blue cone roofs, oversized merlons, banners, flags
  and bunting everywhere, all with the original Valxendo crest (a crowned grey wolf head on a blue
  shield, gold border).
- Walk-through: the road from the city across an open meadow with toy trees and flowers (just the
  castle, no village) > the moat and the
  wooden drawbridge > the gatehouse (two fat towers, raised portcullis, crest, big banners) > the
  courtyard (banner poles and bunting, a fountain with a little crowned wolf, a training yard with
  straw dummies, archery targets and weapon racks, striped pavilions, a cart) > stairs on both
  sides of the gate up to the wall walk > the grand stair up to the keep's terrace > the great door
  between two crowned wolf statues (marker `Markers/LeaderSpot_WolfKing`, where the wolf king will stand).
- The castle is compact (about 60 x 56 m inside the walls) and the moat runs all the way round it.
  The grass outside the moat is walkable on every side; a low stone kerb (with an invisible railing
  above it) lines both banks so Joshpyn can't fall in. The edge of the meadow has invisible walls
  too (the hills beyond are backdrop).
- Backdrop (looks only): rolling hills, toy trees, two far towers, snowy mountains, puffy clouds.
- Rebuild it: `python3 valxendo_keep_1.py` in the project's `environments/source/` (textures in
  `vtex.py`), then copy `valxendo-keep-1/valxendo-keep-1.glb` to `assets/env/valxendo-keep-1/`.
  Meshes named `col_*` get collision, `inv_*` hidden collision (stair ramps, railings).
- Dev: `godot res://scenes/valxendo_keep_1.tscn -- --keep-capture=DIR` takes a screenshot tour
  (`--walk-test` walks the stairs, the moat railing and the drawbridge and prints where he ends up).

## How the last three areas join up
```
Valxendo Keep --east road--> Kart Park --south road ("round the mountain")--> Bangboo City
                               |  \                                            /    |
                               |   east trail -> Mount Muji <- east path ----     west road
                               |                 (back trail north = Kart Park)    |
                                                                      Downtown Vancouver (east fog)
```
Every fog works both ways, so Kart Park, Bangboo City and Mount Muji are each one walk from the
other two. F9 lists all three as well (7, 8, 9).

All three are built the same way: a Python generator in the project's `environments/source/`
(shared helpers in `kit.py`; textures in `ktex.py` for Kart Park and `jtex.py` for the two
Japanese-inspired areas), then the .glb is copied to `assets/env/<area>/`. Each area script uses
`scripts/area_util.gd` (PS1 materials, collision from `col_*` / `inv_*` meshes, footstep surfaces,
invisible edge walls, lantern lights) and `scripts/area_capture.gd` for dev screenshots:
`godot res://scenes/<scene>.tscn -- --area-capture=DIR` (add `--walk-test` to walk the stairs,
bridges and railings and print where Joshpyn ends up). Sounds: `tools/make_area3_sfx.py` (kart
engine, Kart Park and Bangboo City ambience) and `snow` in `tools/make_step_sfx.py`.

## Kart Park (area 1)
- **How to get there:** walk east out of Valxendo Keep along the road into the fog, north out of
  Bangboo City up the north road, down the back trail from Mount Muji, or press **F9** and pick Kart Park.
- An everyday North American go-kart track on a sunny afternoon, no fantasy theming: the west road
  brings you into a parking lot (pickups, cars, a camper, a lot light, a big KART PARK sign on posts
  and a power line along the road), past the clubhouse (snack window with a striped awning, ticket
  window, picnic tables with umbrellas, a vending machine) to the track.
- The track: asphalt with red/white kerbs on the corners, tyre walls on the outside of the bends,
  a long main straight with a start/finish gantry (KART PARK, checkered line, start lights) and
  painted grid boxes, then a twisty infield section with a hairpin. Chain-link fence between the
  spectators and the track, with three gaps (one at the start line).
- An aluminium grandstand with a red roof (walk up the rows), the race-control tower at its south
  end with a checkered flag (marker `Markers/LeaderSpot_Horse` by its door, where the horse will
  stand), a kart garage with KART RENTALS over the doors and eight rental karts parked on the apron.
- **Four karts lap the track** (red, blue, yellow, green), slowing for the corners, keeping their
  distance and stopping if Joshpyn walks out in front of them. Each has its own little two-stroke
  engine sound that follows its speed (`kart_engine.wav`). The karts follow `kart_track.tres`,
  the racing line written by the build script.
- Floodlight poles, made-up billboards (TIRE BARN, FIZZ POP, BIG MOOSE BURGERS), pines and maples,
  rolling hills with pine forest, a water tower, Valxendo Keep's blue towers far to the west and
  Mount Muji far to the south-east.
- Exits: west road = Valxendo Keep, south road = Bangboo City, east trail = Mount Muji.
- Rebuild it: `python3 kart_park_1.py` in `environments/source/`, then copy `kart-park-1.glb`,
  `kart.glb` and `kart_track.tres` to `assets/env/kart-park-1/`.

## Bangboo City (area 1)
- **How to get there:** walk east along the Downtown Vancouver cross street into the fog, south
  from Kart Park, down the east path from Mount Muji, or press **F9** and pick Bangboo City.
- A Japanese-inspired river town at dusk (original designs: made-up shop marks, no real writing or
  brands). Arrive on the west road under a big red torii with stone lanterns, then **Lantern
  Street**: dark-timber townhouses with lattice fronts and glowing shoji, shop curtains, hanging
  signs, red and white paper lanterns under the eaves, strings of lanterns across the street and
  tall red banners.
- The riverside plaza (cherry trees, stone lanterns, benches, a little tea stall), then the **red
  arched bridge** over the river (walk up and over it; railings keep Joshpyn out of the water,
  which slowly flows). Rowboats tied up along the banks, a water wheel turning on the far bank.
- **The octopus's mansion** on the east bank: a walled compound (white plaster walls with tiled
  caps), a roofed gate with the octopus crest (an original round mon: a little octopus with eight
  curled arms), a raked-gravel garden with stepping stones, a koi pond, pines and stone lanterns,
  and the two-storey mansion with its veranda, lanterns and banners. Marker
  `Markers/LeaderSpot_Octopus` at the foot of its steps.
- The north road (cherry-tree avenue, a few houses) passes a little shrine (torii, lantern path,
  shrine hall with a rope and bell) and a five-tier red pagoda on its way to Kart Park. The path on
  the far bank goes east under another torii toward Mount Muji.
- Lanterns are real lights that flicker a little; cherry petals drift down round Joshpyn; evening
  sound of the river, crickets and a wind chime (`bangboo_loop.wav`).
- Mount Muji fills the sky to the north-east, its snow cap pink in the sunset.
- Rebuild it: `python3 bangboo_city_1.py` in `environments/source/`, then copy
  `bangboo-city-1.glb` to `assets/env/bangboo-city-1/`.

## Mount Muji (area 1)
- **How to get there:** the east path out of Bangboo City, the east trail out of Kart Park, or
  **F9** and pick Mount Muji.
- A snowy mountainside on a clear, cold late afternoon, snow falling the whole time. Up the trail
  from the valley (torii at the trailhead), past the **shrine terrace** (small shrine hall, a
  sacred rock with a rope round it, a temple bell under a little roof, a rack of wooden prayer
  plaques, stone lanterns), then the **torii stair**: 38 stone steps up a narrow gorge under a
  tunnel of 15 red torii, 5 m up to 16 m.
- **The shelf** at the top: the mountain lodge where the two leaders live (lit shoji, snowy roofs,
  veranda, lanterns, a smoking chimney; markers `Markers/LeaderSpot_SnowLeopard` and
  `Markers/LeaderSpot_Panther` either side of the door), a steaming **hot spring** with a rock rim,
  a bamboo screen and a little hut, and a **lookout** deck over the valley (Bangboo City's lit
  windows far below). The back trail north (through another torii) goes down to Kart Park.
- The summit towers above to the north. Footsteps crunch in the snow (new `snow` surface).
- Rebuild it: `python3 mount_muji_1.py` in `environments/source/`, then copy `mount-muji-1.glb`
  to `assets/env/mount-muji-1/`.

## Guesses to review (last three areas)
- Times of day: Kart Park sunny afternoon, Bangboo City dusk (so the lanterns glow), Mount Muji
  clear late afternoon with snowfall.
- Which exits lead where (above), and that the karts stop for Joshpyn instead of running him over.
- Leader spots: the horse by race control, the octopus at the mansion steps, the snow leopard and
  panther either side of the lodge door. No leader models yet.

