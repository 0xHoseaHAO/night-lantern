class_name UiKit
extends RefCounted
## Palette and small builders shared by the interface.

const INK := Color("16141a")
const NIGHT := Color("222a3a")
const TEXT := Color("f2e6c4")
const MUTED := Color("aeb8c0")
const ACCENT := Color("f6c453")
const GOOD := Color("7d9158")
const BAD := Color("7a8aa0")
const PANEL := Color("222a3a")
const LINE := Color("4d5d78")
const SIGNAL := Color("c0322c")
const PAPER := Color("f2e6c4")

const UI_DIR := "res://assets/art/ui/"


static func label(text: String = "", color: Color = TEXT, font_size: int = 12) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_color_override("font_color", color)
	if font_size != 12:
		node.add_theme_font_size_override("font_size", font_size)
	return node


static func wrapped(text: String = "", color: Color = TEXT) -> Label:
	var node := label(text, color)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return node


static func button(text: String, on_pressed: Callable, focusable: bool = false, icon: String = "") -> Button:
	var node := Button.new()
	node.text = text
	node.focus_mode = Control.FOCUS_ALL if focusable else Control.FOCUS_NONE
	if not icon.is_empty():
		node.icon = load(UI_DIR + "icons/" + icon + ".png")
	node.pressed.connect(func() -> void: Sound.ui("click", -6.0))
	node.pressed.connect(on_pressed)
	return node


static func spacer() -> Control:
	var node := Control.new()
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func canvas(height: float, draw_func: Callable) -> Control:
	var node := Control.new()
	node.custom_minimum_size = Vector2(0, height)
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.draw.connect(draw_func.bind(node))
	return node


static func texture(path: String) -> TextureRect:
	var node := TextureRect.new()
	node.texture = load(path)
	node.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func icon(name: String) -> TextureRect:
	return texture(UI_DIR + "icons/" + name + ".png")


static func frame(frames_name: String, anim: String) -> Texture2D:
	var frames: SpriteFrames = load("res://assets/art/frames/" + frames_name + ".tres")
	return frames.get_frame_texture(anim, 0)


static func background(parent: Control, path: String) -> TextureRect:
	var node := TextureRect.new()
	node.texture = load(path)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(node)
	return node


static func panel(variation: String = "") -> PanelContainer:
	var node := PanelContainer.new()
	if not variation.is_empty():
		node.theme_type_variation = variation
	return node


static func place(node: Control, rect: Rect2) -> void:
	node.position = rect.position
	node.size = rect.size
