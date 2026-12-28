class_name OperationLogic
extends RefCounted
## Shared state for the core operations. Holds no nodes, so it can be tested alone.

signal changed
signal succeeded
signal failed(reason: String)

enum State { PLAYING, SUCCEEDED, FAILED }

var config: Dictionary = {}
var state: State = State.PLAYING
var mistakes: int = 0
var max_mistakes: int = 3
var message: String = ""


func _init(data: Dictionary = {}) -> void:
	config = data.duplicate(true)
	max_mistakes = maxi(1, int(config.get("max_mistakes", 3)))


func is_playing() -> bool:
	return state == State.PLAYING


func mistakes_left() -> int:
	return maxi(0, max_mistakes - mistakes)


func _mistake(text: String, fail_reason: String) -> void:
	mistakes += 1
	message = text
	if mistakes >= max_mistakes:
		_fail(fail_reason)
	else:
		changed.emit()


func _succeed(text: String) -> void:
	if not is_playing():
		return
	state = State.SUCCEEDED
	message = text
	changed.emit()
	succeeded.emit()


func _fail(reason: String) -> void:
	if not is_playing():
		return
	state = State.FAILED
	message = reason
	changed.emit()
	failed.emit(reason)
