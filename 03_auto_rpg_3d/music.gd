extends Node
## Locally mixed fantasy score and a capped, overlapping pool of combat cues.
const MARCH := preload("res://sounds/march.wav")
# Stream, volume, cooldown in milliseconds, random pitch range.
const CUES := {
	"click": [preload("res://sounds/click.wav"), -16.0, 35, 0.0],
	"start": [preload("res://sounds/start.wav"), -12.0, 150, 0.0],
	"swing": [preload("res://sounds/swing.wav"), -15.0, 85, 0.1],
	"hit": [preload("res://sounds/hit.wav"), -12.5, 85, 0.10],
	"crit": [preload("res://sounds/crit.wav"), -10.0, 100, 0.045],
	"death": [preload("res://sounds/death.wav"), -12.0, 120, 0.12],
	"loot": [preload("res://sounds/loot.wav"), -17.0, 130, 0.0],
	"skill": [preload("res://sounds/skill.wav"), -11.0, 170, 0.02],
	"guard": [preload("res://sounds/guard.wav"), -11.5, 140, 0.04],
	"parry": [preload("res://sounds/parry.wav"), -10.0, 140, 0.015],
	"heal": [preload("res://sounds/heal.wav"), -14.0, 200, 0.0],
	"warning": [preload("res://sounds/warning.wav"), -12.5, 300, 0.0],
	"boss": [preload("res://sounds/boss.wav"), -12.0, 250, 0.0],
	"clear": [preload("res://sounds/clear.wav"), -13.0, 200, 0.0],
	"win": [preload("res://sounds/win.wav"), -12.0, 750, 0.0],
	"defeat": [preload("res://sounds/defeat.wav"), -13.0, 500, 0.0]
}
const BED_DB := -18.0
var playback_enabled := DisplayServer.get_name() != "headless"
var _bed: AudioStreamPlayer
var _voices: Array[AudioStreamPlayer] = []
var _rng := RandomNumberGenerator.new()
var _last: Dictionary = {}
var _muted := false
var _quiet := false
var _next := 0

func _ready() -> void:
	if not playback_enabled:
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_bed = AudioStreamPlayer.new()
	add_child(_bed)
	var loop := MARCH.duplicate() as AudioStreamWAV
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_begin = 0
	loop.loop_end = roundi(loop.get_length() * loop.mix_rate)
	_bed.stream = loop
	_bed.volume_db = BED_DB - (9.0 if _quiet else 0.0)
	_bed.play()
	_bed.stream_paused = _muted
	for i in 14:
		var v := AudioStreamPlayer.new()
		add_child(v)
		_voices.append(v)

func cue(id: String) -> void:
	if _muted or _voices.is_empty() or not CUES.has(id):
		return
	var spec: Array = CUES[id]
	var now := Time.get_ticks_msec()
	if _last.has(id) and now - int(_last[id]) < int(spec[2]):
		return
	_last[id] = now
	for i in _voices.size():
		if not _voices[_next].playing:
			break
		_next = (_next + 1) % _voices.size()
	var voice := _voices[_next]
	_next = (_next + 1) % _voices.size()
	voice.stream = spec[0]
	voice.volume_db = float(spec[1]) - (5.0 if _quiet else 0.0)
	var variation := float(spec[3])
	voice.pitch_scale = 1.0 + _rng.randf_range(-variation, variation)
	voice.play()

func set_muted(value: bool) -> void:
	_muted = value
	if is_instance_valid(_bed) and _bed.is_inside_tree():
		_bed.stream_paused = value
		if value:
			for voice in _voices:
				voice.stop()
			_last.clear()

func set_quiet(value: bool) -> void:
	_quiet = value
	if is_instance_valid(_bed):
		_bed.volume_db = BED_DB - (9.0 if value else 0.0)

func finish() -> void:
	_muted=true
	for v in _voices:
		v.stop()
		v.stream=null
	if is_instance_valid(_bed):
		_bed.stop()
		_bed.stream=null