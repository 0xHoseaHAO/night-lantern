extends SceneTree
## Headless test runner: godot --headless --path . --script res://tests/test_runner.gd

const TESTS: Array[String] = [
	"test_project_settings",
	"test_input_actions",
	"test_game_state",
	"test_main_scene",
	"test_data_files",
	"test_operations",
	"test_assets",
	"test_chapter",
]

var passed := 0
var failed := 0


func _initialize() -> void:
	await process_frame
	var state := root.get_node("GameState")
	state.save_path = "user://test_save.json"
	state.load_game()
	for t in TESTS:
		var finished: Variant = await call(t)
		if finished != true:
			failed += 1
			push_error("FAIL %s: did not finish (runtime error?)" % t)
	for suffix: String in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(state.save_path + suffix)
	await root.get_node("Sound").release_all()
	print("Results: %d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 or passed == 0 else 0)


func assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected %s, got %s" % [label, expected, actual])


func test_project_settings() -> bool:
	var expected := {
		"application/config/name": "夜路灯笼",
		"rendering/renderer/rendering_method": "gl_compatibility",
		"display/window/size/viewport_width": 480,
		"display/window/size/viewport_height": 270,
		"display/window/size/window_width_override": 1440,
		"display/window/size/window_height_override": 810,
		"display/window/stretch/mode": "viewport",
		"display/window/stretch/aspect": "keep",
		"display/window/stretch/scale_mode": "integer",
		"rendering/textures/canvas_textures/default_texture_filter": 0,
		"rendering/2d/snap/snap_2d_transforms_to_pixel": true,
	}
	for setting: String in expected:
		assert_eq(ProjectSettings.get_setting(setting), expected[setting], setting)
	return true


func test_input_actions() -> bool:
	for action: String in ["telegraph_key", "tune_down", "tune_up", "undo", "hint", "toggle_fullscreen"]:
		assert_eq(InputMap.has_action(action), true, "input action " + action)
	return true


func test_game_state() -> bool:
	var state := root.get_node_or_null("GameState")
	assert_eq(state != null, true, "GameState autoload")
	assert_eq(root.get_node_or_null("Display") != null, true, "Display autoload")
	if state == null:
		return true
	assert_eq(state.can_write_save(), true, "normal mode writes saves")
	state.demo_mode = true
	assert_eq(state.can_write_save(), false, "demo mode keeps saves")
	state.demo_mode = false
	return true


func test_main_scene() -> bool:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var scene := load(path) as PackedScene
	assert_eq(scene != null, true, "main scene loads")
	if scene == null:
		return true
	var instance := scene.instantiate()
	root.add_child(instance)
	await process_frame
	assert_eq(instance.is_node_ready(), true, "main scene ready")
	instance.queue_free()
	await process_frame
	return true


func test_data_files() -> bool:
	for path in _json_files("res://data"):
		var json := JSON.new()
		assert_eq(json.parse(FileAccess.get_file_as_string(path)), OK, "valid JSON " + path)
	return true


func test_operations() -> bool:
	# Loaded here so autoloads are registered before the scenes compile.
	var suite: RefCounted = (load("res://tests/operation_tests.gd") as GDScript).new(self)
	for t: String in ["test_level_data", "test_tuning", "test_morse", "test_cipher", "test_flow", "test_layout"]:
		var finished: Variant = await suite.call(t)
		if finished != true:
			failed += 1
			push_error("FAIL %s: did not finish (runtime error?)" % t)
	return true


func test_assets() -> bool:
	var suite: RefCounted = (load("res://tests/asset_tests.gd") as GDScript).new(self)
	return suite.run()


func test_chapter() -> bool:
	var suite: RefCounted = (load("res://tests/chapter_tests.gd") as GDScript).new(self)
	for t: String in ["test_chapter_data", "test_full_playthrough", "test_all_chapters", "test_new_operations", "test_demo_mode", "test_pacing", "test_receive_difficulty", "test_space_navigation", "test_splash", "test_map", "test_save", "test_delete_save", "test_menus"]:
		var finished: Variant = await suite.call(t)
		if finished != true:
			failed += 1
			push_error("FAIL %s: did not finish (runtime error?)" % t)
	return true


func _json_files(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for file in DirAccess.get_files_at(dir):
		if file.get_extension() == "json":
			out.append(dir.path_join(file))
	for sub in DirAccess.get_directories_at(dir):
		out.append_array(_json_files(dir.path_join(sub)))
	return out
