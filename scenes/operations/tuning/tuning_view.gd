class_name TuningView
extends OperationView

const WAVE_TEX: Texture2D = preload("res://assets/art/ui/wave_screen.png")
const SCALE_TEX: Texture2D = preload("res://assets/art/ui/tuning_scale.png")
const NEEDLE_TEX: Texture2D = preload("res://assets/art/ui/tuning_needle.png")
const KNOB_TEX: Texture2D = preload("res://assets/art/ui/tuning_knob.png")
const STATIC: AudioStream = preload("res://assets/audio/ambience/radio_static.ogg")
const TRACK := Vector2(10, 190)

var target_label: Label
var heard_label: Label
var time_label: Label
var dial_label: Label
var wave: Control
var scale_bar: Control
var knob: Control
var meter: ProgressBar
var lock_button: Button
var static_player: AudioStreamPlayer
var _clock: float = 0.0
var _dragging: bool = false
var _last_tick: int = 0


func tuning() -> TuningLogic:
	return logic as TuningLogic


func _create_logic() -> OperationLogic:
	return TuningLogic.new(config)


func _build() -> void:
	help_text = "A/D 或方向键转动旋钮，也可拖动刻度。波形变清晰、呼号对上后按 Enter 锁定。"
	if float(config.get("drift", 0.0)) > 0.0:
		help_text = "信号受到干扰，会来回漂移。转动旋钮跟上信号，波形清晰时按 Enter 锁定。"
	var top := HBoxContainer.new()
	add_child(top)
	top.add_child(UiKit.icon("signal"))
	target_label = UiKit.label()
	top.add_child(target_label)
	top.add_child(UiKit.spacer())
	top.add_child(UiKit.icon("clock"))
	time_label = UiKit.label()
	top.add_child(time_label)

	wave = UiKit.canvas(48, _draw_wave)
	wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wave)

	var info := HBoxContainer.new()
	add_child(info)
	heard_label = UiKit.label()
	info.add_child(heard_label)
	info.add_child(UiKit.spacer())
	dial_label = UiKit.label("", UiKit.MUTED)
	info.add_child(dial_label)

	scale_bar = UiKit.canvas(24, _draw_scale)
	scale_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	scale_bar.mouse_default_cursor_shape = Control.CURSOR_HSIZE
	scale_bar.gui_input.connect(_on_scale_input)
	add_child(scale_bar)

	var controls := HBoxContainer.new()
	add_child(controls)
	knob = Control.new()
	knob.custom_minimum_size = Vector2(32, 32)
	knob.draw.connect(_draw_knob)
	knob.gui_input.connect(_on_knob_input)
	controls.add_child(knob)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(right)
	meter = ProgressBar.new()
	meter.show_percentage = false
	meter.custom_minimum_size = Vector2(0, 8)
	right.add_child(meter)
	var row := HBoxContainer.new()
	right.add_child(row)
	row.add_child(UiKit.button("-", func() -> void: tuning().turn(-1.0)))
	row.add_child(UiKit.button("+", func() -> void: tuning().turn(1.0)))
	lock_button = UiKit.button("锁定 (Enter)", func() -> void: tuning().lock())
	lock_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lock_button)

	static_player = AudioStreamPlayer.new()
	static_player.stream = load(str(config.noise)) if config.has("noise") else STATIC
	static_player.bus = &"Ambience"
	add_child(static_player)


func _on_reset() -> void:
	_dragging = false
	target_label.text = "目标：%s" % tuning().callsign
	_last_tick = int(tuning().dial / 2.0)
	static_player.play()
	prop_state.emit("radio", "on")


func _update_view() -> void:
	var t := tuning()
	var heard := t.heard_callsign()
	if heard.is_empty():
		heard_label.text = "呼号：杂音"
		heard_label.add_theme_color_override("font_color", UiKit.MUTED)
	else:
		heard_label.text = "呼号：%s" % heard
		heard_label.add_theme_color_override("font_color", UiKit.ACCENT if heard == t.callsign else UiKit.MUTED)
	dial_label.text = "刻度 %.0f" % t.dial
	meter.value = t.strength() * 100.0
	lock_button.disabled = not t.is_playing()
	AudioMix.set_static_level(static_player, t.strength())
	var tick := int(t.dial / 2.0)
	if tick != _last_tick:
		_last_tick = tick
		Sound.sfx("knob_tick", -8.0)
	if not t.is_playing():
		static_player.stop()
		if t.state == OperationLogic.State.SUCCEEDED:
			Sound.sfx("signal_lock")
	_update_time()
	scale_bar.queue_redraw()
	knob.queue_redraw()


func _update_time() -> void:
	var t := tuning()
	time_label.text = "%d秒" % ceili(t.time_left) if t.time_limit > 0.0 else ""


func _process(delta: float) -> void:
	var t := tuning()
	_clock += delta
	if t.is_playing():
		var axis := Input.get_axis("tune_down", "tune_up")
		if axis != 0.0:
			t.turn(axis * float(config.get("turn_speed", 22.0)) * delta)
		t.tick(delta)
		if t.drift > 0.0 and t.is_playing():
			_update_view()
		_update_time()
	wave.queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if tuning().is_playing() and event.is_action_pressed("confirm", false, true):
		get_viewport().set_input_as_handled()
		tuning().lock()


func _on_scale_input(event: InputEvent) -> void:
	var t := tuning()
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
			if mb.pressed:
				t.set_dial(_dial_at(mb.position.x))
		else:
			_wheel(mb)
	elif event is InputEventMouseMotion and _dragging:
		t.set_dial(_dial_at((event as InputEventMouseMotion).position.x))


func _on_knob_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_wheel(event as InputEventMouseButton)
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mm.button_mask & MOUSE_BUTTON_MASK_LEFT:
			tuning().turn(mm.relative.x * 0.5)


func _wheel(mb: InputEventMouseButton) -> void:
	if mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
		tuning().turn(1.0)
	elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		tuning().turn(-1.0)


func _origin(c: Control) -> float:
	return floorf((c.size.x - 200.0) / 2.0)


func _dial_at(x: float) -> float:
	return (x - _origin(scale_bar) - TRACK.x) / (TRACK.y - TRACK.x) * TuningLogic.DIAL_MAX


func _draw_wave(c: Control) -> void:
	var s := tuning().strength()
	var ox := _origin(c)
	c.draw_texture(WAVE_TEX, Vector2(ox, 0))
	var mid := 24.0
	var points := PackedVector2Array()
	for x in range(4, 196, 2):
		var clean := sin(x * 0.1 + _clock * 4.0) * 13.0 * s
		var noise := sin(x * 12.9898 + floorf(_clock * 20.0) * 78.233) * 43758.5453
		noise = (noise - floorf(noise)) * 2.0 - 1.0
		points.append(Vector2(ox + x, roundf(mid + clean + noise * 15.0 * (1.0 - s))))
	c.draw_polyline(points, UiKit.MUTED.lerp(UiKit.ACCENT, s), 1.0)


func _draw_scale(c: Control) -> void:
	var ox := _origin(c)
	c.draw_texture(SCALE_TEX, Vector2(ox, 0))
	var px := roundf(ox + TRACK.x + (TRACK.y - TRACK.x) * tuning().dial / 100.0)
	c.draw_texture(NEEDLE_TEX, Vector2(px - 4, 0))


func _draw_knob() -> void:
	var i := int(tuning().dial * 1.5) % 16
	knob.draw_texture_rect_region(KNOB_TEX, Rect2(0, 0, 32, 32), Rect2(i * 32, 0, 32, 32))
