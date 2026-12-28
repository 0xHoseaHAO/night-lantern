class_name Codex
extends Control
## Browses the history cards of completed chapters.

static var return_scene: String = ""

var cards: Array[Dictionary] = []
var index: int = 0
var view: CardView
var count_label: Label
var chapter_label: Label
var stage: Stage3D
var _back: String = ""


func _ready() -> void:
	_back = return_scene if not return_scene.is_empty() else GameState.MENU_SCENE
	return_scene = ""
	stage = Stage3D.attach(self, "codex")
	Sound.play_music("res://assets/audio/music/music_calm.ogg")
	Sound.play_ambience("")
	var total := 0
	for entry: Dictionary in LevelData.load_level(Timeline.INDEX).chapters:
		var list := HistoryDb.chapter_cards(str(entry.id))
		total += list.size()
		if GameState.is_completed(str(entry.id)) or GameState.demo_mode and entry.has("level"):
			cards.append_array(list)
	var panel := UiKit.panel()
	UiKit.place(panel, Rect2(120, 6, 354, 258))
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	panel.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	head.add_child(UiKit.label("史料图鉴", UiKit.ACCENT, 24))
	head.add_child(UiKit.spacer())
	head.add_child(UiKit.label("已收录 %d/%d" % [cards.size(), total], UiKit.MUTED))
	if cards.is_empty():
		var empty := UiKit.wrapped("完成章节后，这里会收录解锁的史料卡。")
		empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(empty)
	else:
		var nav := HBoxContainer.new()
		col.add_child(nav)
		nav.add_child(UiKit.button("上一章", func() -> void: turn_chapter(-1)))
		chapter_label = UiKit.label("", UiKit.ACCENT)
		chapter_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chapter_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nav.add_child(chapter_label)
		nav.add_child(UiKit.button("下一章", func() -> void: turn_chapter(1)))
		view = CardView.new()
		view.size_flags_vertical = Control.SIZE_EXPAND_FILL
		col.add_child(view)
	var row := HBoxContainer.new()
	col.add_child(row)
	if not cards.is_empty():
		row.add_child(UiKit.button("上一张", func() -> void: turn(-1)))
		count_label = UiKit.label()
		row.add_child(count_label)
		row.add_child(UiKit.button("下一张", func() -> void: turn(1)))
		turn(0)
	row.add_child(UiKit.spacer())
	row.add_child(UiKit.button("返回 (Esc)", GameState.go_to.bind(_back)))


func turn(step: int) -> void:
	if cards.is_empty():
		return
	index = posmod(index + step, cards.size())
	view.show_card(cards[index])
	count_label.text = "%d/%d" % [index + 1, cards.size()]
	chapter_label.text = str(HistoryDb.chapter(str(cards[index].chapter)).get("name", ""))


func turn_chapter(step: int) -> void:
	if cards.is_empty():
		return
	var starts: Array[int] = []
	var current := 0
	for i in cards.size():
		if i == 0 or cards[i].chapter != cards[i - 1].chapter:
			starts.append(i)
		if i == index:
			current = starts.size() - 1
	index = starts[posmod(current + step, starts.size())]
	turn(0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		GameState.go_to(_back)
	elif event.is_action_pressed("tune_down", true):
		turn(-1)
	elif event.is_action_pressed("tune_up", true):
		turn(1)
	elif event.is_action_pressed("ui_up", true):
		turn_chapter(-1)
	elif event.is_action_pressed("ui_down", true):
		turn_chapter(1)
