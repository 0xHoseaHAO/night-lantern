class_name CipherView
extends OperationView

const BOOK_RECT := Rect2(4, 30, 196, 188)

var clue_label: Label
var slot_row: GridContainer
var book: GridContainer
var book_panel: PanelContainer
var page_label: Label
var slot_buttons: Array[Button] = []
var undo_button: Button
var hint_button: Button
var submit_button: Button
var _wrong: Dictionary = {}
var _shown_page: int = -1


func cipher() -> CipherLogic:
	return logic as CipherLogic


func _create_logic() -> OperationLogic:
	return CipherLogic.new(config)


func panel_width() -> float:
	return 272.0


func _build() -> void:
	help_text = "Q/E 翻密本，点击条目填入。方向键切换空格，Z 撤销，H 提示，Enter 提交。"
	add_child(UiKit.label("游戏化密码，并非真实历史密码", UiKit.MUTED))
	clue_label = UiKit.wrapped()
	clue_label.custom_minimum_size.x = panel_width() - 12.0
	add_child(clue_label)
	slot_row = GridContainer.new()
	slot_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	slot_row.add_theme_constant_override("h_separation", 2)
	slot_row.add_theme_constant_override("v_separation", 2)
	add_child(slot_row)
	var controls := HBoxContainer.new()
	add_child(controls)
	undo_button = UiKit.button("撤销", func() -> void: cipher().undo(), false, "undo")
	controls.add_child(undo_button)
	hint_button = UiKit.button("提示", _hint, false, "hint")
	controls.add_child(hint_button)
	controls.add_child(UiKit.spacer())
	submit_button = UiKit.button("提交 (Enter)", _submit)
	controls.add_child(submit_button)
	_build_book()


func _build_book() -> void:
	book_panel = UiKit.panel("PaperPanel")
	var rect := BOOK_RECT
	if GameState.demo_mode:
		rect = Rect2(4, 52, 196, 166)
	UiKit.place(book_panel, rect)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	book_panel.add_child(col)
	col.add_child(UiKit.label(str(config.get("book_title", "密本")), Color("5c3b26")))
	page_label = UiKit.label("", UiKit.INK)
	col.add_child(page_label)
	book = GridContainer.new()
	book.columns = int(config.get("columns", 2))
	book.add_theme_constant_override("h_separation", 2)
	book.add_theme_constant_override("v_separation", 2)
	book.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(book)
	var nav := HBoxContainer.new()
	col.add_child(nav)
	var prev := UiKit.button("上一页 Q", func() -> void: _turn(-1))
	prev.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(prev)
	var next := UiKit.button("下一页 E", func() -> void: _turn(1))
	next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(next)
	var host := get_parent()
	var screen := host.get_parent() if host != null else null
	if screen == null:
		add_child(book_panel)
		return
	screen.add_child(book_panel)
	screen.move_child(book_panel, host.get_index() + 1)


func _exit_tree() -> void:
	if book_panel != null and is_instance_valid(book_panel) and book_panel.get_parent() != self:
		book_panel.visible = false
		book_panel.queue_free()


func _turn(step: int) -> void:
	Sound.sfx("paper", -4.0)
	cipher().turn_page(step)


func _on_reset() -> void:
	var c := cipher()
	_wrong.clear()
	_shown_page = -1
	clue_label.text = c.clue if not c.clue.is_empty() else "按密本直接对照"
	for child in slot_row.get_children():
		slot_row.remove_child(child)
		child.queue_free()
	slot_buttons.clear()
	var count := maxi(1, c.groups.size())
	slot_row.columns = count if count <= 6 else ceili(count / 2.0)
	var width := minf(44.0, floorf((panel_width() - 12.0) / slot_row.columns) - 2.0)
	for i in c.groups.size():
		var b := UiKit.button("", func() -> void: cipher().select(i))
		b.custom_minimum_size = Vector2(width, 34)
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
			b.add_theme_color_override(state, UiKit.INK)
		slot_row.add_child(b)
		slot_buttons.append(b)
	prop_state.emit("book", "open")


func _show_page() -> void:
	var c := cipher()
	if c.pages.is_empty() or _shown_page == c.page:
		return
	_shown_page = c.page
	for child in book.get_children():
		book.remove_child(child)
		child.queue_free()
	var p: Dictionary = c.pages[c.page]
	page_label.text = "%s（%d/%d）" % [p.get("title", ""), c.page + 1, c.pages.size()]
	var entries: Dictionary = p.entries
	var codes: Array = entries.keys()
	codes.sort()
	for code: String in codes:
		var shown := code.substr(1) if c.mode == "grid" else code
		var b := UiKit.button("%s %s" % [shown, entries[code]], _place.bind(c.entry_value(code)))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		book.add_child(b)


func _place(value: String) -> void:
	_wrong.erase(cipher().selected)
	Sound.sfx("pencil", -6.0)
	cipher().place(value)


func _hint() -> void:
	Sound.ui("hint")
	_wrong.clear()
	cipher().hint()


func _submit() -> void:
	var c := cipher()
	_wrong.clear()
	if c.is_filled():
		for i in c.slots.size():
			if c.slots[i] != c.answer_for(i):
				_wrong[i] = true
	c.submit()


func _update_view() -> void:
	var c := cipher()
	_show_page()
	for i in slot_buttons.size():
		var b := slot_buttons[i]
		var filled := not c.slots[i].is_empty()
		b.text = "%s\n%s" % [c.groups[i], c.slots[i] if filled else "？"]
		var kind := "CipherBoxFilled" if filled else "CipherBoxEmpty"
		if _wrong.has(i):
			kind = "CipherBoxWrong"
		elif i == c.selected and c.is_playing():
			kind = "CipherBoxFocus"
		b.modulate = Color.WHITE if kind == "CipherBoxFocus" or not c.is_playing() else Color(0.78, 0.78, 0.78)
		var style := get_theme_stylebox("panel", kind)
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(state, style)
	for b in book.get_children():
		(b as Button).disabled = not c.is_playing()
	undo_button.disabled = not c.is_playing() or not c.can_undo()
	hint_button.disabled = not c.is_playing()
	submit_button.disabled = not c.is_playing()


func _unhandled_input(event: InputEvent) -> void:
	var c := cipher()
	if not c.is_playing():
		return
	if event.is_action_pressed("book_prev"):
		_turn(-1)
	elif event.is_action_pressed("book_next"):
		_turn(1)
	elif event.is_action_pressed("undo"):
		_wrong.clear()
		c.undo()
	elif event.is_action_pressed("hint"):
		_hint()
	elif event.is_action_pressed("confirm", false, true):
		_submit()
	elif event.is_action_pressed("tune_down", true):
		c.select(c.selected - 1)
	elif event.is_action_pressed("tune_up", true):
		c.select(c.selected + 1)
	else:
		return
	get_viewport().set_input_as_handled()
