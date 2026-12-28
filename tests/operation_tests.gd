extends RefCounted
## Success, failure and retry checks for the three core operations.

const LEVEL := "res://data/prototype/prototype.json"
const WORKBENCH := preload("res://scenes/workbench/workbench.tscn")

var runner: SceneTree
var level: Dictionary


func _init(r: SceneTree) -> void:
	runner = r
	level = LevelData.load_level(LEVEL)


func check(actual: Variant, expected: Variant, label: String) -> void:
	runner.assert_eq(actual, expected, label)


func step(type: String) -> Dictionary:
	for s: Dictionary in level.steps:
		if s.type == type:
			return s
	return {}


func bench(type: String) -> Workbench:
	var state := runner.root.get_node("GameState")
	state.level_path = LEVEL
	state.level_filter = type
	var wb := WORKBENCH.instantiate() as Workbench
	runner.root.add_child(wb)
	await runner.process_frame
	wb.current.set_process(false)
	return wb


func close(wb: Workbench) -> void:
	wb.queue_free()
	runner.root.get_node("GameState").level_filter = ""
	await runner.process_frame


func press(action: String) -> void:
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		runner.root.push_input(e)


func test_level_data() -> bool:
	check(LevelData.validate(level), [] as Array[String], "prototype level valid")
	var broken := level.duplicate(true)
	broken.steps[2].groups = ["99"]
	check(LevelData.validate(broken).is_empty(), false, "unsolvable cipher rejected")
	for action: String in ["confirm", "morse_dot", "morse_dash", "replay"]:
		check(InputMap.has_action(action), true, "input action " + action)
	return true


func test_tuning() -> bool:
	var wb := await bench("tuning")
	var view := wb.current as TuningView
	var t := view.tuning()
	check(t.lock_width, 6.0, "tuning lock width")
	t.set_dial(t.target + 20.0)
	var far := t.strength()
	t.set_dial(t.target + 5.0)
	check(t.strength() > far, true, "signal grows near target")
	t.set_dial(t.target + 2.5)
	check(t.heard_callsign(), t.callsign, "target callsign heard")
	press("confirm")
	check(t.state, OperationLogic.State.SUCCEEDED, "tuning success")
	check(wb.overlay.visible and wb.next_button.visible, true, "tuning success overlay")

	press("replay")
	t = view.tuning()
	check(t.state, OperationLogic.State.PLAYING, "tuning replay")
	t.set_dial(float(t.stations[1].frequency))
	t.lock()
	check(t.mistakes, 1, "decoy counts as mistake")
	for i in t.max_mistakes - 1:
		t.lock()
	check(t.state, OperationLogic.State.FAILED, "tuning failure")
	check(wb.overlay.visible and not wb.next_button.visible, true, "tuning failure overlay")
	wb.retry_button.pressed.emit()
	t = view.tuning()
	check(t.state, OperationLogic.State.PLAYING, "tuning retry")
	check(t.mistakes, 0, "tuning retry clears mistakes")
	check(t.dial, float(step("tuning").start), "tuning retry resets dial")
	t.tick(t.time_limit + 1.0)
	check(t.state, OperationLogic.State.FAILED, "tuning timeout")
	await close(wb)
	return true


func _send_symbol(m: MorseLogic, symbol: String) -> void:
	m.key_down()
	m.tick(m.dot_time if symbol == "." else m.dash_time)
	m.key_up()


