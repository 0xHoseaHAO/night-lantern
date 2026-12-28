extends RefCounted
## Chapter data checks and a full playthrough of chapter 2.

const CH2 := "res://data/chapters/ch2.json"

var runner: SceneTree


func _init(r: SceneTree) -> void:
	runner = r


func check(actual: Variant, expected: Variant, label: String) -> void:
	runner.assert_eq(actual, expected, label)


func state() -> Node:
	return runner.root.get_node("GameState")


var viewport: Viewport


func press(action: String) -> void:
	var target: Viewport = viewport if viewport != null else runner.root
	for down in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		target.push_input(e)


func test_chapter_data() -> bool:
	var index := LevelData.load_level(Timeline.INDEX)
	var text := ""
	for entry: Dictionary in index.chapters:
		var id := str(entry.id)
		check(HistoryDb.chapter(id).is_empty(), false, "timeline chapter " + id)
		check(entry.has("level"), true, "chapter has level " + id)
		var level := LevelData.load_level(str(entry.level))
		check(LevelData.validate(level), [] as Array[String], "valid level " + id)
		check(str(level.id), id, "level id matches")
		var raw := FileAccess.get_file_as_string(str(entry.level)) + FileAccess.get_file_as_string(str(level.dialogue))
		text += raw
		var missing_res: Array[String] = []
		for m in RegEx.create_from_string("res://[^\"]+").search_all(raw):
			var path := m.get_string()
			if not ResourceLoader.exists(path) and not FileAccess.file_exists(path):
				missing_res.append(path)
		check(missing_res, [] as Array[String], "resources exist " + id)
		var dlg := LevelData.load_level(str(level.dialogue))
		var bad: Array[String] = []
		for scene: String in dlg.scenes:
			for line: Dictionary in dlg.scenes[scene]:
				var who := str(line.speaker)
				if who != "courier" and who != "narrator":
					if not dlg.speakers[who].get("narrated", false) or not line.has("card"):
						bad.append("%s %s" % [scene, who])
				if who == "narrator" and not line.has("card") and id != "epilogue":
					bad.append("%s narrator" % scene)
		check(bad, [] as Array[String], "history lines are sourced " + id)
		for card in HistoryDb.chapter_cards(id):
			text += JSON.stringify(card) + HistoryDb.source_line(card)
	var cards: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(HistoryDb.PATH))
	for card: Dictionary in cards.cards:
		check(card.sources.is_empty(), false, "card has source " + str(card.id))
	check(HistoryDb.card("ch4_09").is_empty(), true, "excluded card not shipped")
	var font: FontFile = load("res://assets/fonts/fusion-pixel-12px-proportional-zh_hans.ttf")
	var missing := ""
	for ch in text:
		var code := ch.unicode_at(0)
		if code > 32 and not font.has_char(code) and not missing.contains(ch):
			missing += ch
	check(missing, "", "font covers chapter text")
	return true


func _solve(view: OperationView) -> void:
	if view is TuningView:
		var t := (view as TuningView).tuning()
		t.set_dial(t.target)
		press("confirm")
	elif view is MorseView:
		var m := (view as MorseView).morse()
		while m.is_playing():
			for s in m.expected():
				if m.phase == MorseLogic.Phase.RECEIVE:
					press("morse_dot" if s == "." else "morse_dash")
				else:
					if m.use_battery and m.battery < 0.4:
						press("charge")
					if m.stealth:
						m.tick(1.0)
					m.key_down()
					m.tick(m.dot_time if s == "." else m.dash_time)
					m.key_up()
	elif view is CipherView:
		var c := (view as CipherView).cipher()
		for i in c.groups.size():
			c.select(i)
			c.place(c.answer_for(i))
		press("confirm")
	elif view is MapView:
		var mp := (view as MapView).map_logic()
		for target in mp.targets:
			mp.mark(str(target.place))
	elif view is ChoiceView:
		var ch := (view as ChoiceView).choice()
		while ch.is_playing():
			var want := str(ch.answers()[ch.picked.size()])
			while str(ch.options()[ch.cursor].id) != want:
				press("tune_up")
			press("confirm")
	elif view is RelayView:
		var r := (view as RelayView).relay()
		while r.is_playing():
			press("charge" if r.battery[r.marching()] <= 0 else "confirm")
	elif view is PowerView:
		var p := (view as PowerView).power()
		while p.is_playing():
			p.tick(0.05, -1.0 if p.level > 0.55 else (1.0 if p.level < 0.45 else 0.0))


