extends SceneTree
## Windowed capture of each chapter: godot --path . --script res://tests/capture_chapters.gd -- <out_dir>

var out := ""


func _initialize() -> void:
	await process_frame
	out = OS.get_cmdline_user_args()[0]
	var state := root.get_node("GameState")
	state.save_path = "user://capture_save.json"
	state.load_game()
	var index: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/chapters/index.json"))
	for entry: Dictionary in index.chapters:
		state.level_path = entry.level
		var wb: Control = (load(state.WORKBENCH_SCENE) as PackedScene).instantiate()
		root.add_child(wb)
		await process_frame
		wb.begin()
		var pick := 0
		var level: Dictionary = wb.level
		var wanted := {"prologue": "choice", "ch1": "morse", "ch2": "tuning", "ch3": "cipher", "ch4": "relay", "ch5": "map", "ch6": "power", "ch7": "choice"}
		for i in level.steps.size():
			if level.steps[i].type == wanted.get(entry.id, ""):
				pick = i
				break
		for i in pick + 1:
			wb.dialogue.visible = false
			wb.start_step(i)
		if wb.dialogue.visible:
			wb.dialogue.advance()
		await _shot(str(entry.id))
		wb.free()
	state.demo_mode = true
	for pair: Array in [["menu", state.MENU_SCENE], ["timeline", state.TIMELINE_SCENE], ["codex", state.CODEX_SCENE]]:
		var ui: Node = (load(pair[1]) as PackedScene).instantiate()
		root.add_child(ui)
		await _shot(pair[0])
		ui.free()
	state.level_path = "res://data/chapters/ch3.json"
	var demo: Control = (load(state.WORKBENCH_SCENE) as PackedScene).instantiate()
	root.add_child(demo)
	await process_frame
	demo.begin()
	for i in 11:
		demo.dialogue.visible = false
		demo.start_step(i)
	await _shot("demo")
	demo.use_stage("memorial")
	demo._clear_operation()
	await _shot("memorial")
	demo.free()
	state.level_path = "res://data/chapters/epilogue.json"
	var ep: Control = (load(state.WORKBENCH_SCENE) as PackedScene).instantiate()
	root.add_child(ep)
	await process_frame
	ep.begin()
	ep.dialogue.visible = false
	ep.start_step(2)
	ep.dialogue.advance()
	await _shot("review")
	ep.free()
	await root.get_node("Sound").release_all()
	quit()


func _shot(name: String) -> void:
	await create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
