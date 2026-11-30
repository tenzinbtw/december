extends Node
## Autoload "Diagnostics" (TEMPORARY, v.0032): finds out what floods the log with
## `Parameter "data.tree" is null` on Tenzin's Windows PC (the game never shows up).
##
## It writes a small report to user://diagnostics.txt, next to godot.log
## (Windows: %APPDATA%\Godot\app_userdata\December - Beach Prototype\):
##   - how far startup got (each autoload, the first frames, the current scene)
##   - the first few times each different error happens, with the script
##     backtrace when a script caused it (none = the engine itself)
##   - once a second for the first minute: frame number, scene, errors so far
## Remove once the cause is fixed.

const REPORT := "user://diagnostics.txt"
const DETAILED_PER_ERROR := 5     # full details for the first N of each kind of error
const HEARTBEAT_SECONDS := 60

var _logger: DiagLogger
var _lines: PackedStringArray = []
var _next_beat := 1.0
var _started := 0


class DiagLogger extends Logger:
	var mutex := Mutex.new()
	var counts := {}          # "file:line message" -> how many times
	var total := 0

	func _log_error(function: String, file: String, line: int, code: String, rationale: String,
			_editor_notify: bool, _error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
		var key := "%s:%d %s %s" % [file, line, function, code]
		mutex.lock()
		total += 1
		var n: int = counts.get(key, 0) + 1
		counts[key] = n
		if n <= DETAILED_PER_ERROR:
			var s := "ERROR #%d (%s) at frame %d, physics=%s, main thread=%s:\n  %s\n  in %s() %s:%d" % [
				n, key, Engine.get_process_frames(), Engine.is_in_physics_frame(),
				OS.get_thread_caller_id() == OS.get_main_thread_id(), rationale if rationale != "" else code,
				function, file, line]
			if script_backtraces.is_empty():
				s += "\n  (no script on the stack: the engine called this by itself)"
			for b in script_backtraces:
				s += "\n" + b.format(4)
			append_report(PackedStringArray([s]))   # written straight away: a frozen game never reaches _process
		mutex.unlock()

	static func append_report(lines: PackedStringArray) -> void:
		var f := FileAccess.open(REPORT, FileAccess.READ_WRITE)
		if f == null:
			f = FileAccess.open(REPORT, FileAccess.WRITE)
		if f == null:
			return
		f.seek_end()
		f.store_string("\n".join(lines) + "\n")

	func _log_message(_message: String, _error: bool) -> void:
		pass



func _init() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(REPORT))   # a fresh report every run
	_logger = DiagLogger.new()
	OS.add_logger(_logger)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_started = Time.get_ticks_msec()
	var tree := get_tree()
	_note("December diagnostics, %s, Godot %s, %s %s" % [
		Version.text(), Engine.get_version_info().string,
		OS.get_name(), OS.get_version()])
	_note("video: %s / %s, renderer %s" % [RenderingServer.get_video_adapter_name(),
		RenderingServer.get_video_adapter_vendor(), RenderingServer.get_current_rendering_method()])
	var acc := "?"
	if tree.has_method("is_accessibility_supported"):
		acc = "supported=%s enabled=%s" % [tree.call("is_accessibility_supported"),
			tree.call("is_accessibility_enabled") if tree.has_method("is_accessibility_enabled") else "?"]
	_note("accessibility (screen reader support): %s, setting=%s" % [acc,
		ProjectSettings.get_setting("accessibility/general/accessibility_support", "?")])
	tree.node_added.connect(_on_first_scene, CONNECT_ONE_SHOT)
	tree.scene_changed.connect(func(): _note("scene changed to %s" % _scene_name()))
	_flush()


func _on_first_scene(n: Node) -> void:
	_note("first node added after autoloads: %s" % n.get_path())


func _scene_name() -> String:
	var s := get_tree().current_scene
	return s.scene_file_path if s else "(none yet)"


func _process(_delta: float) -> void:
	var f := Engine.get_process_frames()
	if f in [1, 2, 5, 30]:
		_note("frame %d running, scene %s" % [f, _scene_name()])
	var t := (Time.get_ticks_msec() - _started) / 1000.0
	if t >= _next_beat and t <= HEARTBEAT_SECONDS + 1:
		_next_beat += 1.0
		_note("t=%ds frame %d, scene %s, %d errors so far" % [int(t), f, _scene_name(), _logger.total])
	_flush()


func _note(s: String) -> void:
	print("[diag] ", s)
	_lines.append(s)


func _flush() -> void:
	if not _lines.is_empty():
		DiagLogger.append_report(_lines)
		_lines.clear()


func _exit_tree() -> void:
	# a summary of every kind of error and how often it happened
	_logger.mutex.lock()
	_lines.append("summary at exit (%d errors):" % _logger.total)
	for k in _logger.counts:
		_lines.append("  %8d x %s" % [_logger.counts[k], k])
	_logger.mutex.unlock()
	_flush()
