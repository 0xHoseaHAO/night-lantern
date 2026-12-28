class_name ChoiceLogic
extends OperationLogic
## A sequence of rounds in which the player picks the right option or options in order.

var rounds: Array[Dictionary] = []
var round_index: int = 0
var picked: Array[String] = []
var cursor: int = 0


func _init(data: Dictionary = {}) -> void:
	super(data)
	for r: Dictionary in config.get("rounds", []):
		rounds.append(r)
	message = str(config.get("start_message", "选出正确的一项"))


func current() -> Dictionary:
	return rounds[mini(round_index, rounds.size() - 1)]


func options() -> Array:
	return current().get("options", [])


func answers() -> Array:
	return current().get("answers", [])


func move_cursor(step: int) -> void:
	if not is_playing() or options().is_empty():
		return
	cursor = posmod(cursor + step, options().size())
	changed.emit()


func pick(id: String) -> void:
	if not is_playing() or picked.has(id):
		return
	var want := str(answers()[picked.size()])
	if id != want:
		_mistake(str(current().get("wrong", "不对，再看一看")), str(config.get("fail", "错误过多，任务失败")))
		return
	picked.append(id)
	if picked.size() < answers().size():
		message = "正确，继续下一项"
		changed.emit()
		return
	var done := str(current().get("done", "正确"))
	round_index += 1
	picked.clear()
	cursor = 0
	if round_index >= rounds.size():
		round_index = rounds.size() - 1
		picked.assign(answers().map(func(a: Variant) -> String: return str(a)))
		_succeed(str(config.get("success", done)))
		return
	message = done
	changed.emit()
