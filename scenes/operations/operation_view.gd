class_name OperationView
extends VBoxContainer
## Base scene for a core operation. Call setup() before or after adding it to the tree.

signal succeeded
signal failed(reason: String)
signal status_changed(text: String, lives: int)
signal prop_state(prop: String, anim: String)

var config: Dictionary = {}
var logic: OperationLogic
var help_text: String = ""
var _seen_mistakes: int = 0


func setup(data: Dictionary) -> void:
	config = data.duplicate(true)
	if is_node_ready():
		retry()


func panel_width() -> float:
	return 216.0


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 3)
	var goal := str(config.get("goal", ""))
	if not goal.is_empty():
		var goal_label := UiKit.wrapped(goal, UiKit.ACCENT)
		goal_label.custom_minimum_size.x = panel_width() - 12.0
		add_child(goal_label)
	_build()
	retry()


func retry() -> void:
	logic = _create_logic()
	_seen_mistakes = 0
	logic.changed.connect(_refresh)
	logic.succeeded.connect(_on_succeeded)
	logic.failed.connect(_on_failed)
	_on_reset()
	_refresh()


func _on_succeeded() -> void:
	succeeded.emit()


func _on_failed(reason: String) -> void:
	failed.emit(reason)


func _refresh() -> void:
	if logic.mistakes > _seen_mistakes:
		_seen_mistakes = logic.mistakes
		Sound.sfx("error")
	_update_view()
	status_changed.emit(logic.message, logic.mistakes_left())


func _create_logic() -> OperationLogic:
	return OperationLogic.new(config)


func _build() -> void:
	pass


func _on_reset() -> void:
	pass


func _update_view() -> void:
	pass
