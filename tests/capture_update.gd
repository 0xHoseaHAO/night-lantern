extends SceneTree
## Windowed capture of the splash and each cipher: godot --path . --script res://tests/capture_update.gd -- <out_dir>

var out := ""


func _initialize() -> void:
	await process_frame
	out = OS.get_cmdline_user_args()[0]
	var state := root.get_node("GameState")
	state.save_path = "user://capture_save.json"
	state.load_game()
	var sp: Control = (load("res://scenes/splash/splash.tscn") as PackedScene).instantiate()
	root.add_child(sp)
	sp.set("_hold", 100.0)
	await create_timer(4.5).timeout
	await _shot("splash")
	sp.free()
	for id: String in ["ch1", "ch2", "ch3", "ch4", "ch5", "ch6", "ch7"]:
		state.level_path = "res://data/chapters/%s.json" % id
		state.level_filter = "cipher"
		var wb: Control = (load(state.WORKBENCH_SCENE) as PackedScene).instantiate()
		root.add_child(wb)
		await process_frame
		var c = wb.current.cipher()
		c.place(c.answer_for(0))
		await create_timer(1.2).timeout
		await _shot(id)
		wb.free()
	state.level_filter = "morse"
	var m: Control = (load(state.WORKBENCH_SCENE) as PackedScene).instantiate()
	root.add_child(m)
	await create_timer(1.2).timeout
	await _shot("morse")
	m.free()
	await root.get_node("Sound").release_all()
	quit()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
