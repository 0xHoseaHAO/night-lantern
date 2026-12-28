class_name MorseView
extends OperationView

const SCREEN_TEX: Texture2D = preload("res://assets/art/ui/wave_screen.png")

var phase_label: Label
var progress_label: Label
var digit_label: Label
var input_label: Label
var timing_label: Label
var table_row: GridContainer
var digit_strip: MorseStrip
var input_strip: MorseStrip
var trace: Control
var receive_row: HBoxContainer
var send_row: HBoxContainer
var replay_button: Button
var key_button: Button
var key_sprite: TextureRect
var tone: MorseTone
var _tone_on: bool = false
var _key_frames: SpriteFrames


func morse() -> MorseLogic:
	return logic as MorseLogic


func _create_logic() -> OperationLogic:
	return MorseLogic.new(config)


func _build() -> void:
	var top := HBoxContainer.new()
	add_child(top)
	top.add_child(UiKit.icon("sound"))
	phase_label = UiKit.label()
	top.add_child(phase_label)
	top.add_child(UiKit.spacer())
	progress_label = UiKit.label("", UiKit.MUTED)
	top.add_child(progress_label)

	var digit_row := HBoxContainer.new()
	add_child(digit_row)
	digit_label = UiKit.label()
	digit_row.add_child(digit_label)
	digit_strip = MorseStrip.new()
	digit_row.add_child(digit_strip)

	trace = UiKit.canvas(32, _draw_trace)
	trace.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(trace)

	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 14)
	add_child(row)
	input_label = UiKit.label("", UiKit.MUTED)
	row.add_child(input_label)
	input_strip = MorseStrip.new()
	row.add_child(input_strip)
	row.add_child(UiKit.spacer())
	timing_label = UiKit.label("", UiKit.MUTED)
	row.add_child(timing_label)

	receive_row = HBoxContainer.new()
	add_child(receive_row)
	receive_row.add_child(UiKit.button("点 J", func() -> void: morse().enter_symbol(".")))
	receive_row.add_child(UiKit.button("划 K", func() -> void: morse().enter_symbol("-")))
	replay_button = UiKit.button("重听", func() -> void: morse().replay())
	receive_row.add_child(replay_button)
	receive_row.add_child(UiKit.button("", func() -> void: morse().undo(), false, "undo"))

	send_row = HBoxContainer.new()
	add_child(send_row)
	_key_frames = load(str(config.get("key_frames", "res://assets/art/frames/equipment_practice_key.tres")))
	key_sprite = TextureRect.new()
	key_sprite.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	send_row.add_child(key_sprite)
	key_button = Button.new()
	key_button.text = "按住电键 (空格)"
	key_button.focus_mode = Control.FOCUS_NONE
	key_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	key_button.button_down.connect(func() -> void: morse().key_down())
	key_button.button_up.connect(func() -> void: morse().key_up())
	send_row.add_child(key_button)
	if config.get("battery", false):
		key_button.text = "电键 (空格)"
		send_row.add_child(UiKit.button("充电", _charge))
	send_row.add_child(UiKit.button("", func() -> void: morse().undo(), false, "undo"))

	table_row = GridContainer.new()
	table_row.columns = 3
	table_row.add_theme_constant_override("h_separation", 6)
	table_row.add_theme_constant_override("v_separation", 0)
	add_child(table_row)

	tone = MorseTone.new()
	tone.frequency = float(config.get("tone", 700.0))
	add_child(tone)
	Sound.duck(true)


func _on_reset() -> void:
	var m := morse()
	if m.phase == MorseLogic.Phase.RECEIVE:
		m.message = "看清信号的长短，记下点和划"
		if m.trace_hold >= 0.0:
			m.message = "波形很快消失，记住点和划"
	else:
		m.message = "按电码发出这一位"
	for child in table_row.get_children():
		table_row.remove_child(child)
		child.queue_free()
	for digit: String in m.code_table:
		var entry := HBoxContainer.new()
		entry.add_theme_constant_override("separation", 2)
		entry.add_child(UiKit.label(digit, UiKit.MUTED))
		entry.add_child(MorseStrip.new(str(m.code_table[digit]), false))
		table_row.add_child(entry)
	_set_tone(false)
	prop_state.emit("radio", "on")


func _update_view() -> void:
	var m := morse()
	var receiving := m.phase == MorseLogic.Phase.RECEIVE
	phase_label.text = "收报" if receiving else "发报"
	var p := m.phase_progress()
	progress_label.text = "%d/%d" % [p.x, p.y]
	receive_row.visible = receiving
	send_row.visible = not receiving
	if receiving:
		var count := m.current_digit().length()
		if count > 1:
			digit_label.text = "连续接收 %d 位：%d 个符号" % [count, m.expected().length()]
		else:
			digit_label.text = "接收中的数字：%d 个符号" % m.expected().length()
		help_text = "短闪为点，长闪为划。J 输入点，K 输入划，R 重听，Z 撤销。"
		if m.check_whole:
			help_text = "短闪为点，长闪为划。J 点，K 划，R 重听，Z 撤销。输完整段后判定。"
		if m.replays >= 0:
			replay_button.text = "重听%d" % m.replays_left
		else:
			replay_button.text = "重听"
		replay_button.disabled = not m.can_replay()
		digit_strip.code = ""
	else:
		digit_label.text = "发出 %s" % m.current_digit()
		help_text = "短按空格为点（绿区），长按约 %.2f 秒为划（黄区）。Z 撤销。" % m.dash_time
		if m.stealth:
			help_text = "隐蔽发报：按住空格发报会增加暴露风险（底部红条），停顿可降低风险。"
		elif m.use_battery:
			help_text = "发报会消耗电量（底部电量条）。松开电键后按 C 充电。"
		digit_strip.code = m.expected()
		digit_strip.lit_count = m.entered.length()
	if m.state == OperationLogic.State.SUCCEEDED:
		digit_label.text = "全部电码已完成"
	input_label.text = "已输入" if not m.entered.is_empty() else "尚未输入"
	input_label.visible = m.entered.length() <= 3
	input_strip.code = m.entered
	key_sprite.texture = _key_frames.get_frame_texture("down" if m.holding else "up", 0)
	prop_state.emit("key", "down" if m.holding else "up")
	if m.use_battery:
		prop_state.emit("battery", "level%d" % ceili(m.battery * 3.0))
	_update_timing()
	trace.queue_redraw()


