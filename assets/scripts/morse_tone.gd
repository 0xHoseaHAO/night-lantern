class_name MorseTone
extends AudioStreamPlayer
## 700 Hz sine tone for telegraph keying. Hold with key_down()/key_up(),
## or play a fixed dot (1 unit) or dash (3 units).

@export var frequency: float = 700.0
@export var unit_seconds: float = 0.1
@export var fade_seconds: float = 0.005
@export var level_db: float = -6.0

const MIX_RATE := 44100

var _tween: Tween


func _ready() -> void:
	bus = &"SFX"
	stream = _make_loop()
	volume_db = -80.0


func _make_loop() -> AudioStreamWAV:
	# One second holds a whole number of cycles for integer frequencies.
	var frames := MIX_RATE
	var data := PackedByteArray()
	data.resize(frames * 2)
	var cycles := roundf(frequency)
	for i in frames:
		var s := sin(TAU * cycles * float(i) / float(frames))
		data.encode_s16(i * 2, int(s * 16000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = frames
	return wav


func key_down() -> void:
	_kill()
	if not playing:
		volume_db = -40.0
		play()
	_tween = create_tween()
	_tween.tween_property(self, "volume_db", level_db, fade_seconds)


func key_up() -> void:
	_kill()
	_tween = create_tween()
	_tween.tween_property(self, "volume_db", -60.0, fade_seconds)
	_tween.tween_callback(stop)


func play_dot() -> void:
	_play_units(1)


func play_dash() -> void:
	_play_units(3)


func _play_units(units: int) -> void:
	_kill()
	volume_db = -40.0
	play()
	var hold := maxf(unit_seconds * units - fade_seconds * 2.0, 0.0)
	_tween = create_tween()
	_tween.tween_property(self, "volume_db", level_db, fade_seconds)
	_tween.tween_interval(hold)
	_tween.tween_property(self, "volume_db", -60.0, fade_seconds)
	_tween.tween_callback(stop)


func _kill() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
