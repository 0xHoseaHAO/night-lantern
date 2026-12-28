extends Control

var buttons: VBoxContainer
var practice: VBoxContainer
var mute_button: Button
var stage: Stage3D
var delete_button: Button
var confirm_layer: ColorRect
var cancel_button: Button
var confirm_button: Button
var status_panel: PanelContainer
var status_label: Label


func _ready() -> void:
	stage = Stage3D.attach(self, "menu")
	Sound.play_music("res://assets/audio/music/music_calm.ogg")
	Sound.play_ambience("res://assets/audio/ambience/night.ogg")

	var title := UiKit.label("夜路灯笼", UiKit.ACCENT, 24)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.place(title, Rect2(0, 8, 480, 28))
	add_child(title)
	var sub := UiKit.label("一部可以亲手操作的红色通信史")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.place(sub, Rect2(0, 38, 480, 14))
	add_child(sub)

	var panel := UiKit.panel()
	UiKit.place(panel, Rect2(24, 62, 150, 0))
	add_child(panel)
	var holder := VBoxContainer.new()
	panel.add_child(holder)

	buttons = VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 3)
	holder.add_child(buttons)
	buttons.add_child(UiKit.button("开始游戏", open_mode.bind(false), true, "play"))
	buttons.add_child(UiKit.button("展示模式", open_mode.bind(true), true, "flag"))
	buttons.add_child(UiKit.button("史料图鉴", _open_codex, true, "book"))
	buttons.add_child(UiKit.button("操作练习", _show_practice.bind(true), true, "signal"))
	mute_button = UiKit.button("", _toggle_mute, true, "sound")
	buttons.add_child(mute_button)
	delete_button = UiKit.button("删除存档", _ask_delete, true, "undo")
	buttons.add_child(delete_button)
	buttons.add_child(UiKit.button("退出", Sound.quit_game, true))
	_update_mute()
	_update_delete()

	practice = VBoxContainer.new()
	practice.visible = false
	holder.add_child(practice)
	for entry: Array in [["连续练习", ""], ["调谐", "tuning"], ["收发", "morse"], ["译电", "cipher"]]:
		practice.add_child(UiKit.button(entry[0], start_prototype.bind(entry[1]), true))
	practice.add_child(UiKit.button("返回", _show_practice.bind(false), true))
	status_panel = UiKit.panel()
	status_panel.position = Vector2(184, 232)
	status_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_panel.visible = false
	add_child(status_panel)
	status_label = UiKit.label("", UiKit.ACCENT)
	status_panel.add_child(status_label)
	_build_confirm()
	(buttons.get_child(0) as Button).grab_focus()
	print("main_menu ready")


func _build_confirm() -> void:
	confirm_layer = ColorRect.new()
	confirm_layer.color = Color(UiKit.INK, 0.7)
	confirm_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	confirm_layer.visible = false
	add_child(confirm_layer)
	confirm_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	confirm_layer.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := UiKit.panel()
	box.custom_minimum_size.x = 260
	center.add_child(box)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	box.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	head.add_child(UiKit.icon("warning"))
	head.add_child(UiKit.label("删除存档？", UiKit.ACCENT))
	var body := UiKit.wrapped("删除后，游戏进度、时间线解锁和史料图鉴都会恢复到初始状态，无法撤销。")
	body.custom_minimum_size.x = 240
	col.add_child(body)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 6)
	col.add_child(row)
	cancel_button = UiKit.button("取消", _close_confirm, true)
	confirm_button = UiKit.button("确认删除", _confirm_delete, true, "cross")
	row.add_child(cancel_button)
	row.add_child(confirm_button)
	# Keep keyboard focus inside the dialog.
	for pair: Array in [[cancel_button, confirm_button], [confirm_button, cancel_button]]:
		var b: Button = pair[0]
		var other := b.get_path_to(pair[1])
		b.focus_neighbor_left = other
		b.focus_neighbor_right = other
		b.focus_next = other
		b.focus_previous = other
		b.focus_neighbor_top = b.get_path_to(b)
		b.focus_neighbor_bottom = b.get_path_to(b)


func _update_delete() -> void:
	delete_button.disabled = not GameState.has_save()
	delete_button.focus_mode = Control.FOCUS_NONE if delete_button.disabled else Control.FOCUS_ALL


func _ask_delete() -> void:
	status_panel.visible = false
	confirm_layer.visible = true
	cancel_button.grab_focus()


func _close_confirm() -> void:
	confirm_layer.visible = false
	_update_delete()
	if delete_button.disabled:
		(buttons.get_child(0) as Button).grab_focus()
	else:
		delete_button.grab_focus()


func _confirm_delete() -> void:
	# Returning from a demo leaves demo_mode on; this is an explicit player action.
	GameState.demo_mode = false
	if GameState.delete_save():
		status_label.text = "存档已删除，进度已恢复初始状态。"
	else:
		status_label.text = "存档删除失败，请重试。"
	status_panel.visible = true
	status_panel.reset_size()
	_close_confirm()


func _unhandled_input(event: InputEvent) -> void:
	if confirm_layer.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close_confirm()


func open_mode(demo: bool) -> void:
	GameState.demo_mode = demo
	GameState.go_to(GameState.TIMELINE_SCENE)


func _open_codex() -> void:
	GameState.demo_mode = false
	GameState.go_to(GameState.CODEX_SCENE)


func _show_practice(on: bool) -> void:
	practice.visible = on
	buttons.visible = not on
	((practice if on else buttons).get_child(0) as Button).grab_focus()


func _toggle_mute() -> void:
	Sound.toggle_mute()
	_update_mute()


func _update_mute() -> void:
	mute_button.text = "声音：关" if Sound.muted else "声音：开"
	mute_button.icon = load(UiKit.UI_DIR + "icons/%s.png" % ("mute" if Sound.muted else "sound"))


func start_prototype(only_type: String) -> void:
	GameState.demo_mode = false
	GameState.start_level(GameState.PROTOTYPE_PATH, only_type)