func _update_timing() -> void:
	var m := morse()
	if m.phase == MorseLogic.Phase.SEND:
		var shown := m.hold_time if m.holding else m.last_hold
		timing_label.text = "%.2f秒" % shown
	else:
		timing_label.text = "播放中" if m.is_playing_back() else "完毕"


func _process(delta: float) -> void:
	var m := morse()
	m.tick(delta)
	_set_tone(m.signal_on())
	_update_timing()
	trace.queue_redraw()


func _input(event: InputEvent) -> void:
	var m := morse()
	if not m.is_playing():
		return
	if m.phase == MorseLogic.Phase.SEND and event.is_action("telegraph_key"):
		if event.is_pressed() and not event.is_echo():
			m.key_down()
		elif not event.is_pressed():
			m.key_up()
		get_viewport().set_input_as_handled()
		return
	if m.use_battery and event.is_action_pressed("charge"):
		_charge()
	elif event.is_action_pressed("undo"):
		m.undo()
	elif m.phase == MorseLogic.Phase.RECEIVE and event.is_action_pressed("morse_dot"):
		m.enter_symbol(".")
	elif m.phase == MorseLogic.Phase.RECEIVE and event.is_action_pressed("morse_dash"):
		m.enter_symbol("-")
	elif m.phase == MorseLogic.Phase.RECEIVE and event.is_action_pressed("replay"):
		m.replay()
	else:
		return
	get_viewport().set_input_as_handled()


func _charge() -> void:
	Sound.sfx("switch")
	morse().charge()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and logic != null:
		morse().cancel_hold()


func _exit_tree() -> void:
	if tone != null:
		tone.stop()
	Sound.duck(false)


func _set_tone(on: bool) -> void:
	if on == _tone_on:
		return
	_tone_on = on
	if on:
		tone.key_down()
	else:
		tone.key_up()


func _draw_trace(c: Control) -> void:
	var m := morse()
	var ox := floorf((c.size.x - 200.0) / 2.0)
	c.draw_texture_rect_region(SCREEN_TEX, Rect2(ox, 0, 200, 16), Rect2(0, 0, 200, 16))
	c.draw_texture_rect_region(SCREEN_TEX, Rect2(ox, 16, 200, 16), Rect2(0, 32, 200, 16))
	var lamp := Rect2(ox + 6, 8, 14, 16)
	c.draw_rect(lamp, UiKit.ACCENT if m.signal_on() else UiKit.LINE)
	c.draw_rect(lamp, UiKit.INK, false)
	var left := ox + 26.0
	var span := 168.0
	var y := 16.0
	if m.phase == MorseLogic.Phase.RECEIVE:
		var alpha := m.trace_alpha()
		if alpha <= 0.0:
			c.draw_line(Vector2(left, y), Vector2(left + span, y), UiKit.LINE)
			return
		var total := maxf(0.01, m.playback_length())
		var unit := minf(span / total, 70.0)
		c.draw_line(Vector2(left, y), Vector2(left + total * unit, y), UiKit.LINE)
		for seg in m.playback_segments():
			if m.playback_time <= seg.x:
				break
			var end := minf(seg.y, m.playback_time)
			c.draw_rect(Rect2(roundf(left + seg.x * unit), y - 4, roundf((end - seg.x) * unit), 8), Color(UiKit.ACCENT, alpha))
		if m.trace_hold > 0.0 and not m.is_playing_back():
			var left_share := clampf(1.0 - m.after_time / m.trace_hold, 0.0, 1.0)
			c.draw_rect(Rect2(left, 26, span, 3), UiKit.INK)
			c.draw_rect(Rect2(left, 26, span * left_share, 3), UiKit.MUTED)
	else:
		var full := m.dash_time + m.tolerance * 2.0
		var unit := span / full
		var mid := (m.dot_time + m.dash_time) / 2.0
		c.draw_rect(Rect2(left, y - 6, mid * unit, 12), Color("2f4a36"))
		c.draw_rect(Rect2(left + mid * unit, y - 6, (m.dash_time + m.tolerance - mid) * unit, 12), Color("83563a"))
		var shown := m.hold_time if m.holding else m.last_hold
		c.draw_rect(Rect2(left, y - 2, minf(shown, full) * unit, 4), UiKit.TEXT)
		if m.stealth:
			c.draw_rect(Rect2(left, 26, span, 3), UiKit.INK)
			c.draw_rect(Rect2(left, 26, span * m.exposure, 3), UiKit.SIGNAL)
		elif m.use_battery:
			c.draw_rect(Rect2(left, 26, span, 3), UiKit.INK)
			c.draw_rect(Rect2(left, 26, span * m.battery, 3), UiKit.GOOD if m.battery > 0.3 else UiKit.SIGNAL)
