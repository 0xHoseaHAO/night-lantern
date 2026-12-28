class_name PowerView
extends OperationView

const SCREEN: Texture2D = preload("res://assets/art/ui/wave_screen.png")

var gauge: Control
var bar: ProgressBar
var state_label: Label
var hum: AudioStreamPlayer
var _mouse_input: float = 0.0


func power() -> PowerLogic:
	return logic as PowerLogic


func _create_logic() -> OperationLogic:
	return PowerLogic.new(config)


func _build() -> void:
	help_text = "按住 A/D、方向键或下方按钮调节电压，保持在绿色区间直到播出完成。"
	state_label = UiKit.label()
	add_child(state_label)
	gauge = UiKit.canvas(48, _draw_gauge)
	add_child(gauge)
	add_child(UiKit.label("播出进度", UiKit.MUTED))
	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 8)
	add_child(bar)
	var row := HBoxContainer.new()
	add_child(row)
	for pair: Array in [["降压 (A)", -1.0], ["升压 (D)", 1.0]]:
		var b := Button.new()
		b.text = pair[0]
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v: float = pair[1]
		b.button_down.connect(func() -> void: _mouse_input = v)
		b.button_up.connect(func() -> void: _mouse_input = 0.0)
		row.add_child(b)
	hum = AudioStreamPlayer.new()
	hum.stream = load("res://assets/audio/ambience/generator_hum.ogg")
	hum.bus = &"Ambience"
	add_child(hum)


func _on_reset() -> void:
	_mouse_input = 0.0
	hum.play()
	prop_state.emit("radio", "on")
	prop_state.emit("generator", "on")


func _update_view() -> void:
	if not power().is_playing():
		hum.stop()
	_draw_state()


func _draw_state() -> void:
	var p := power()
	state_label.text = "电压正常" if p.in_band() else ("电压过低" if p.level < p.low else "电压过高")
	state_label.add_theme_color_override("font_color", UiKit.GOOD if p.in_band() else UiKit.ACCENT)
	bar.value = p.progress / p.duration * 100.0
	gauge.queue_redraw()


func _process(delta: float) -> void:
	var p := power()
	if not p.is_playing():
		return
	var axis := clampf(Input.get_axis("tune_down", "tune_up") + _mouse_input, -1.0, 1.0)
	p.tick(delta, axis)
	_draw_state()


func _draw_gauge(c: Control) -> void:
	var p := power()
	var ox := floorf((c.size.x - 200.0) / 2.0)
	c.draw_texture(SCREEN, Vector2(ox, 0))
	var left := ox + 10.0
	var span := 180.0
	c.draw_rect(Rect2(left, 18, span, 12), UiKit.INK)
	c.draw_rect(Rect2(left + span * p.low, 18, span * (p.high - p.low), 12), Color("4a6a45"))
	c.draw_rect(Rect2(roundf(left + span * p.level) - 1, 12, 3, 24), UiKit.ACCENT)
