extends SceneTree
## Starts the game and closes the window the way the user would.


func _initialize() -> void:
	await process_frame
	var state := root.get_node("GameState")
	state.level_path = "res://data/chapters/ch2.json"
	state.level_filter = "tuning"
	root.add_child((load(state.WORKBENCH_SCENE) as PackedScene).instantiate())
	await create_timer(0.5).timeout
	root.propagate_notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
