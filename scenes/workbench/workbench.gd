class_name Workbench
extends Control
## Runs a chapter: dialogue and operation steps listed in the level's JSON.

const OPERATIONS := {
	"tuning": preload("res://scenes/operations/tuning/tuning_view.tscn"),
	"morse": preload("res://scenes/operations/morse/morse_view.tscn"),
	"cipher": preload("res://scenes/operations/cipher/cipher_view.tscn"),
	"map": preload("res://scenes/operations/map/map_view.tscn"),
	"choice": preload("res://scenes/operations/choice/choice_view.tscn"),
	"relay": preload("res://scenes/operations/relay/relay_view.tscn"),
	"power": preload("res://scenes/operations/power/power_view.tscn"),
}
const SHOTS := {"tuning": "radio", "morse": "key", "cipher": "work", "map": "work", "choice": "work", "relay": "work", "power": "radio"}
const DEFAULT_STAGE := "res://data/chapters/ch2.json"

var level: Dictionary = {}
var steps: Array[Dictionary] = []
var dialogue_data: Dictionary = {}
var step_index: int = 0
var current: OperationView
var stage: Stage3D
var title_label: Label
var step_label: Label
var host: PanelContainer
var status_bar: PanelContainer
var status_label: Label
var help_label: Label
var lives_label: Label
var dialogue: DialogueBox
var overlay: ColorRect
var result_label: Label
var result_icon: TextureRect
var next_button: Button
var retry_button: Button
var summary: Control
var intro: Control
var attempts: int = 0
var total_mistakes: int = 0
var total_retries: int = 0
var stars: int = 0
var finished: bool = false
var _card_index: int = 0
var _cards: Array[Dictionary] = []
var _card_view: CardView
var _card_count: Label
var stage_name: String = ""
var demo_button: Button
var auto_demo: bool = false
var _demo_wait: float = 0.0
var _demo_line: String = ""
var _next_level: String = ""


func _ready() -> void:
	_build_ui()
	load_level(GameState.level_path, GameState.level_filter)


