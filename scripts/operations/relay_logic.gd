class_name RelayLogic
extends OperationLogic
## Two radio teams take turns marching and working while battery and fuel are managed.

var legs: int = 4
var leg: int = 0
var working: int = 0
var battery: Array[int] = [3, 3]
var fuel: int = 2
var names: Array[String] = ["第一分队", "第六分队"]


func _init(data: Dictionary = {}) -> void:
	super(data)
	legs = int(config.get("legs", 4))
	fuel = int(config.get("fuel", 2))
	var start: Array = config.get("battery", [3, 2])
	battery = [int(start[0]), int(start[1])]
	if config.has("teams"):
		names.assign(config.teams)
	message = "%s 正在值守" % names[working]


func marching() -> int:
	return 1 - working


func charge() -> void:
	if not is_playing():
		return
	var m := marching()
	if fuel <= 0:
		message = "油料已经用完"
	elif battery[m] >= 3:
		message = "%s 电量已满" % names[m]
	else:
		fuel -= 1
		battery[m] = mini(3, battery[m] + 2)
		message = "用充电机为 %s 充电" % names[m]
	changed.emit()


func swap() -> void:
	if not is_playing():
		return
	var next := marching()
	if battery[next] <= 0:
		if fuel <= 0:
			_fail("两支分队都没有电了")
			return
		_mistake("%s 没电，先给它充电" % names[next], "电台断联，任务失败")
		return
	battery[next] -= 1
	working = next
	leg += 1
	if leg >= legs:
		_succeed("两支分队交替前进，电台始终在线")
		return
	message = "%s 接替值守，%s 开始行军" % [names[working], names[marching()]]
	changed.emit()