func test_all_chapters() -> bool:
	var vp := SubViewport.new()
	vp.size = Vector2i(480, 270)
	runner.root.add_child(vp)
	viewport = vp
	var screen := Rect2(0, 0, 480, 270)
	for entry: Dictionary in LevelData.load_level(Timeline.INDEX).chapters:
		var id := str(entry.id)
		state().level_path = str(entry.level)
		state().level_filter = ""
		var wb := (load(state().WORKBENCH_SCENE) as PackedScene).instantiate() as Workbench
		vp.add_child(wb)
		await runner.process_frame
		press("confirm")
		var guard := 0
		var layout: Array[String] = []
		while not wb.finished and guard < 200:
			guard += 1
			var type := str(wb.steps[wb.step_index].type)
			if wb.dialogue.visible:
				for i in wb.dialogue.lines.size():
					wb.dialogue.index = i
					wb.dialogue._show_line()
					await runner.process_frame
					if wb.dialogue.get_combined_minimum_size().y > 64:
						layout.append("dialogue %s" % wb.dialogue.text_label.text)
				wb.dialogue.skip()
				continue
			var view := wb.current
			view.set_process(false)
			await runner.process_frame
			await runner.process_frame
			for node in wb.find_children("*", "Control", true, false):
				var c := node as Control
				if c.is_visible_in_tree() and not screen.encloses(c.get_global_rect()):
					layout.append("%s %s %s" % [type, c.get_class(), c.get_global_rect()])
			if wb.host.get_global_rect().intersects(wb.status_bar.get_global_rect()):
				layout.append("%s overlaps status %s" % [wb.steps[wb.step_index].title, wb.host.get_global_rect()])
			_solve(view)
			check(view.logic.state, OperationLogic.State.SUCCEEDED, "%s step %d %s solved" % [id, wb.step_index, type])
			if view.logic.state != OperationLogic.State.SUCCEEDED:
				break
			press("confirm")
			await runner.process_frame
		await runner.process_frame
		await runner.process_frame
		for node in wb.find_children("*", "Button", true, false):
			var b := node as Button
			if b.is_visible_in_tree() and not screen.encloses(b.get_global_rect()):
				layout.append("summary %s" % b.text)
		check(layout, [] as Array[String], id + " layout")
		check(wb.finished, true, id + " finished")
		check(wb.stars, 3, id + " three stars")
		check(state().is_completed(id), true, id + " saved")
		wb.free()
	viewport = null
	vp.free()
	state().level_path = state().PROTOTYPE_PATH
	state().unlocked_chapters.clear()
	state().chapter_stars.clear()
	return true


func test_full_playthrough() -> bool:
	state().level_path = CH2
	state().level_filter = ""
	var wb := (load(state().WORKBENCH_SCENE) as PackedScene).instantiate() as Workbench
	runner.root.add_child(wb)
	await runner.process_frame
	check(wb.stage.camera.current, true, "3D camera active")
	check(wb.intro != null, true, "chapter intro shown")
	press("confirm")
	check(wb.intro == null, true, "intro dismissed")
	var seen := {}
	var guard := 0
	while not wb.finished and guard < 500:
		guard += 1
		var type := str(wb.steps[wb.step_index].type)
		seen[type] = true
		if wb.dialogue.visible:
			press("confirm")
			press("confirm")
			continue
		var view := wb.current
		view.set_process(false)
		if type == "tuning":
			check((view as TuningView).static_player.playing, true, "tuning static plays")
		if guard == 1 or not seen.has("retried"):
			seen["retried"] = true
			var t := (view as TuningView).tuning()
			for i in t.max_mistakes:
				t.lock()
			check(wb.overlay.visible, true, "chapter failure overlay")
			press("replay")
		_solve(view)
		check(view.logic.state, OperationLogic.State.SUCCEEDED, "step %d %s solved" % [wb.step_index, type])
		press("confirm")
		await runner.process_frame
	check(wb.finished, true, "chapter finished")
	for type: String in ["dialogue", "tuning", "morse", "cipher", "map"]:
		check(seen.has(type), true, "chapter includes " + type)
	check(wb.stars, 2, "one retry gives two stars")
	check(state().is_completed("ch2"), true, "chapter progress saved")
	wb.queue_free()
	state().level_path = state().PROTOTYPE_PATH
	await runner.process_frame
	return true


