class_name PowerLogic
extends OperationLogic
## Keeps an unstable power supply inside a safe band for a set time.

var level: float = 0.5
var low: float = 0.3
var high: float = 0.7
var duration: float = 12.0
var progress: float = 0.0
var out_time: float = 0.0
var grace: float = 1.5
var wobble_scale: float = 1.0
var _clock: float = 0.0


func _init(data: Dictionary = {}) -> void:
	super(data)
	duration = float(config.get("duration", 12.0))
	low = float(config.get("low", 0.3))
	high = float(config.get("high", 0.7))
	grace = float(config.get("grace", 1.5))
	wobble_scale = float(config.get("wobble", 1.0))
	message = "把电压保持在绿色区间"


func in_band() -> bool:
	return level >= low and level <= high


func tick(delta: float, input: float = 0.0) -> void:
	if not is_playing():
		return
	_clock += delta
	var wobble := (sin(_clock * 1.3) * 0.16 + sin(_clock * 2.9 + 1.0) * 0.08) * wobble_scale
	level = clampf(level + (wobble + input * 0.45) * delta, 0.0, 1.0)
	if in_band():
		out_time = 0.0
		progress += delta
		if progress >= duration:
			_succeed(str(config.get("success", "供电稳定，播出顺利")))
		return
	out_time += delta
	if out_time >= grace:
		out_time = 0.0
		level = 0.5
		_mistake("电压失控，播出中断了一下", "供电多次中断，播出失败")
