class_name MorseStrip
extends Control
## Draws a dot-and-dash sequence with the morse sprites.

const DOT_TEX: Texture2D = preload("res://assets/art/ui/morse_dot.png")
const DASH_TEX: Texture2D = preload("res://assets/art/ui/morse_dash.png")
const DOT := 8.0
const DASH := 20.0
const GAP := 2.0

var lit: bool = true:
	set(value):
		lit = value
		queue_redraw()
var lit_count: int = -1:
	set(value):
		lit_count = value
		queue_redraw()
var code: String = "":
	set(value):
		code = value
		custom_minimum_size = Vector2(maxf(1.0, _width()), 8.0)
		queue_redraw()


func _init(initial: String = "", on: bool = true) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lit = on
	code = initial


func _width() -> float:
	var w := 0.0
	for symbol in code:
		w += (DOT if symbol == "." else DASH) + GAP
	return w


func _draw() -> void:
	var x := 0.0
	for i in code.length():
		var is_dot := code[i] == "."
		var w := DOT if is_dot else DASH
		var on := lit if lit_count < 0 else i < lit_count
		var tex := DOT_TEX if is_dot else DASH_TEX
		draw_texture_rect_region(tex, Rect2(x, 0, w, 8), Rect2(w if on else 0.0, 0, w, 8))
		x += w + GAP