func test_new_operations() -> bool:
	var data := {"rounds": [{"prompt": "p", "options": [{"id": "a", "label": "a"}, {"id": "b", "label": "b"}], "answers": ["b", "a"]}]}
	var c := ChoiceLogic.new(data)
	c.pick("a")
	check(c.mistakes, 1, "choice wrong order")
	c.pick("b")
	c.pick("a")
	check(c.state, OperationLogic.State.SUCCEEDED, "choice success")
	var r := RelayLogic.new({"legs": 3, "battery": [1, 0], "fuel": 0})
	r.swap()
	check(r.state, OperationLogic.State.FAILED, "relay out of power")
	var p := PowerLogic.new({"grace": 0.1, "max_mistakes": 1})
	p.level = 0.0
	p.tick(0.2, -1.0)
	check(p.state, OperationLogic.State.FAILED, "power failure")
	var power_step: Dictionary = LevelData.load_level("res://data/chapters/ch6.json").steps.filter(func(s: Dictionary) -> bool: return s.type == "power")[0]
	var hard := PowerLogic.new(power_step)
	check(hard.high - hard.low < 0.4 and hard.grace < 1.5 and hard.wobble_scale > 1.0, true, "generator harder")
	check(hard.wobble_scale * 0.24 < 0.45, true, "generator still controllable")
	var idle := PowerLogic.new(power_step)
	for i in 600:
		idle.tick(0.05)
	check(idle.mistakes > 0, true, "generator needs input")
	check(PowerLogic.new(LevelData.relax(power_step)).wobble_scale, 1.0, "demo generator eased")
	var table := {"1": "----"}
	var m := MorseLogic.new({"code_table": table, "send": ["1"], "stealth": true})
	for i in 4:
		m.key_down()
		m.tick(0.45)
		m.key_up()
	check(m.mistakes, 1, "stealth exposure")
	var b := MorseLogic.new({"code_table": table, "send": ["1"], "battery": true, "drain": 3.0})
	b.key_down()
	b.tick(0.4)
	check(b.mistakes, 1, "battery drained")
	var t := TuningLogic.new({"target": 50, "drift": 5})
	t.tick(1.0)
	check(t.target != 50.0, true, "tuning drift")
	return true


func test_demo_mode() -> bool:
	var s := state()
	s.demo_mode = true
	var tl := (load(s.TIMELINE_SCENE) as PackedScene).instantiate() as Timeline
	runner.root.add_child(tl)
	await runner.process_frame
	check(tl.is_open(tl.entries.size() - 1), true, "demo opens every chapter")
	tl.free()
	var cx := (load(s.CODEX_SCENE) as PackedScene).instantiate() as Codex
	runner.root.add_child(cx)
	await runner.process_frame
	check(cx.cards.size(), 77, "demo codex shows all cards")
	cx.turn_chapter(1)
	check(str(cx.cards[cx.index].chapter), "ch1", "codex next chapter")
	cx.free()
	for id: String in ["prologue", "ch1", "ch3", "ch4", "ch5", "ch6", "ch7"]:
		s.level_path = "res://data/chapters/%s.json" % id
		var wb := (load(s.WORKBENCH_SCENE) as PackedScene).instantiate() as Workbench
		runner.root.add_child(wb)
		await runner.process_frame
		wb.toggle_auto_demo()
		var guard := 0
		while not wb.finished and guard < 2000:
			guard += 1
			if wb.current != null:
				wb.current.set_process(false)
			wb._process(2.0)
		check(wb.finished, true, "auto demo finishes " + id)
		wb.free()
	check(s.is_completed("ch1"), false, "demo progress not saved")
	s.demo_mode = false
	s.level_path = s.PROTOTYPE_PATH
	tl = (load(s.TIMELINE_SCENE) as PackedScene).instantiate() as Timeline
	runner.root.add_child(tl)
	await runner.process_frame
	check(tl.is_open(0), true, "first chapter open")
	check(tl.is_open(tl.entries.size() - 1), false, "later chapter locked")
	tl.free()
	return true


