class_name ChoiceView
extends OperationView

var prompt_label: Label
var count_label: Label
var picture: TextureRect
var list: GridContainer
var buttons: Array[Button] = []
var _built_round: int = -1
var _sfx: String = "part_place"


func choice() -> ChoiceLogic:
	return logic as ChoiceLogic


func _create_logic() -> OperationLogic:
	return ChoiceLogic.new(config)


func panel_width() -> float:
	return float(config.get("width", 250.0))


func _build() -> void:
	help_text = str(config.get("help", "点击选项，或用方向键选择后按 Enter 确认。"))
	_sfx = str(config.get("sfx", "part_place"))
	var top := HBoxContainer.new()
	add_child(top)
	if config.has("picture"):
		picture = UiKit.texture(str(config.picture))
		top.add_child(picture)
	elif config.has("picture_frames"):
		picture = TextureRect.new()
		picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		var pf: Array = config.picture_frames
		picture.texture = UiKit.frame(str(pf[0]), str(pf[1]))
		top.add_child(picture)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(col)
	prompt_label = UiKit.wrapped()
	prompt_label.custom_minimum_size.x = panel_width() - 16.0 - (picture.texture.get_width() if picture else 0.0)
	col.add_child(prompt_label)
	count_label = UiKit.label("", UiKit.MUTED)
	col.add_child(count_label)
	list = GridContainer.new()
	list.columns = int(config.get("columns", 1))
	list.add_theme_constant_override("h_separation", 3)
	list.add_theme_constant_override("v_separation", 2)
	add_child(list)


func _on_reset() -> void:
	_built_round = -1
	if picture and config.has("picture_frames"):
		picture.texture = UiKit.frame(str(config.picture_frames[0]), str(config.picture_frames[1]))
	for pair: Array in config.get("props_start", []):
		prop_state.emit(str(pair[0]), str(pair[1]))


func pick(id: String) -> void:
	var c := choice()
	var before := c.mistakes
	c.pick(id)
	if c.mistakes == before and c.is_playing():
		Sound.sfx(_sfx)
	if c.state == OperationLogic.State.SUCCEEDED:
		if picture and config.has("picture_done"):
			picture.texture = UiKit.frame(str(config.picture_frames[0]), str(config.picture_done))
		if config.has("success_sfx"):
			Sound.sfx(str(config.success_sfx))
		for pair: Array in config.get("props_done", []):
			prop_state.emit(str(pair[0]), str(pair[1]))


func _update_view() -> void:
	var c := choice()
	if _built_round != c.round_index:
		_built_round = c.round_index
		for b in buttons:
			list.remove_child(b)
			b.queue_free()
		buttons.clear()
		for o: Dictionary in c.options():
			var b := UiKit.button(str(o.label), pick.bind(str(o.id)))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			if o.has("icon"):
				b.icon = load(str(o.icon))
			list.add_child(b)
			buttons.append(b)
	prompt_label.text = str(c.current().get("prompt", ""))
	var total := c.answers().size()
	count_label.text = "第 %d/%d 步" % [c.round_index + 1, c.rounds.size()]
	if total > 1:
		count_label.text += "  已选 %d/%d" % [c.picked.size(), total]
	for i in buttons.size():
		var id := str(c.options()[i].id)
		var b := buttons[i]
		b.disabled = c.picked.has(id) or not c.is_playing()
		b.modulate = UiKit.ACCENT if i == c.cursor and c.is_playing() else Color.WHITE


func _unhandled_input(event: InputEvent) -> void:
	var c := choice()
	if not c.is_playing():
		return
	if event.is_action_pressed("ui_up") or event.is_action_pressed("tune_down"):
		c.move_cursor(-1)
	elif event.is_action_pressed("ui_down") or event.is_action_pressed("tune_up"):
		c.move_cursor(1)
	elif event.is_action_pressed("confirm", false, true):
		pick(str(c.options()[c.cursor].id))
	else:
		return
	get_viewport().set_input_as_handled()
