extends Node
## Cross-scene progress, saving and the classroom demo-mode switch.

signal demo_mode_changed(enabled: bool)

const SAVE_VERSION := 1
const MENU_SCENE := "res://scenes/main_menu/main_menu.tscn"
const TIMELINE_SCENE := "res://scenes/timeline/timeline.tscn"
const CODEX_SCENE := "res://scenes/codex/codex.tscn"
const WORKBENCH_SCENE := "res://scenes/workbench/workbench.tscn"
const PROTOTYPE_PATH := "res://data/prototype/prototype.json"

var demo_mode: bool = false:
	set(value):
		if demo_mode == value:
			return
		demo_mode = value
		demo_mode_changed.emit(demo_mode)

var save_path: String = "user://save.json"
var level_path: String = PROTOTYPE_PATH
var level_filter: String = ""
var unlocked_chapters: Array[String] = []
var chapter_stars: Dictionary[String, int] = {}


func _ready() -> void:
	load_game()


func can_write_save() -> bool:
	return not demo_mode


func go_to(scene: String) -> void:
	get_tree().change_scene_to_file(scene)


func start_level(path: String, only_type: String = "") -> void:
	level_path = path
	level_filter = only_type
	go_to(WORKBENCH_SCENE)


func complete_chapter(id: String, stars: int) -> void:
	if not can_write_save():
		return
	if not unlocked_chapters.has(id):
		unlocked_chapters.append(id)
	chapter_stars[id] = maxi(stars, int(chapter_stars.get(id, 0)))
	save_game()


func is_completed(id: String) -> bool:
	return chapter_stars.has(id)


func save_game() -> void:
	if not can_write_save():
		return
	var data := {
		"version": SAVE_VERSION,
		"unlocked_chapters": unlocked_chapters,
		"chapter_stars": chapter_stars,
	}
	var tmp := save_path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Cannot write save %s" % tmp)
		return
	f.store_string(JSON.stringify(data, "  "))
	f.close()
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path + ".bak")
		DirAccess.rename_absolute(save_path, save_path + ".bak")
	DirAccess.rename_absolute(tmp, save_path)


func has_save() -> bool:
	if not unlocked_chapters.is_empty() or not chapter_stars.is_empty():
		return true
	return FileAccess.file_exists(save_path) or FileAccess.file_exists(save_path + ".bak")


## Removes the save, its backup and any leftover temp file, then resets progress.
func delete_save() -> bool:
	if not can_write_save():
		return false
	# Backup goes first so an interrupted delete cannot restore old progress.
	for suffix: String in [".bak", ".tmp", ""]:
		var path := save_path + suffix
		if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
			push_warning("Cannot delete save %s" % path)
			return false
	unlocked_chapters.clear()
	chapter_stars.clear()
	level_path = PROTOTYPE_PATH
	level_filter = ""
	return true


func load_game() -> void:
	unlocked_chapters.clear()
	chapter_stars.clear()
	for path: String in [save_path, save_path + ".bak"]:
		if not FileAccess.file_exists(path):
			continue
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
			continue
		var data: Dictionary = json.data
		if int(data.get("version", 0)) > SAVE_VERSION:
			continue
		for id: Variant in data.get("unlocked_chapters", []):
			unlocked_chapters.append(str(id))
		var stars: Dictionary = data.get("chapter_stars", {})
		for id: String in stars:
			chapter_stars[id] = int(stars[id])
		return
