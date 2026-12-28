class_name DialogueBox
extends PanelContainer
## Shows a list of dialogue lines with a typewriter effect.

signal finished
signal line_shown(speaker: String)

const CHARS_PER_SECOND := 40.0

var lines: Array = []
var speakers: Dictionary = {}
var index: int = 0
var portrait: TextureRect
var name_label: Label
var text_label: Label
var _shown: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(472, 60)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	add_child(row)
	portrait = TextureRect.new()
	portrait.custom_minimum_size = Vector2(48, 48)
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(portrait)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 1)
	row.add_child(col)
	name_label = UiKit.label("", UiKit.ACCENT)
	col.add_child(name_label)
	text_label = UiKit.wrapped()
	text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(text_label)
	var side := VBoxContainer.new()
	row.add_child(side)
	side.add_child(UiKit.button("跳过", skip))
	var hint := UiKit.label("Enter", UiKit.MUTED)
	hint.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	side.add_child(hint)
	visible = false


func play(new_lines: Array, cast: Dictionary) -> void:
	lines = new_lines
	speakers = cast
	index = 0
	visible = true
	_show_line()


func _show_line() -> void:
	var line: Dictionary = lines[index]
	var who: Dictionary = speakers.get(line.get("speaker", "narrator"), {})
	var path := str(who.get("portrait", ""))
	portrait.visible = not path.is_empty()
	portrait.texture = load(path) if not path.is_empty() else null
	var speaker := str(who.get("name", "旁白"))
	name_label.text = "%s · 旁白" % speaker if who.get("narrated", false) else speaker
	text_label.text = str(line.text)
	_shown = 0.0
	text_label.visible_characters = 0
	line_shown.emit(str(line.get("speaker", "")))


func _process(delta: float) -> void:
	if not visible or text_label.visible_characters < 0:
		return
	var before := int(_shown)
	_shown += delta * CHARS_PER_SECOND
	if int(_shown) / 4 != before / 4:
		Sound.ui("type", -12.0)
	if _shown >= text_label.get_total_character_count():
		text_label.visible_characters = -1
	else:
		text_label.visible_characters = int(_shown)


func advance() -> void:
	if not visible:
		return
	if text_label.visible_characters >= 0:
		text_label.visible_characters = -1
		return
	index += 1
	if index >= lines.size():
		skip()
	else:
		_show_line()


func skip() -> void:
	if not visible:
		return
	visible = false
	finished.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		advance()