func test_pacing() -> bool:
	var modes := {}
	var last_len := 0
	var last_sent := 0
	var last_groups := 0
	for entry: Dictionary in LevelData.load_level(Timeline.INDEX).chapters:
		var id := str(entry.id)
		var level := LevelData.load_level(str(entry.level))
		var ciphers := 0
		var length := 0
		var sent := 0
		for s: Dictionary in level.steps:
			if s.type == "cipher":
				ciphers += 1
				var c := CipherLogic.new(s)
				check(modes.has(c.mode), false, "unique cipher mode " + c.mode)
				modes[c.mode] = id
				check(c.pages.size() > 1, true, id + " codebook has pages")
				check(c.groups.size() >= last_groups, true, id + " cipher grows")
				last_groups = c.groups.size()
				for p in c.pages:
					check((p.entries as Dictionary).size() <= 9, true, id + " page fits")
			elif s.type == "morse":
				var r := "".join(s.receive).length()
				var t := "".join(s.send).length()
				length = maxi(length, maxi(r, t))
				sent = maxi(sent, t)
		if id.begins_with("ch"):
			check(ciphers, 1, id + " has one cipher")
			check(length > last_len, true, "%s telegram longer (%d)" % [id, length])
			check(sent > last_sent, true, "%s sent telegram longer (%d)" % [id, sent])
			last_len = length
			last_sent = sent
	return true


func test_receive_difficulty() -> bool:
	var prev: MorseLogic = null
	var prev_len := 0
	var rungs := 0
	for entry: Dictionary in LevelData.load_level(Timeline.INDEX).chapters:
		var level := LevelData.load_level(str(entry.level))
		for s: Dictionary in level.steps:
			if s.type != "morse" or (s.receive as Array).is_empty():
				continue
			rungs += 1
			var name := "%s %s" % [entry.id, s.title]
			var step := LevelData.resolve_step(level, s)
			var m := MorseLogic.new(step)
			var n := "".join(s.receive).length()
			check(int(s.get("receive_level", 0)), rungs, name + " receive level")
			check(m.receive_unit <= 0.2 and m.trace_hold >= 0.5 and m.replays >= 0 and m.check_whole, true, name + " harder receive")
			if prev != null:
				check(m.receive_unit < prev.receive_unit, true, name + " faster")
				check(m.trace_hold < prev.trace_hold, true, name + " shorter trace")
				check(m.replays <= prev.replays, true, name + " no more replays")
				check(m.receive_burst >= prev.receive_burst, true, name + " burst grows")
				check(n >= prev_len, true, name + " receive length grows")
			prev = m
			prev_len = n
			var easy := MorseLogic.new(LevelData.relax(step))
			check(easy.trace_hold < 0.0 and easy.replays < 0 and easy.receive_burst == 1 and not easy.check_whole, true, name + " demo stays easy")
	check(rungs, 7, "receive steps")

	var table := {"1": ".-", "2": "-.."}
	var m := MorseLogic.new({"code_table": table, "receive": ["12", "1"], "receive_burst": 2, "replays": 1,
		"trace_hold": 1.0, "check_whole": true, "max_mistakes": 3})
	check(m.expected(), ".--..", "burst joins digits")
	check(m.phase_progress(), Vector2i(0, 3), "progress counts digits")
	var segs := m.playback_segments()
	check(is_equal_approx(segs[2].x - segs[1].y, m.receive_unit * 3.0), true, "gap between burst digits")
	m.tick(m.playback_length() + 0.5)
	check(m.trace_alpha(), 1.0, "trace holds")
	m.tick(0.25)
	check(is_equal_approx(m.trace_alpha(), 0.5), true, "trace fades")
	m.tick(0.5)
	check(m.trace_alpha(), 0.0, "trace gone")
	m.replay()
	check(m.trace_alpha(), 1.0, "replay restores trace")
	m.tick(0.3)
	m.replay()
	check(m.playback_time > 0.0 and not m.can_replay(), true, "replays are limited")
	m.enter_symbol("-")
	check(m.mistakes, 0, "judged after whole burst")
	for i in 4:
		m.enter_symbol(".")
	check(m.mistakes, 1, "wrong burst is a mistake")
	check(m.entered, "", "wrong burst cleared")
	for symbol in m.expected():
		m.enter_symbol(symbol)
	check(m.phase_progress(), Vector2i(2, 3), "burst advances")
	check(m.replays_left, 1, "replays refill per burst")
	return true


