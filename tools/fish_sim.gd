extends Node
## Dev: how catchable each fish is for a player with human reactions.
##   godot --headless --path . res://tools/fish_sim.tscn [-- fish_id ...]
## Plays every fish N times with a simulated player who sees the fish REACT
## seconds late and aims a little sloppily, and prints the catch rate.

const N := 20
const REACT := [0.2]   # a sharp player, an average one

class Sim:
	extends "res://scripts/fishing_game.gd"
	var delay := 0.2
	var hist: Array[float] = []
	var _hold := false
	var _next_change := 0
	var _err := 0.0
	var _tick := 0
	func _auto_hold() -> bool:
		# a person: sees the fish late, aims a bit off, and can only change
		# between holding and letting go every few frames
		_tick += 1
		hist.append(_fish_y)
		var lag := int(delay * 60.0)
		var seen: float = hist[maxi(0, hist.size() - 1 - lag)]
		_err = clampf(_err + _rng.randf_range(-1.5, 1.5), -10.0, 10.0)
		if _tick >= _next_change:
			var aim := seen - NET_H * 0.5 + _err
			var lead := _net_y + _net_v * 0.15
			var want := lead > aim
			if want != _hold:
				_hold = want
				_next_change = _tick + _rng.randi_range(4, 9)
		return _hold


func _ready() -> void:
	for d: float in REACT:
		print("--- reaction %.2f s" % d)
		var only := OS.get_cmdline_user_args()   # fish ids to test (none = all)
		for f: Dictionary in Fish.LIST:
			if not only.is_empty() and not String(f.id) in only:
				continue
			var won := 0
			var secs := 0.0
			for i in N:
				var g := Sim.new()
				g.delay = d
				g.line = FishingLine.new()
				g._rng.seed = i * 7919 + 13
				g._fish = f
				g._fish_y = g.TRACK_H * 0.75
				g._fish_target = -1.0
				g._net_y = g.TRACK_H - g.NET_H
				g._catch = g.CATCH_START
				g._state = g.REEL
				g.auto_skill = 1.0
				var steps := 0
				while g._state == g.REEL and steps < 60 * 45:
					g._t += 1.0 / 60.0
					g._step_reel(1.0 / 60.0)
					steps += 1
				if g._catch >= 1.0:
					won += 1
				secs += steps / 60.0
				g.line.free()
				g.free()
			print("%-16s diff %3d  caught %3d%%  avg %.1f s" % [f.name, f.diff, won * 100 / N, secs / N])
	get_tree().quit()