func _build_ui() -> void:
	var hud := UiKit.panel()
	UiKit.place(hud, Rect2(4, 2, 472, 22))
	add_child(hud)
	var header := HBoxContainer.new()
	hud.add_child(header)
	title_label = UiKit.label("", UiKit.ACCENT)
	header.add_child(title_label)
	step_label = UiKit.label()
	step_label.clip_text = true
	step_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(step_label)
	header.add_child(UiKit.label("游戏化演绎", UiKit.MUTED))
	if GameState.demo_mode:
		demo_button = UiKit.button("自动演示 (P)", toggle_auto_demo)
		UiKit.place(demo_button, Rect2(4, 28, 0, 0))
		add_child(demo_button)
	header.add_child(UiKit.button("菜单 Esc", go_to_menu))

	host = UiKit.panel()
	host.visible = false
	add_child(host)

	status_bar = UiKit.panel()
	UiKit.place(status_bar, Rect2(4, 222, 472, 46))
	status_bar.visible = false
	add_child(status_bar)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	status_bar.add_child(col)
	var row := HBoxContainer.new()
	col.add_child(row)
	status_label = UiKit.label("", UiKit.ACCENT)
	status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_label.clip_text = true
	row.add_child(status_label)
	lives_label = UiKit.label("", UiKit.MUTED)
	row.add_child(lives_label)
	help_label = UiKit.wrapped("", UiKit.TEXT)
	col.add_child(help_label)

	dialogue = DialogueBox.new()
	UiKit.place(dialogue, Rect2(4, 206, 472, 60))
	dialogue.finished.connect(next_step)
	dialogue.line_shown.connect(func(who: String) -> void: stage.focus_on(who))
	add_child(dialogue)

	overlay = ColorRect.new()
	overlay.color = Color(UiKit.INK, 0.6)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.offset_top = 26
	overlay.visible = false
	add_child(overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var panel := UiKit.panel()
	panel.custom_minimum_size = Vector2(240, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	result_icon = UiKit.icon("check")
	box.add_child(result_icon)
	result_label = UiKit.wrapped()
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(result_label)
	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(actions)
	retry_button = UiKit.button("重试 (R)", retry_step)
	actions.add_child(retry_button)
	next_button = UiKit.button("继续 (Enter/空格)", next_step)
	actions.add_child(next_button)


func load_level(path: String, only_type: String = "") -> void:
	level = LevelData.load_level(path)
	var errors := LevelData.validate(level)
	if not errors.is_empty():
		for e in errors:
			push_error(e)
		title_label.text = "关卡数据有误"
		return
	stage_name = ""
	use_stage("main")
	dialogue_data = LevelData.load_level(str(level.dialogue)) if level.has("dialogue") else {}
	Sound.play_music(str(level.get("music", "res://assets/audio/music/music_calm.ogg")))
	Sound.play_ambience(str(level.get("ambience", "")))
	title_label.text = str(level.get("title", ""))
	steps.clear()
	for step: Dictionary in level.steps:
		if only_type.is_empty() or step.type == only_type:
			var resolved := LevelData.resolve_step(level, step)
			if GameState.demo_mode and resolved.type != "dialogue":
				resolved = LevelData.relax(resolved)
			steps.append(resolved)
	total_mistakes = 0
	total_retries = 0
	finished = false
	if is_chapter() and only_type.is_empty():
		_show_intro()
	else:
		start_step(0)


func use_stage(name: String) -> void:
	if name == stage_name and stage != null:
		return
	stage_name = name
	if stage != null:
		remove_child(stage)
		stage.queue_free()
	var stage_data: Dictionary = level.get("stage", {}) if name == "main" else level.stages[name]
	if stage_data.is_empty():
		stage_data = LevelData.load_level(DEFAULT_STAGE).stage
	stage = Stage3D.new()
	add_child(stage)
	move_child(stage, 0)
	stage.build(stage_data)


func is_chapter() -> bool:
	return not HistoryDb.chapter(str(level.get("id", ""))).is_empty()


func _show_intro() -> void:
	intro = ColorRect.new()
	(intro as ColorRect).color = Color(UiKit.INK, 0.7)
	intro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(intro)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	intro.add_child(center)
	var panel := UiKit.panel("WoodPanel")
	panel.custom_minimum_size = Vector2(300, 0)
	center.add_child(panel)
	var col := VBoxContainer.new()
	panel.add_child(col)
	var t := UiKit.label(str(level.title), UiKit.ACCENT, 24)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(t)
	var sub := UiKit.label("%s  %s" % [level.get("period", ""), level.get("location", "")])
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)
	var note := UiKit.wrapped("通信员为虚构角色。电码、呼号和地图为游戏化演绎。", UiKit.MUTED)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(note)
	var go := UiKit.button("开始 (Enter/空格)", begin)
	go.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(go)


func begin() -> void:
	if intro == null:
		return
	intro.queue_free()
	intro = null
	start_step(0)


func start_step(i: int) -> void:
	_clear_operation()
	overlay.visible = false
	step_index = i
	attempts = 1
	var step := steps[i]
	if step.has("music"):
		Sound.play_music(str(step.music))
	if step.has("ambience"):
		Sound.play_ambience(str(step.ambience))
	if step.has("sfx"):
		Sound.sfx(str(step.sfx), -4.0)
	if step.has("stage"):
		use_stage(str(step.stage))
	for pair: Array in step.get("props", []):
		stage.set_prop(str(pair[0]), str(pair[1]))
	for pair: Array in step.get("cast", []):
		stage.set_character(str(pair[0]), str(pair[1]))
	if step.type == "dialogue":
		stage.motion = 1.0
		step_label.text = "· %s" % step.place if step.has("place") else ""
		stage.set_shot(str(step.get("shot", "wide")))
		stage.set_character("courier", "idle")
		dialogue.play(dialogue_data.scenes[step.scene], dialogue_data.speakers)
		return
	step_label.text = "· %s" % step.get("title", step.type)
	if step.has("place"):
		step_label.text = "· %s %s" % [step.place, step.get("title", step.type)]
	stage.motion = 0.35
	stage.set_shot(str(step.get("shot", SHOTS.get(step.type, "work"))))
	stage.set_character("courier", "operate")
	var scene: PackedScene = OPERATIONS[step.type]
	current = scene.instantiate() as OperationView
	current.setup(step)
	current.succeeded.connect(_on_succeeded)
	current.failed.connect(_on_failed)
	current.status_changed.connect(_on_status)
	current.prop_state.connect(stage.set_prop)
	var w := current.panel_width()
	host.visible = true
	status_bar.visible = true
	UiKit.place(host, Rect2(476 - w, 26, w, 0))
	host.add_child(current)
	_fit_host(w)
	_fit_host.call_deferred(w)
	current.minimum_size_changed.connect(_fit_host.bind(w), CONNECT_DEFERRED)
	if step.type == "tuning":
		Sound.sfx("power_on", -4.0)
	elif step.type == "cipher" or step.type == "map":
		Sound.sfx("paper")


func _fit_host(w: float) -> void:
	if current == null:
		return
	UiKit.place(host, Rect2(476 - w, 30, w, 0))
	host.size.y = host.get_combined_minimum_size().y


func _clear_operation() -> void:
	if current != null:
		host.remove_child(current)
		current.queue_free()
		current = null
	host.visible = false
	status_bar.visible = false


func _on_status(text: String, lives: int) -> void:
	status_label.text = text
	lives_label.text = "剩余机会 %d" % lives
	help_label.text = current.help_text if current != null else ""


func retry_step() -> void:
	overlay.visible = false
	attempts += 1
	total_mistakes += current.logic.mistakes
	if current.logic.state == OperationLogic.State.FAILED:
		total_retries += 1
	current.retry()


func next_step() -> void:
	if current != null:
		total_mistakes += current.logic.mistakes
	if step_index + 1 < steps.size():
		start_step(step_index + 1)
	elif is_chapter() and GameState.level_filter.is_empty():
		_finish_chapter()
	else:
		go_to_menu()


func go_to_menu() -> void:
	Sound.ui("back")
	Sound.play_ambience("")
	GameState.go_to(GameState.TIMELINE_SCENE if is_chapter() else GameState.MENU_SCENE)


func _on_succeeded() -> void:
	Sound.sfx("success")
	stage.kick(0.6)
	result_icon.texture = load(UiKit.UI_DIR + "icons/check.png")
	result_label.text = "完成\n%s" % current.logic.message
	result_label.add_theme_color_override("font_color", UiKit.ACCENT)
	next_button.visible = true
	retry_button.text = "再玩一次 (R)"
	overlay.visible = true


func _on_failed(reason: String) -> void:
	stage.kick(1.0)
	result_icon.texture = load(UiKit.UI_DIR + "icons/cross.png")
	result_label.text = "失败\n%s" % reason
	result_label.add_theme_color_override("font_color", UiKit.TEXT)
	next_button.visible = false
	retry_button.text = "重试 (R)"
	overlay.visible = true


static func score(mistakes: int, retries: int) -> int:
	if retries == 0 and mistakes <= 3:
		return 3
	if retries <= 1 and mistakes <= 8:
		return 2
	return 1


func _finish_chapter() -> void:
	_clear_operation()
	overlay.visible = false
	finished = true
	step_label.text = ""
	stage.motion = 1.0
	stage.set_shot("wide")
	stage.set_character("courier", "idle")
	stars = score(total_mistakes, total_retries)
	var id := str(level.id)
	GameState.complete_chapter(id, stars)
	Sound.sfx("chapter_clear")
	_cards = HistoryDb.chapter_cards(id)
	_card_index = 0

	summary = ColorRect.new()
	(summary as ColorRect).color = Color(UiKit.INK, 0.75)
	summary.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(summary)
	var panel := UiKit.panel()
	UiKit.place(panel, Rect2(20, 10, 440, 250))
	summary.add_child(panel)
	var col := VBoxContainer.new()
	panel.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	head.add_child(UiKit.label("章节完成", UiKit.ACCENT, 24))
	head.add_child(UiKit.spacer())
	for i in 3:
		var star := TextureRect.new()
		star.texture = UiKit.frame("ui_star", "on" if i < stars else "off")
		star.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		head.add_child(star)
	var line := "失误 %d 次，重试 %d 次。解锁史料卡 %d 张。" % [total_mistakes, total_retries, _cards.size()]
	if GameState.demo_mode:
		line = "展示模式：本次进度不会写入存档。本章史料卡 %d 张。" % _cards.size()
	col.add_child(UiKit.label(line, UiKit.MUTED))
	_card_view = CardView.new()
	_card_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_card_view)
	var row := HBoxContainer.new()
	col.add_child(row)
	row.add_child(UiKit.button("上一张", func() -> void: _turn_card(-1)))
	_card_count = UiKit.label()
	row.add_child(_card_count)
	row.add_child(UiKit.button("下一张", func() -> void: _turn_card(1)))
	row.add_child(UiKit.spacer())
	_next_level = Timeline.next_level(id)
	if not _next_level.is_empty():
		row.add_child(UiKit.button("下一章", func() -> void: GameState.start_level(_next_level)))
	row.add_child(UiKit.button("返回时间线 (Enter/空格)", go_to_menu))
	_turn_card(0)