func test_space_navigation() -> bool:
	state().level_path = "res://data/chapters/epilogue.json"
	state().level_filter = ""
	var wb := (load(state().WORKBENCH_SCENE) as PackedScene).instantiate() as Workbench
	runner.root.add_child(wb)
	await runner.process_frame
	press("telegraph_key")
	check(wb.intro == null, true, "space starts chapter")
	while not wb.finished:
		wb.dialogue.skip()
	check(wb.finished, true, "epilogue finished")
	wb.free()
	state().level_path = CH2
	state().level_filter = "tuning"
	wb = (load(state().WORKBENCH_SCENE) as PackedScene).instantiate() as Workbench
	runner.root.add_child(wb)
	await runner.process_frame
	_solve(wb.current)
	press("telegraph_key")
	check(wb.step_index, 1, "space continues after success")
	wb.free()
	state().level_filter = "cipher"
	wb = (load(state().WORKBENCH_SCENE) as PackedScene).instantiate() as Workbench
	runner.root.add_child(wb)
	await runner.process_frame
	var cv := wb.current as CipherView
	press("book_next")
	check(cv.cipher().page, 1, "codebook turns page")
	press("book_prev")
	check(cv.cipher().page, 0, "codebook turns back")
	wb._clear_operation()
	await runner.process_frame
	check(wb.find_children("*", "GridContainer", true, false).is_empty(), true, "codebook removed")
	wb.free()
	state().level_filter = ""
	state().level_path = state().PROTOTYPE_PATH
	state().unlocked_chapters.clear()
	state().chapter_stars.clear()
	return true


func test_splash() -> bool:
	var data := LevelData.load_level(Splash.DATA)
	check(HistoryDb.card(str(data.card)).is_empty(), false, "splash card exists")
	var sp := (load("res://scenes/splash/splash.tscn") as PackedScene).instantiate() as Splash
	runner.root.add_child(sp)
	await runner.process_frame
	check(sp.quote_label.text.contains("打着灯笼走夜路"), true, "splash shows quote")
	sp.free()
	return true


func test_map() -> bool:
	var level := LevelData.load_level(CH2)
	var step: Dictionary = level.steps.filter(func(s: Dictionary) -> bool: return s.type == "map")[0]
	var m := MapLogic.new(step)
	m.mark("jian")
	check(m.mistakes, 1, "wrong place is a mistake")
	m.mark("futian")
	m.mark("donggu")
	check(m.state, OperationLogic.State.SUCCEEDED, "map success")
	var f := MapLogic.new(step)
	for i in f.max_mistakes:
		f.mark("jian")
	check(f.state, OperationLogic.State.FAILED, "map failure")
	return true


func test_save() -> bool:
	var s := state()
	s.complete_chapter("ch2", 3)
	s.load_game()
	check(s.chapter_stars.get("ch2", 0), 3, "save round trip")
	s.demo_mode = true
	s.complete_chapter("ch3", 3)
	check(s.is_completed("ch3"), false, "demo mode does not save")
	s.demo_mode = false
	return true


