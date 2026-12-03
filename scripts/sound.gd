extends Node
## Autoload "Sound": sound effects, beach ambience and babble voices, each on
## its own audio bus with its own volume (set in the Esc pause menu's Settings; levels are
## saved to user://settings.cfg).
##
## Sound effects are made by tools/make_sfx.py; ambience is CC0 (see README).
## Music (cutscenes) is ours, made by tools/make_speech_music.py.

const BUSES := ["Music", "Effects", "Ambience", "Voices"]
const DEFAULT_VOLUME := {"Music": 0.7, "Effects": 0.8, "Ambience": 0.7, "Voices": 0.8}
const SETTINGS := "user://settings.cfg"

var volume := DEFAULT_VOLUME.duplicate()

var _sfx: Dictionary = {}
var _voice: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _voice_player: AudioStreamPlayer
var _ambience: Array[Node] = []
var _music: AudioStreamPlayer
var _music_tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in BUSES:
		if AudioServer.get_bus_index(b) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, b)
			AudioServer.set_bus_send(i, "Master")
	_load_settings()
	for f in DirAccess.get_files_at("res://assets/audio/sfx"):
		if f.ends_with(".wav") or f.ends_with(".wav.import"):
			var key := f.get_basename().trim_suffix(".wav")
			_sfx[key] = load("res://assets/audio/sfx/%s.wav" % key)
	for f in DirAccess.get_files_at("res://assets/audio/voice"):
		if f.ends_with(".wav") or f.ends_with(".wav.import"):
			var key := f.get_basename().trim_suffix(".wav")
			_voice[key] = load("res://assets/audio/voice/%s.wav" % key)
	for i in 8:
		var p := AudioStreamPlayer.new()
		p.bus = "Effects"
		add_child(p)
		_pool.append(p)
	_voice_player = AudioStreamPlayer.new()
	_voice_player.bus = "Voices"
	add_child(_voice_player)
	_music = AudioStreamPlayer.new()
	_music.bus = "Music"
	add_child(_music)


# ------------------------------------------------------------ effects

## Play a sound effect by file name (without .wav). `vary` randomises pitch a little.
func play(sfx: String, vary := 0.0, vol_db := 0.0) -> void:
	var s: AudioStream = _sfx.get(sfx)
	if s == null:
		push_warning("No sound effect '%s'" % sfx)
		return
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = s
	p.pitch_scale = 1.0 + randf_range(-vary, vary)
	p.volume_db = vol_db
	p.play()


## How loud each kind of footstep is (dB), on top of the usual -4. Hard and
## ringing surfaces are turned down so walking never gets clattery.
const STEP_TRIM := {"metal": -3.0, "grate": -3.0, "tin": -4.0, "stairs_wood": -1.0,
		"rock": -1.0, "puddle": 1.0, "rug": 1.0, "grass": -1.0, "water": 1.0}
var _last_step_variant := 0


## A footstep on `surface` (see surfaces.gd), one of three takes, never the same twice in a row.
func step(surface := "sand") -> void:
	if not _sfx.has("step_%s_1" % surface):
		surface = "sand"
	var takes := 1
	while _sfx.has("step_%s_%d" % [surface, takes + 1]):
		takes += 1
	var k := randi_range(1, takes)
	if k == _last_step_variant and takes > 1:
		k = k % takes + 1
	_last_step_variant = k
	play("step_%s_%d" % [surface, k], 0.1, -4.0 + STEP_TRIM.get(surface, 0.0))


## Landing from a jump or a drop on `surface`.
func land(surface := "sand") -> void:
	var s := "land_" + surface
	if not _sfx.has(s):
		if surface != "sand" and _sfx.has("step_%s_1" % surface):
			play("step_%s_1" % surface, 0.08, 0.0 + STEP_TRIM.get(surface, 0.0))   # e.g. a splash in the shallows
			return
		s = "land"   # the original sand landing
	play(s, 0.08, -1.0 + STEP_TRIM.get(surface, 0.0))


# ------------------------------------------------------------ voices