func test_morse() -> bool:
	var wb := await bench("morse")
	var view := wb.current as MorseView
	var m := view.morse()
	check(m.classify(m.dot_time), ".", "short press is dot")
	check(m.classify(m.dash_time + m.tolerance), "-", "dash inside window")
	check(m.classify(m.dash_time + m.tolerance + 0.05), "", "overlong press rejected")
	m.tick(m.playback_segments()[0].x + 0.01)
	check(m.signal_on(), true, "receive signal visible")
	while m.is_playing() and m.phase == MorseLogic.Phase.RECEIVE:
		for symbol in m.expected():
			press("morse_dot" if symbol == "." else "morse_dash")
	check(m.phase, MorseLogic.Phase.SEND, "morse moves to send")
	for b in view.find_children("*", "Button", true, false):
		check((b as Button).focus_mode, Control.FOCUS_NONE, "morse button ignores space")
	var down := InputEventAction.new()
	down.action = "telegraph_key"
	down.pressed = true
	runner.root.push_input(down)
	check(m.holding, true, "telegraph key press starts hold")
	m.tick(m.dot_time if m.expected()[0] == "." else m.dash_time)
	var up := InputEventAction.new()
	up.action = "telegraph_key"
	up.pressed = false
	runner.root.push_input(up)
	check(m.entered.length(), 1, "telegraph key release sends symbol")
	while m.is_playing():
		for symbol in m.expected().substr(m.entered.length()):
			_send_symbol(m, symbol)
	check(m.state, OperationLogic.State.SUCCEEDED, "morse success")

	wb.retry_step()
	m = view.morse()
	for i in m.max_mistakes:
		for symbol in m.expected():
			m.enter_symbol("-" if symbol == "." else ".")
	check(m.state, OperationLogic.State.FAILED, "morse failure")
	check(wb.overlay.visible, true, "morse failure overlay")
	press("replay")
	m = view.morse()
	check(m.state, OperationLogic.State.PLAYING, "morse retry")
	check(m.index, 0, "morse retry restarts")
	check(m.phase, MorseLogic.Phase.RECEIVE, "morse retry back to receive")
	await close(wb)
	return true


func test_cipher() -> bool:
	var wb := await bench("cipher")
	var view := wb.current as CipherView
	var c := view.cipher()
	c.place("甲")
	c.place("乙")
	press("undo")
	check(c.slots[1], "", "cipher undo")
	check(c.selected, 1, "cipher undo restores selection")
	press("undo")
	press("hint")
	check(c.slots[0], c.answer_for(0), "cipher hint")
	for i in c.groups.size():
		c.select(i)
		c.place(c.answer_for(i))
	press("confirm")
	check(c.state, OperationLogic.State.SUCCEEDED, "cipher success")

	wb.retry_step()
	c = view.cipher()
	for i in c.groups.size():
		c.place("错")
	for i in c.max_mistakes:
		c.submit()
	check(c.state, OperationLogic.State.FAILED, "cipher failure")
	check(wb.overlay.visible, true, "cipher failure overlay")
	wb.retry_step()
	c = view.cipher()
	check(c.state, OperationLogic.State.PLAYING, "cipher retry")
	check(c.slots.count(""), c.groups.size(), "cipher retry clears slots")
	check(view.slot_buttons.size(), c.groups.size(), "cipher slots not duplicated")
	await close(wb)
	return true


func test_flow() -> bool:
	var wb := await bench("")
	check(wb.steps.size(), 3, "three steps in flow")
	var t := (wb.current as TuningView).tuning()
	t.set_dial(t.target)
	t.lock()
	press("confirm")
	check(wb.current is MorseView, true, "flow advances to morse")
	await close(wb)
	return true


func test_layout() -> bool:
	var vp := SubViewport.new()
	vp.size = Vector2i(480, 270)
	runner.root.add_child(vp)
	var state := runner.root.get_node("GameState")
	state.level_path = "res://data/chapters/ch2.json"
	for type: String in ["tuning", "morse", "cipher", "map"]:
		state.level_filter = type
		var wb := WORKBENCH.instantiate() as Workbench
		vp.add_child(wb)
		await runner.process_frame
		await runner.process_frame
		var screen := Rect2(0, 0, 480, 270)
		var off: Array[String] = []
		for node in wb.find_children("*", "Control", true, false):
			var c := node as Control
			if c.is_visible_in_tree() and not screen.encloses(c.get_global_rect()):
				off.append("%s %s" % [c.get_class(), c.get_global_rect()])
		check(off, [] as Array[String], "%s fits 480x270" % type)
		check(wb.host.get_global_rect().intersects(wb.status_bar.get_global_rect()), false, "%s panel clear of status bar" % type)
		wb.free()
	state.level_filter = ""
	state.level_path = LEVEL
	vp.free()
	return true
