class_name DialogueScript
extends RefCounted
## Reads the plain-text dialogue files in res://dialogue/ (the format is
## explained at the top of beach_night.txt).
##
## Each block becomes a list of steps:
##   {type="line", speaker, face, text}
##   {type="choice", options=[{text, target, needs, sets}]}
##   {type="jump", target, needs}
##   {type="flag", flag, on}
##   {type="cue", name, args}   (stage directions, run by scripts/cues.gd)

var blocks: Dictionary = {}   # name -> {talk, needs, sets, steps}
var order: Array[String] = []  # block names in file order
var voices: Dictionary = {}    # speaker name -> {pitch, timbre, volume}

static var _line_re := RegEx.create_from_string("^([^\\[:]+?)\\s*(?:\\[(\\w+)\\])?\\s*:\\s*(.*)$")
static var _flag_re := RegEx.create_from_string("^([+-])\\s*(\\w+)$")


static func load_file(path: String) -> DialogueScript:
	var d := DialogueScript.new()
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Can't open dialogue file %s" % path)
		return d
	var cur: Dictionary = {}
	var n := 0
	while not f.eof_reached():
		var s := f.get_line().strip_edges()
		n += 1
		if s.is_empty() or s.begins_with("#"):
			continue
		if s.to_lower().begins_with("voice:"):
			# voice: Name | pitch: 0.8 | timbre: buzzy | volume: 1
			var vp := s.substr(6).split("|")
			var v := {"pitch": 1.0, "timbre": "soft", "volume": 1.0}
			for opt in vp.slice(1):
				var kv := opt.split(":", true, 1)
				if kv.size() == 2:
					var k := kv[0].strip_edges().to_lower()
					var val := kv[1].strip_edges()
					if k == "timbre":
						v[k] = val
					else:
						v[k] = float(val)
			d.voices[vp[0].strip_edges()] = v
			continue
		if s.begins_with("==="):
			var parts := s.trim_prefix("===").split("|")
			cur = {"talk": "", "needs": [], "sets": [], "steps": []}
			_read_options(parts.slice(1), cur)
			var bname := parts[0].strip_edges()
			d.blocks[bname] = cur
			d.order.append(bname)
			continue
		if cur.is_empty():
			push_warning("%s:%d text outside a === block" % [path, n])
			continue
		var steps: Array = cur.steps
		if s.begins_with("?"):
			# a choice option; options on consecutive lines form one menu
			var opt := _read_arrow(s.substr(1), path, n)
			opt.text = opt.before
			if steps.size() > 0 and steps[-1].type == "choice":
				steps[-1].options.append(opt)
			else:
				steps.append({"type": "choice", "options": [opt]})
			continue
		if s.begins_with("->"):
			var j := _read_arrow(s, path, n)
			steps.append({"type": "jump", "target": j.target, "needs": j.needs})
			continue
		if s.begins_with("@"):
			# stage direction: "@ name arg arg" (camera moves, fades, characters acting)
			var words := s.substr(1).strip_edges().split(" ", false)
			if words.size() > 0:
				steps.append({"type": "cue", "name": words[0], "args": words.slice(1)})
			continue
		var fm := _flag_re.search(s)
		if fm:
			steps.append({"type": "flag", "flag": fm.get_string(2), "on": fm.get_string(1) == "+"})
			continue
		var m := _line_re.search(s)
		if m:
			steps.append({"type": "line", "speaker": m.get_string(1).strip_edges(), "face": m.get_string(2), "text": m.get_string(3)})
		else:
			# no "Name:" at the start = narration
			steps.append({"type": "line", "speaker": "", "face": "", "text": s})
	d._check(path)
	return d


## "text -> target | needs: a, !b | sets: c"
static func _read_arrow(s: String, path: String, n: int) -> Dictionary:
	var parts := s.split("|")
	var main := parts[0]
	var out := {"before": main.strip_edges(), "target": "", "needs": [], "sets": []}
	var at := main.find("->")
	if at >= 0:
		out.before = main.substr(0, at).strip_edges()
		out.target = main.substr(at + 2).strip_edges()
	else:
		push_warning("%s:%d missing '-> block_name'" % [path, n])
	_read_options(parts.slice(1), out)
	return out


static func _read_options(parts: Array, into: Dictionary) -> void:
	for p: String in parts:
		var kv := p.split(":", true, 1)
		if kv.size() < 2:
			continue
		var key := kv[0].strip_edges()
		var vals: Array = []
		for v in kv[1].split(","):
			if v.strip_edges() != "":
				vals.append(v.strip_edges())
		if key == "talk":
			into.talk = vals[0] if vals.size() > 0 else ""
		elif key == "needs" or key == "sets":
			into[key] = vals


## Warn about jumps to blocks that don't exist (typos), so the writer sees it.
func _check(path: String) -> void:
	for b in order:
		for st: Dictionary in blocks[b].steps:
			var targets: Array = []
			if st.type == "jump":
				targets.append(st.target)
			elif st.type == "choice":
				for o: Dictionary in st.options:
					targets.append(o.target)
			for t: String in targets:
				if t != "end" and t != "" and not blocks.has(t):
					push_warning("%s: block '%s' jumps to '%s', which doesn't exist" % [path, b, t])


## First block (in file order) for this NPC whose "needs" all hold.
func pick_talk(npc_id: String, flags: Dictionary) -> String:
	for b in order:
		var blk: Dictionary = blocks[b]
		if blk.talk == npc_id and needs_met(blk.needs, flags):
			return b
	return ""


## "a, !b" -> ["a", "!b"] (for needs written in the editor, e.g. on items)
static func split_flags(s: String) -> Array:
	var out: Array = []
	for v in s.split(","):
		if v.strip_edges() != "":
			out.append(v.strip_edges())
	return out


static func needs_met(needs: Array, flags: Dictionary) -> bool:
	for need: String in needs:
		if need.begins_with("!"):
			if flags.get(need.substr(1), false):
				return false
		elif not flags.get(need, false):
			return false
	return true