## One babble syllable for `letter` in a character's voice.
## voice = {pitch, timbre, volume} from the dialogue file's "voice:" lines.
func babble(letter: String, voice: Dictionary, rising := false) -> void:
	var l := letter.to_lower()
	var vowel := "a"
	if l in ["a", "e", "i", "o", "u"]:
		vowel = l
	else:
		vowel = ["a", "e", "i", "o", "u"][l.unicode_at(0) % 5]
	var s: AudioStream = _voice.get("%s_%s" % [voice.get("timbre", "soft"), vowel])
	if s == null:
		return
	_voice_player.stream = s
	var pitch: float = voice.get("pitch", 1.0) * randf_range(0.93, 1.08)
	if rising:
		pitch *= 1.18
	_voice_player.pitch_scale = pitch
	_voice_player.volume_db = linear_to_db(voice.get("volume", 1.0))
	_voice_player.play()


# ------------------------------------------------------------ ambience

## Start a looping ambience track. With `at` (a Node3D) it is positional and
## gets louder as you walk closer (the bonfire); otherwise it plays everywhere.
func ambience(path: String, vol_db := 0.0, at: Node3D = null, unit_size := 3.0) -> void:
	var s: AudioStream = load(path)
	if s is AudioStreamOggVorbis:
		s.loop = true
	elif s is AudioStreamWAV:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = int(s.get_length() * s.mix_rate)
	var p: Node
	if at:
		var p3 := AudioStreamPlayer3D.new()
		p3.stream = s
		p3.volume_db = vol_db
		p3.unit_size = unit_size
		p3.max_db = 3.0
		p3.bus = "Ambience"
		at.add_child(p3)
		p3.play(randf() * s.get_length())
		p = p3
	else:
		var p2 := AudioStreamPlayer.new()
		p2.stream = s
		p2.volume_db = vol_db
		p2.bus = "Ambience"
		add_child(p2)
		p2.play(randf() * s.get_length())
		p = p2
	_ambience.append(p)


## Stops every ambience loop (used when moving to another area).
func clear_ambience() -> void:
	for p in _ambience:
		if is_instance_valid(p):
			p.queue_free()
	_ambience.clear()


# ------------------------------------------------------------ music

## Start a piece of music (res://assets/audio/music/<name>.ogg), fading in over
## `fade` seconds. With loop_from (seconds) it loops back to there at the end
## (e.g. past a fanfare that should only play once); -1 = plays once.
func music(name: String, vol_db := 0.0, fade := 0.6, loop_from := -1.0, loop_to := -1.0) -> void:
	var s := load("res://assets/audio/music/%s.ogg" % name) as AudioStreamOggVorbis
	if s == null:
		push_warning("No music '%s'" % name)
		return
	s = s.duplicate()
	s.loop = loop_from >= 0.0
	if s.loop:
		s.loop_offset = loop_from
	if _music_tween:
		_music_tween.kill()
	_music.stream = s
	_music.volume_db = -40.0 if fade > 0.0 else vol_db
	_music.play()
	_music_end = loop_to
	_music_loop_from = loop_from
	if fade > 0.0:
		_music_tween = create_tween()
		_music_tween.tween_property(_music, "volume_db", vol_db, fade)


var _music_end := -1.0
var _music_loop_from := -1.0

func _process(_delta: float) -> void:
	# an early loop end (the file has a tail after the last bar for when it plays out)
	if _music_end > 0.0 and _music.playing and _music.get_playback_position() >= _music_end:
		_music.seek(_music_loop_from + (_music.get_playback_position() - _music_end))


## Fade the music out over `fade` seconds and stop it.
func stop_music(fade := 1.5) -> void:
	if not _music.playing:
		return
	if _music_tween:
		_music_tween.kill()
	if fade <= 0.0:
		_music.stop()
		return
	_music_tween = create_tween()
	_music_tween.tween_property(_music, "volume_db", -40.0, fade)
	_music_tween.tween_callback(_music.stop)


# ------------------------------------------------------------ volume

func set_volume(bus: String, v: float) -> void:
	volume[bus] = clampf(v, 0.0, 1.0)
	_apply(bus)
	_save_settings()


func _apply(bus: String) -> void:
	var i := AudioServer.get_bus_index(bus)
	if i < 0:
		return
	var v: float = volume[bus]
	AudioServer.set_bus_mute(i, v <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))


func _load_settings() -> void:
	var c := ConfigFile.new()
	if c.load(SETTINGS) == OK:
		for b in BUSES:
			volume[b] = float(c.get_value("volume", b, volume[b]))
	for b in BUSES:
		_apply(b)


func _save_settings() -> void:
	var c := ConfigFile.new()
	c.load(SETTINGS)
	for b in BUSES:
		c.set_value("volume", b, volume[b])
	c.save(SETTINGS)
