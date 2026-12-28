class_name MapLogic
extends OperationLogic
## Marks a sequence of places on a map.

var places: Array[Dictionary] = []
var targets: Array[Dictionary] = []
var marked: Array[String] = []
var cursor: int = 0


func _init(data: Dictionary = {}) -> void:
	super(data)
	for p: Dictionary in config.get("places", []):
		places.append(p)
	for t: Dictionary in config.get("targets", []):
		targets.append(t)
	message = prompt()


func prompt() -> String:
	if marked.size() >= targets.size():
		return ""
	return str(targets[marked.size()].get("prompt", "选择地点"))


func place(id: String) -> Dictionary:
	for p in places:
		if p.id == id:
			return p
	return {}


func move_cursor(step: int) -> void:
	if not is_playing() or places.is_empty():
		return
	cursor = posmod(cursor + step, places.size())
	changed.emit()


func mark(id: String) -> void:
	if not is_playing() or marked.has(id):
		return
	var want := str(targets[marked.size()].place)
	if id != want:
		_mistake("%s 不对，%s" % [place(id).get("name", id), config.get("wrong", "再想想电文")], str(config.get("fail", "多次标错，敌情判断失误")))
		return
	marked.append(id)
	if marked.size() >= targets.size():
		_succeed(str(config.get("success", "敌军动向已标出")))
		return
	message = prompt()
	changed.emit()
