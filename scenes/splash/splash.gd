class_name Splash
extends Control
## Opening screen that shows the quote behind the game's title.

const DATA := "res://data/splash.json"

var stage: Stage3D
var quote_label: Label
var _time: float = 0.0
var _hold: float = 8.0
var _leaving: bool = false


func _ready() -> void:
	var data := LevelData.load_level(DATA)
	_hold = float(data.get("hold", 8.0))
	stage = Stage3D.attach(self, "splash")
	Sound.play_music(str(data.get("music", "")))
	Sound.play_ambience(str(data.get("ambience", "")))
	var card := HistoryDb.card(str(data.card))
	var quote: Dictionary = card.quotes[0]

	var shade := ColorRect.new()
	shade.color = Color(UiKit.INK, 0.5)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	UiKit.place(col, Rect2(24, 24, 432, 0))
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)
	var intro := UiKit.wrapped(str(data.intro), UiKit.MUTED)
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(intro)
	quote_label = UiKit.wrapped("“%s”" % str(quote.text).replace("。有", "。\n有"), UiKit.ACCENT)
	quote_label.add_theme_font_size_override("font_size", 24)
	quote_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quote_label.add_theme_constant_override("line_spacing", 4)
	quote_label.visible_characters = 0
	col.add_child(quote_label)
	var who := UiKit.label("—— %s" % quote.speaker)
	who.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(who)

	var hint := UiKit.label("按任意键或点击进入", UiKit.MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.place(hint, Rect2(0, 248, 480, 14))
	add_child(hint)

	col.modulate.a = 0.0
	create_tween().tween_property(col, "modulate:a", 1.0, 0.8)


func _process(delta: float) -> void:
	_time += delta
	var shown := int(maxf(0.0, _time - 0.6) * 12.0)
	quote_label.visible_characters = -1 if shown >= quote_label.get_total_character_count() else shown
	if _time >= _hold:
		leave()


func leave() -> void:
	if _leaving:
		return
	_leaving = true
	GameState.go_to(GameState.MENU_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed):
		get_viewport().set_input_as_handled()
		leave()
