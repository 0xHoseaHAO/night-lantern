extends Control

var buttons: VBoxContainer
var practice: VBoxContainer
var mute_button: Button
var stage: Stage3D


func _ready() -> void:
	stage = Stage3D.attach(self, "menu")
	Sound.play_music("res://assets/audio/music/music_calm.ogg")
	Sound.play_ambience("res://assets/audio/ambience/night.ogg")

	var title := UiKit.label("夜路灯笼", UiKit.ACCENT, 24)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.place(title, Rect2(0, 14, 480, 28))
	add_child(title)
	var sub := UiKit.label("一部可以亲手操作的红色通信史")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.place(sub, Rect2(0, 44, 480, 14))
	add_child(sub)

	var panel := UiKit.panel()
	UiKit.place(panel, Rect2(24, 72, 150, 0))
	add_child(panel)
	var holder := VBoxContainer.new()
	panel.add_child(holder)

	buttons = VBoxContainer.new()
	buttons.add_theme_constant_override("separation", 3)
	holder.add_child(buttons)
	buttons.add_child(UiKit.button("开始游戏", open_mode.bind(false), true, "play"))
	buttons.add_child(UiKit.button("展示模式", open_mode.bind(true), true, "flag"))
	buttons.add_child(UiKit.button("史料图鉴", _open_codex, true, "book"))
	buttons.add_child(UiKit.button("操作练习", _show_practice.bind(true), true, "signal"))
	mute_button = UiKit.button("", _toggle_mute, true, "sound")
	buttons.add_child(mute_button)
	buttons.add_child(UiKit.button("退出", Sound.quit_game, true))
	_update_mute()

	practice = VBoxContainer.new()
	practice.visible = false
	holder.add_child(practice)
	for entry: Array in [["连续练习", ""], ["调谐", "tuning"], ["收发", "morse"], ["译电", "cipher"]]:
		practice.add_child(UiKit.button(entry[0], start_prototype.bind(entry[1]), true))
	practice.add_child(UiKit.button("返回", _show_practice.bind(false), true))
	(buttons.get_child(0) as Button).grab_focus()
	print("main_menu ready")


func open_mode(demo: bool) -> void:
	GameState.demo_mode = demo
	GameState.go_to(GameState.TIMELINE_SCENE)


func _open_codex() -> void:
	GameState.demo_mode = false
	GameState.go_to(GameState.CODEX_SCENE)


func _show_practice(on: bool) -> void:
	practice.visible = on
	buttons.visible = not on
	((practice if on else buttons).get_child(0) as Button).grab_focus()


func _toggle_mute() -> void:
	Sound.toggle_mute()
	_update_mute()


func _update_mute() -> void:
	mute_button.text = "声音：关" if Sound.muted else "声音：开"
	mute_button.icon = load(UiKit.UI_DIR + "icons/%s.png" % ("mute" if Sound.muted else "sound"))


func start_prototype(only_type: String) -> void:
	GameState.demo_mode = false
	GameState.start_level(GameState.PROTOTYPE_PATH, only_type)
