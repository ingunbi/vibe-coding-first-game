extends Node
## Private playback only. Never touches the system volume or other audio buses.

const COAST = preload("res://sounds/coast.wav")
const CUES = {
	"jump": [preload("res://sounds/jump.wav"), -14.0],
	"land": [preload("res://sounds/land.wav"), -14.0],
	"step": [preload("res://sounds/step.wav"), -21.0],
	"match": [preload("res://sounds/match.wav"), -11.0],
	"bird": [preload("res://sounds/bird.wav"), -16.0],
	"splash": [preload("res://sounds/splash.wav"), -10.0],
	"ring": [preload("res://sounds/ring.wav"), -14.0],
	"light": [preload("res://sounds/light.wav"), -11.0],
	"miss": [preload("res://sounds/miss.wav"), -14.0],
	"gate": [preload("res://sounds/gate.wav"), -13.0],
	"win": [preload("res://sounds/win.wav"), -10.0],
	"click": [preload("res://sounds/click.wav"), -16.0],
}
const BED_DB := -14.0
var playback_enabled := DisplayServer.get_name() != "headless"
var _bed: AudioStreamPlayer
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _foot := false
var _muted := false
var _quiet := false


func _ready() -> void:
	if not playback_enabled:
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bed = AudioStreamPlayer.new()
	add_child(_bed)
	var shore := COAST.duplicate() as AudioStreamWAV
	shore.loop_mode = AudioStreamWAV.LOOP_FORWARD
	shore.loop_begin = 0
	shore.loop_end = roundi(shore.get_length() * shore.mix_rate)
	_bed.stream = shore
	_bed.volume_db = BED_DB - (11.0 if _quiet else 0.0)
	_bed.play()
	_bed.stream_paused = _muted
	for i in range(10):
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)


func cue(id: String) -> void:
	if _muted or _voices.is_empty() or not CUES.has(id):
		return
	var voice := _voices[_next]
	_next = (_next + 1) % _voices.size()
	voice.stream = CUES[id][0]
	voice.volume_db = float(CUES[id][1]) - (6.0 if _quiet else 0.0)
	voice.pitch_scale = 1.0
	if id == "step":
		_foot = not _foot
		voice.pitch_scale = 1.04 if _foot else 0.92
	voice.play()


func set_muted(value: bool) -> void:
	_muted = value
	if not is_instance_valid(_bed) or not _bed.is_inside_tree():
		return
	_bed.stream_paused = value
	if value:
		for voice in _voices:
			voice.stop()


func set_quiet(value: bool) -> void:
	_quiet = value
	if is_instance_valid(_bed) and _bed.is_inside_tree():
		_bed.volume_db = BED_DB - (11.0 if value else 0.0)
