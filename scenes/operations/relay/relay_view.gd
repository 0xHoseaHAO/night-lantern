class_name RelayView
extends OperationView

var rows: Array[Dictionary] = []
var info: Label
var route: Control
var swap_button: Button
var charge_button: Button


func relay() -> RelayLogic:
	return logic as RelayLogic


func _create_logic() -> OperationLogic:
	return RelayLogic.new(config)


func panel_width() -> float:
	return 240.0


func _build() -> void:
	help_text = "Enter 让行军的分队接替值守。C 用油料给它充电。没电的分队不能接替。"
	info = UiKit.label()
	add_child(info)
	route = UiKit.canvas(20, _draw_route)
	add_child(route)
	for i in 2:
		var row := HBoxContainer.new()
		add_child(row)
		var icon := TextureRect.new()
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		row.add_child(icon)
		var text := UiKit.label()
		row.add_child(text)
		rows.append({"icon": icon, "text": text})
	var actions := HBoxContainer.new()
	add_child(actions)
	swap_button = UiKit.button("交接 (Enter)", _swap, false, "signal")
	actions.add_child(swap_button)
	charge_button = UiKit.button("充电 (C)", _charge, false, "battery")
	actions.add_child(charge_button)


func _swap() -> void:
	Sound.sfx("footstep")
	relay().swap()


func _charge() -> void:
	Sound.sfx("switch")
	relay().charge()


func _update_view() -> void:
	var r := relay()
	info.text = "行程 %d/%d   油料 %d" % [r.leg, r.legs, r.fuel]
	for i in 2:
		var level := r.battery[i]
		(rows[i].icon as TextureRect).texture = UiKit.frame("equipment_battery", "level%d" % level)
		(rows[i].text as Label).text = "%s  %s  电量 %d" % [r.names[i], "值守" if i == r.working else "行军", level]
	prop_state.emit("battery", "level%d" % r.battery[r.working])
	swap_button.disabled = not r.is_playing()
	charge_button.disabled = not r.is_playing()
	route.queue_redraw()


func _draw_route(c: Control) -> void:
	var r := relay()
	var y := 10.0
	c.draw_line(Vector2(8, y), Vector2(c.size.x - 8, y), UiKit.LINE, 2.0)
	for i in r.legs + 1:
		var x := 8.0 + (c.size.x - 16.0) * i / r.legs
		c.draw_rect(Rect2(x - 3, y - 3, 6, 6), UiKit.ACCENT if i <= r.leg else UiKit.MUTED)


func _unhandled_input(event: InputEvent) -> void:
	if not relay().is_playing():
		return
	if event.is_action_pressed("confirm", false, true):
		_swap()
	elif event.is_action_pressed("charge"):
		_charge()
	else:
		return
	get_viewport().set_input_as_handled()
