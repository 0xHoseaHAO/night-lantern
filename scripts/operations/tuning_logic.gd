class_name TuningLogic
extends OperationLogic
## Finds the target station on a 0-100 dial.

const DIAL_MAX := 100.0

var dial: float = 0.0
var target: float = 50.0
var callsign: String = ""
var lock_width: float = 6.0
var hear_range: float = 18.0
var time_limit: float = 45.0
var time_left: float = 45.0
var stations: Array[Dictionary] = []
var drift: float = 0.0
var _base_target: float = 0.0
var _clock: float = 0.0


func _init(data: Dictionary = {}) -> void:
	super(data)
	target = clampf(float(config.get("target", 50.0)), 0.0, DIAL_MAX)
	callsign = str(config.get("callsign", "XNA"))
	lock_width = maxf(0.5, float(config.get("lock_width", 6.0)))
	hear_range = maxf(lock_width, float(config.get("hear_range", 18.0)))
	dial = clampf(float(config.get("start", 0.0)), 0.0, DIAL_MAX)
	time_limit = float(config.get("time_limit", 45.0))
	time_left = time_limit
	drift = float(config.get("drift", 0.0))
	_base_target = target
	stations.append({"frequency": target, "callsign": callsign, "target": true})
	for decoy: Dictionary in config.get("decoys", []):
		stations.append({
			"frequency": clampf(float(decoy.get("frequency", 0.0)), 0.0, DIAL_MAX),
			"callsign": str(decoy.get("callsign", "")),
			"target": false,
		})
	message = "转动旋钮，寻找呼号 %s" % callsign


func set_dial(value: float) -> void:
	if not is_playing():
		return
	dial = clampf(value, 0.0, DIAL_MAX)
	changed.emit()


func turn(amount: float) -> void:
	set_dial(dial + amount)


func tick(delta: float) -> void:
	if not is_playing():
		return
	if drift > 0.0:
		_clock += delta
		target = clampf(_base_target + sin(_clock * 0.6) * drift, 0.0, DIAL_MAX)
		stations[0].frequency = target
	if time_limit <= 0.0:
		return
	time_left = maxf(0.0, time_left - delta)
	if time_left <= 0.0:
		_fail("时间耗尽，没有找到目标电台")


func nearest_station() -> Dictionary:
	var best: Dictionary = stations[0]
	for station in stations:
		if absf(float(station.frequency) - dial) < absf(float(best.frequency) - dial):
			best = station
	return best


func strength() -> float:
	var distance := absf(float(nearest_station().frequency) - dial)
	return clampf(1.0 - distance / hear_range, 0.0, 1.0)


func is_on_station() -> bool:
	return absf(float(nearest_station().frequency) - dial) <= lock_width / 2.0


func heard_callsign() -> String:
	if strength() < 0.6:
		return ""
	return str(nearest_station().callsign)


func lock() -> void:
	if not is_playing():
		return
	var station := nearest_station()
	if is_on_station() and bool(station.target):
		_succeed("已锁定 %s" % callsign)
	elif is_on_station():
		_mistake("这是 %s，不是目标电台" % station.callsign, "多次锁错电台，联络失败")
	else:
		_mistake("这里没有清晰的信号", "多次锁错电台，联络失败")
