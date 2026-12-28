class_name CardView
extends PanelContainer
## Displays one history card on paper.

var title_label: Label
var meta_label: Label
var body_label: Label
var source_label: Label
var scroll: ScrollContainer


func _init() -> void:
	theme_type_variation = "PaperPanel"
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	add_child(col)
	title_label = UiKit.label("", UiKit.INK)
	col.add_child(title_label)
	meta_label = UiKit.wrapped("", Color("5c3b26"))
	col.add_child(meta_label)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(scroll)
	body_label = UiKit.wrapped("", UiKit.INK)
	scroll.add_child(body_label)
	source_label = UiKit.wrapped("", Color("5c3b26"))
	col.add_child(source_label)


func show_card(card: Dictionary) -> void:
	title_label.text = "%s  [%s]" % [card.get("title", ""), card.get("type_label", "")]
	meta_label.text = "%s · %s" % [card.get("date", ""), card.get("location", "")]
	var body := str(card.get("body", ""))
	for q: Dictionary in card.get("quotes", []):
		body += "\n%s：“%s”" % [q.speaker, q.text]
	body_label.text = body
	scroll.scroll_vertical = 0
	source_label.text = HistoryDb.source_line(card)