func _turn_card(step: int) -> void:
	if _cards.is_empty():
		return
	_card_index = posmod(_card_index + step, _cards.size())
	_card_view.show_card(_cards[_card_index])
	_card_count.text = "%d/%d" % [_card_index + 1, _cards.size()]


func toggle_auto_demo() -> void:
	auto_demo = not auto_demo
	_demo_wait = 0.5
	if demo_button != null:
		demo_button.text = "停止演示 (P)" if auto_demo else "自动演示 (P)"


func _process(delta: float) -> void:
	if not auto_demo or finished:
		return
	_demo_wait -= delta
	if _demo_wait > 0.0:
		return
	_demo_wait = 0.35
	if intro != null:
		begin()
	elif dialogue.visible:
		var key := "%d:%d" % [step_index, dialogue.index]
		if key != _demo_line:
			_demo_line = key
			if dialogue.text_label.visible_characters >= 0:
				dialogue.advance()
			_demo_wait = 1.6
		else:
			dialogue.advance()
			_demo_wait = 0.05
	elif overlay.visible:
		if next_button.visible:
			next_step()
		else:
			retry_step()
	elif current != null:
		DemoPlayer.act(current)
		if overlay.visible:
			_demo_wait = 1.0


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		go_to_menu()
		return
	if GameState.demo_mode and event.is_action_pressed("auto_demo"):
		get_viewport().set_input_as_handled()
		toggle_auto_demo()
		return
	var confirm := event.is_action_pressed("confirm", false, true)
	# Space also advances the screens around an operation, as it does in dialogue.
	if (intro != null or finished or overlay.visible) and event.is_action_pressed("telegraph_key"):
		confirm = true
	if intro != null:
		if confirm:
			get_viewport().set_input_as_handled()
			begin()
		return
	if finished:
		if confirm:
			get_viewport().set_input_as_handled()
			go_to_menu()
		elif event.is_action_pressed("tune_down"):
			_turn_card(-1)
		elif event.is_action_pressed("tune_up"):
			_turn_card(1)
		return
	if dialogue.visible:
		if confirm or event.is_action_pressed("telegraph_key"):
			get_viewport().set_input_as_handled()
			dialogue.advance()
		return
	if not overlay.visible:
		return
	if event.is_action_pressed("replay"):
		get_viewport().set_input_as_handled()
		retry_step()
	elif next_button.visible and confirm:
		get_viewport().set_input_as_handled()
		next_step()
