class_name MapView
extends OperationView

const TOWN: Texture2D = preload("res://assets/art/maps/markers/town.png")

var map_canvas: Control
var prompt_label: Label
var _image: Texture2D
var _marker: Texture2D
var _icons: Dictionary = {}
var _marks: Dictionary = {}


func map_logic() -> MapLogic:
	return logic as MapLogic


func _create_logic() -> OperationLogic:
	return MapLogic.new(config)


func panel_width() -> float:
	return 332.0


func _build() -> void:
	help_text = str(config.get("help", "点击地图上的地点做标记，也可用方向键选择、Enter 确认。地图为示意。"))
	_image = load(str(config.image))
	_marker = load(str(config.get("marker", "res://assets/art/maps/markers/enemy.png")))
	for p: Dictionary in config.get("places", []):
		if p.has("icon"):
			_icons[str(p.id)] = load(str(p.icon))
		if p.has("mark"):
			_marks[str(p.id)] = load(str(p.mark))
	prompt_label = UiKit.label("", UiKit.ACCENT)
	add_child(prompt_label)
	map_canvas = Control.new()
	map_canvas.custom_minimum_size = Vector2(_image.get_width(), minf(_image.get_height(), 160.0))
	map_canvas.clip_contents = true
	map_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	map_canvas.draw.connect(_draw_map)
	map_canvas.gui_input.connect(_on_map_input)
	add_child(map_canvas)


func _update_view() -> void:
	prompt_label.text = map_logic().prompt()
	map_canvas.queue_redraw()


func _mark(id: String) -> void:
	var before := map_logic().marked.size()
	map_logic().mark(id)
	if map_logic().marked.size() > before:
		Sound.sfx("marker_place")


func _on_map_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	var at := (event as InputEventMouseButton).position
	for p in map_logic().places:
		if at.distance_to(Vector2(p.x, p.y)) <= 16.0:
			_mark(str(p.id))
			return


func _unhandled_input(event: InputEvent) -> void:
	var m := map_logic()
	if not m.is_playing():
		return
	if event.is_action_pressed("tune_down"):
		m.move_cursor(-1)
	elif event.is_action_pressed("tune_up"):
		m.move_cursor(1)
	elif event.is_action_pressed("confirm", false, true):
		_mark(str(m.places[m.cursor].id))
	else:
		return
	get_viewport().set_input_as_handled()


func _draw_map() -> void:
	var m := map_logic()
	map_canvas.draw_texture(_image, Vector2.ZERO)
	for i in range(1, m.marked.size() if config.get("connect", true) else 0):
		var a := m.place(m.marked[i - 1])
		var b := m.place(m.marked[i])
		map_canvas.draw_dashed_line(Vector2(a.x, a.y), Vector2(b.x, b.y), UiKit.INK, 2.0, 4.0)
	var font := get_theme_default_font()
	for i in m.places.size():
		var p := m.places[i]
		var at := Vector2(p.x, p.y)
		var id := str(p.id)
		var tex: Texture2D = _icons.get(id, TOWN)
		if m.marked.has(id):
			tex = _marks.get(id, _marker)
		map_canvas.draw_texture(tex, at - Vector2(8, 8))
		if i == m.cursor and m.is_playing():
			map_canvas.draw_rect(Rect2(at - Vector2(10, 10), Vector2(20, 20)), UiKit.INK, false)
		var name := str(p.name)
		var w := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var box := Rect2(at.x - w / 2.0 - 2, at.y + 11, w + 4, 14)
		map_canvas.draw_rect(box, UiKit.NIGHT)
		map_canvas.draw_string(font, Vector2(box.position.x + 2, box.position.y + 11), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiKit.TEXT)