func test_delete_save() -> bool:
	var s := state()
	var index: Array = LevelData.load_level(Timeline.INDEX).chapters
	var first := str(index[0].id)
	s.complete_chapter(first, 2)
	s.complete_chapter(first, 3)
	var path: String = s.save_path
	check(FileAccess.file_exists(path + ".bak"), true, "backup exists before delete")
	var tmp := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	tmp.store_string("{}")
	tmp.close()
	s.demo_mode = true
	check(s.delete_save(), false, "demo mode cannot delete")
	check(s.is_completed(first), true, "demo mode keeps progress")

	var vp := SubViewport.new()
	vp.size = Vector2i(480, 270)
	runner.root.add_child(vp)
	viewport = vp
	var menu := (load(s.MENU_SCENE) as PackedScene).instantiate() as Control
	vp.add_child(menu)
	await runner.process_frame
	var entry: Button = menu.delete_button
	check(entry.disabled, false, "delete entry enabled with a save")
	entry.pressed.emit()
	await runner.process_frame
	await runner.process_frame
	check(menu.confirm_layer.visible, true, "delete asks for confirmation")
	check(s.is_completed(first), true, "progress kept until confirmed")
	check(vp.gui_get_focus_owner() == menu.cancel_button, true, "cancel focused by default")
	var off: Array[String] = []
	for node in menu.confirm_layer.find_children("*", "Control", true, false):
		var c := node as Control
		if not Rect2(0, 0, 480, 270).encloses(c.get_global_rect()):
			off.append("%s %s" % [c.get_class(), c.get_global_rect()])
	check(off, [] as Array[String], "confirm dialog fits 480x270")
	press("ui_right")
	check(vp.gui_get_focus_owner() == menu.confirm_button, true, "focus moves to confirm")
	press("ui_right")
	check(vp.gui_get_focus_owner() == menu.cancel_button, true, "focus stays in dialog")
	press("ui_cancel")
	check(menu.confirm_layer.visible, false, "cancel closes dialog")
	check(vp.gui_get_focus_owner() == entry, true, "focus returns to delete entry")
	check(FileAccess.file_exists(path), true, "cancel keeps save file")

	entry.pressed.emit()
	menu.confirm_button.pressed.emit()
	check(menu.confirm_layer.visible, false, "confirm closes dialog")
	for suffix: String in ["", ".bak", ".tmp"]:
		check(FileAccess.file_exists(path + suffix), false, "save file removed " + suffix)
	check(s.unlocked_chapters.is_empty() and s.chapter_stars.is_empty(), true, "progress reset")
	check(s.demo_mode, false, "delete leaves demo mode")
	check(entry.disabled, true, "delete entry disabled without a save")
	check(vp.gui_get_focus_owner() == menu.buttons.get_child(0), true, "focus returns to start")
	s.load_game()
	check(s.has_save(), false, "nothing restored on reload")
	menu.free()

	var timeline := (load(s.TIMELINE_SCENE) as PackedScene).instantiate() as Timeline
	vp.add_child(timeline)
	await runner.process_frame
	var open: Array[int] = []
	for i in timeline.entries.size():
		if timeline.is_open(i):
			open.append(i)
	check(open, [0] as Array[int], "timeline back to first chapter")
	check(timeline.selected, 0, "timeline selection reset")
	timeline.free()

	var codex := (load(s.CODEX_SCENE) as PackedScene).instantiate() as Codex
	vp.add_child(codex)
	await runner.process_frame
	check(codex.cards.is_empty(), true, "codex emptied")
	codex.free()
	viewport = null
	vp.free()
	return true


func test_menus() -> bool:
	var vp := SubViewport.new()
	vp.size = Vector2i(480, 270)
	runner.root.add_child(vp)
	for path: String in [state().MENU_SCENE, state().TIMELINE_SCENE, state().CODEX_SCENE]:
		var ui := (load(path) as PackedScene).instantiate() as Control
		vp.add_child(ui)
		await runner.process_frame
		await runner.process_frame
		var off: Array[String] = []
		for node in ui.find_children("*", "Control", true, false):
			var c := node as Control
			if c.is_visible_in_tree() and not Rect2(0, 0, 480, 270).encloses(c.get_global_rect()):
				off.append("%s %s" % [c.get_class(), c.get_global_rect()])
		check(off, [] as Array[String], path.get_file() + " fits 480x270")
		ui.free()
	vp.free()
	return true
