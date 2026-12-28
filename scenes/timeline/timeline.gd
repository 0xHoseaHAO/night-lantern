class_name Timeline
extends Control
## Chapter selection on a 3D map table, driven by data/chapters/index.json.

const INDEX := "res://data/chapters/index.json"
const MARKERS := "res://assets/art/maps/markers/"
const MAP_W := 9.6
const MAP_H := 5.4

var entries: Array = []
var selected: int = 0
var stage: Stage3D
var map_layer: Control
var name_label: Label
var info_label: Label
var start_button: Button
var nodes: Array[Sprite3D] = []
var courier: AnimatedSprite3D
var _markers: Dictionary = {}


static func next_level(id: String) -> String:
	var list: Array = LevelData.load_level(INDEX).chapters
	for i in list.size() - 1:
		if list[i].id == id:
			return str(list[i + 1].get("level", ""))
	return ""


func _ready() -> void:
	var index := LevelData.load_level(INDEX)
	entries = index.chapters
	for kind: String in ["node_off", "node_on", "node_current"]:
		_markers[kind] = load(MARKERS + kind + ".png")
	stage = Stage3D.attach(self, "timeline")
	_build_table(str(index.timeline_map))
	Sound.play_music("res://assets/audio/music/music_calm.ogg")
	Sound.play_ambience("")
	map_layer = Control.new()
	map_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_layer.gui_input.connect(_on_map_input)
	map_layer.draw.connect(_draw_labels)
	add_child(map_layer)

	var panel := UiKit.panel()
	UiKit.place(panel, Rect2(4, 4, 472, 0))
	add_child(panel)
	var row := HBoxContainer.new()
	panel.add_child(row)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 0)
	row.add_child(col)
	name_label = UiKit.label("", UiKit.ACCENT)
	col.add_child(name_label)
	info_label = UiKit.wrapped()
	info_label.custom_minimum_size.x = 250
	col.add_child(info_label)
	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation", 2)
	row.add_child(actions)
	start_button = UiKit.button("进入章节 (Enter)", start_selected, false, "play")
	actions.add_child(start_button)
	var sub := HBoxContainer.new()
	actions.add_child(sub)
	sub.add_child(UiKit.button("图鉴", _open_codex, false, "book"))
	sub.add_child(UiKit.button("返回 (Esc)", GameState.go_to.bind(GameState.MENU_SCENE)))

	var foot := UiKit.panel()
	UiKit.place(foot, Rect2(4, 246, 472, 20))
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(foot)
	var hint := "方向键或点击节点选择章节，按顺序解锁。"
	if GameState.demo_mode:
		hint = "展示模式：可进入任意章节，判定放宽，进度不保存。"
	var hint_label := UiKit.label(hint, UiKit.ACCENT if GameState.demo_mode else UiKit.MUTED)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_child(hint_label)

	for i in entries.size():
		if is_open(i):
			selected = i
			if not GameState.is_completed(str(entries[i].id)):
				break
	select(selected)


func _build_table(path: String) -> void:
	var top := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(MAP_W, MAP_H)
	top.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load(path)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	top.material_override = mat
	top.position = Vector3(0, 0.01, 0)
	stage.add_child(top)
	for i in entries.size():
		var s := Sprite3D.new()
		s.texture = _markers.node_off
		s.pixel_size = 0.03
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.position = _world(i) + Vector3(0, 0.12, 0)
		stage.add_child(s)
		nodes.append(s)
	courier = AnimatedSprite3D.new()
	courier.sprite_frames = load("res://assets/art/frames/characters_sprites_courier.tres")
	courier.pixel_size = 0.04
	courier.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	courier.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	courier.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	courier.offset = Vector2(0, 12)
	stage.add_child(courier)
	courier.play("idle")


func is_open(i: int) -> bool:
	var entry: Dictionary = entries[i]
	if not entry.has("level"):
		return false
	if GameState.demo_mode or i == 0 or GameState.is_completed(str(entry.id)):
		return true
	return GameState.is_completed(str(entries[i - 1].id))


func select(i: int) -> void:
	selected = clampi(i, 0, entries.size() - 1)
	var entry: Dictionary = entries[selected]
	var chapter := HistoryDb.chapter(str(entry.id))
	name_label.text = str(chapter.get("name", entry.id))
	var info := "%s · %s" % [chapter.get("period", ""), chapter.get("location", "")]
	if not entry.has("level"):
		info += "\n本章尚在制作中"
	elif GameState.is_completed(str(entry.id)):
		info += "\n已完成，星级 %d/3" % GameState.chapter_stars[str(entry.id)]
	elif not is_open(selected):
		info += "\n完成上一章后解锁"
	else:
		info += "\n尚未完成"
	info_label.text = info
	start_button.disabled = not is_open(selected)
	for n in nodes.size():
		var kind := "node_off"
		if n == selected:
			kind = "node_current"
		elif is_open(n):
			kind = "node_on"
		nodes[n].texture = _markers[kind]
		nodes[n].pixel_size = 0.04 if n == selected else 0.03
	var frames := str(entry.get("courier", "courier"))
	courier.sprite_frames = load("res://assets/art/frames/characters_sprites_%s.tres" % frames)
	courier.play("idle")
	courier.position = _world(selected) + Vector3(0.45, 0, -0.1)


func start_selected() -> void:
	if is_open(selected):
		GameState.start_level(str(entries[selected].level))


func _open_codex() -> void:
	Codex.return_scene = GameState.TIMELINE_SCENE
	GameState.go_to(GameState.CODEX_SCENE)


func _world(i: int) -> Vector3:
	var p: Array = entries[i].pos
	return Vector3((float(p[0]) / 480.0 - 0.5) * MAP_W, 0.0, (float(p[1]) / 270.0 - 0.5) * MAP_H)


func screen_pos(i: int) -> Vector2:
	return stage.camera.unproject_position(nodes[i].position)


func _process(_delta: float) -> void:
	map_layer.queue_redraw()


func _draw_labels() -> void:
	var font := get_theme_default_font()
	for i in entries.size():
		var text := str(entries[i].get("short", i))
		if GameState.is_completed(str(entries[i].id)):
			text += " %d星" % GameState.chapter_stars[str(entries[i].id)]
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		var at := screen_pos(i).round()
		var box := Rect2(at.x - w / 2.0 - 2, at.y + 10, w + 4, 14)
		map_layer.draw_rect(box, UiKit.NIGHT)
		map_layer.draw_string(font, Vector2(box.position.x + 2, box.position.y + 11), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, UiKit.ACCENT if i == selected else UiKit.TEXT)


func _on_map_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in entries.size():
			if event.position.distance_to(screen_pos(i)) <= 14.0:
				Sound.ui("click", -6.0)
				if i == selected and (event as InputEventMouseButton).double_click:
					start_selected()
				else:
					select(i)
				return


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		GameState.go_to(GameState.MENU_SCENE)
	elif event.is_action_pressed("tune_down", true):
		select(selected - 1)
	elif event.is_action_pressed("tune_up", true):
		select(selected + 1)
	elif event.is_action_pressed("confirm", false, true):
		start_selected()
