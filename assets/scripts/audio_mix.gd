class_name AudioMix
extends RefCounted
## Helpers for the bus layout in res://assets/audio/bus_layout.tres.
## Music players go on "MusicDuck"; the music slider controls "Music".


static func set_volume(bus_name: StringName, slider: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		push_error("No audio bus named %s" % bus_name)
		return
	var gain := clampf(slider, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, gain <= 0.0)
	if gain > 0.0:
		AudioServer.set_bus_volume_linear(idx, gain * gain)


static func duck_music(owner: Node, active: bool, amount_db: float = -12.0) -> Tween:
	var idx := AudioServer.get_bus_index(&"MusicDuck")
	var from := AudioServer.get_bus_volume_db(idx)
	var to := amount_db if active else 0.0
	var tw := owner.create_tween()
	tw.tween_method(func(db: float) -> void: AudioServer.set_bus_volume_db(idx, db), from, to, 0.25)
	return tw


## proximity: 0.0 far from the target signal, 1.0 locked on.
static func set_static_level(player: AudioStreamPlayer, proximity: float) -> void:
	player.volume_db = lerpf(-4.0, -30.0, clampf(proximity, 0.0, 1.0))
