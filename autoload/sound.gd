extends Node
## Music, ambience and one-shot sound effects.

const SFX_DIR := "res://assets/audio/sfx/"
const UI_DIR := "res://assets/audio/ui/"
const POOL := 8

var music: AudioStreamPlayer
var ambience: AudioStreamPlayer
var muted: bool = false
var _pool: Array[AudioStreamPlayer] = []
var _next: int = 0
var _cache: Dictionary = {}
var _duck: Tween
var _quitting: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().auto_accept_quit = false
	music = _player(&"MusicDuck")
	ambience = _player(&"Ambience")
	for i in POOL:
		_pool.append(_player(&"SFX"))


func _player(bus: StringName) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p


func play_music(path: String) -> void:
	_loop(music, path)


func play_ambience(path: String) -> void:
	_loop(ambience, path)


func _loop(p: AudioStreamPlayer, path: String) -> void:
	if _quitting:
		return
	if path.is_empty():
		p.stop()
		p.stream = null
		return
	var stream := _stream(path)
	if p.stream == stream and p.playing:
		return
	p.stream = stream
	p.play()


func sfx(name: String, volume_db: float = 0.0) -> void:
	var path := SFX_DIR + name + ".wav"
	if ResourceLoader.exists(SFX_DIR + name + ".tres"):
		path = SFX_DIR + name + ".tres"
	_one_shot(path, &"SFX", volume_db)


func ui(name: String, volume_db: float = 0.0) -> void:
	_one_shot(UI_DIR + "ui_" + name + ".wav", &"UI", volume_db)


func _one_shot(path: String, bus: StringName, volume_db: float) -> void:
	if _quitting:
		return
	var p := _pool[_next]
	_next = (_next + 1) % POOL
	p.stream = _stream(path)
	p.bus = bus
	p.volume_db = volume_db
	p.play()


func _stream(path: String) -> AudioStream:
	if not _cache.has(path):
		_cache[path] = load(path)
	return _cache[path]


func duck(active: bool) -> void:
	if _quitting:
		return
	if _duck and _duck.is_valid():
		_duck.kill()
	_duck = AudioMix.duck_music(self, active)


func toggle_mute() -> void:
	muted = not muted
	AudioServer.set_bus_mute(0, muted)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()


func quit_game() -> void:
	if _quitting:
		return
	_quitting = true
	await release_all()
	get_tree().quit()


## Stops every audio player in the tree and waits until the audio thread lets go of them.
func release_all() -> void:
	_quitting = true
	if _duck and _duck.is_valid():
		_duck.kill()
	var root := get_tree().root
	for node in root.find_children("*", "AudioStreamPlayer", true, false):
		var p := node as AudioStreamPlayer
		p.stop()
		p.stream = null
	stop_all()
	get_tree().paused = true
	await get_tree().create_timer(0.15, true, false, true).timeout


func stop_all() -> void:
	for child in get_children():
		if child is AudioStreamPlayer:
			child.stop()
			child.stream = null
	_cache.clear()
