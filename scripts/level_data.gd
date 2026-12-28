class_name LevelData
extends RefCounted
## Loads and validates level JSON.


static func load_level(path: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		push_error("Cannot read level %s" % path)
		return {}
	return json.data


static func validate(level: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	var steps: Variant = level.get("steps", [])
	if not steps is Array or steps.is_empty():
		errors.append("level has no steps")
		return errors
	for i in steps.size():
		var step: Variant = steps[i]
		if not step is Dictionary:
			errors.append("step %d is not an object" % i)
			continue
		var stage := str(step.get("stage", "main"))
		if stage != "main" and not level.get("stages", {}).has(stage):
			errors.append("step %d: unknown stage %s" % [i, stage])
		match str(step.get("type", "")):
			"tuning":
				_check_tuning(step, i, errors)
			"morse":
				_check_morse(resolve_step(level, step), i, errors)
			"cipher":
				_check_cipher(step, i, errors)
			"map":
				_check_map(step, i, errors)
			"choice":
				_check_choice(step, i, errors)
			"relay":
				if int(step.get("legs", 4)) <= 0:
					errors.append("step %d: relay has no legs" % i)
			"power":
				if float(step.get("duration", 12.0)) <= 0.0:
					errors.append("step %d: power duration invalid" % i)
			"dialogue":
				_check_dialogue(level, step, i, errors)
			_:
				errors.append("step %d has unknown type" % i)
	return errors


static func resolve_step(level: Dictionary, step: Dictionary) -> Dictionary:
	var out := step.duplicate(true)
	if out.get("type") == "morse":
		for key: String in ["code_table", "key_frames", "tone"]:
			if not out.has(key) and level.has(key):
				out[key] = level[key]
	if out.get("type") == "tuning" and not out.has("noise") and level.has("noise"):
		out["noise"] = level.noise
	return out


## Loosens the checks of an operation for the classroom demo mode.
static func relax(step: Dictionary) -> Dictionary:
	var out := step.duplicate(true)
	out["max_mistakes"] = int(out.get("max_mistakes", 3)) + 3
	match str(out.get("type", "")):
		"tuning":
			out["lock_width"] = float(out.get("lock_width", 6.0)) * 2.0
			out["time_limit"] = 0.0
			out["drift"] = float(out.get("drift", 0.0)) * 0.5
		"morse":
			var dot := float(out.get("dot_time", 0.15))
			var dash := float(out.get("dash_time", dot * 3.0))
			out["tolerance"] = maxf(float(out.get("tolerance", 0.15)), dash - (dot + dash) / 2.0 + 0.15)
			out["receive_unit"] = maxf(float(out.get("receive_unit", 0.25)), 0.25) * 1.3
			out["trace_hold"] = -1.0
			out["replays"] = -1
			out["receive_burst"] = 1
			out["check_whole"] = false
			out["exposure_rate"] = float(out.get("exposure_rate", 0.6)) * 0.5
			out["drain"] = float(out.get("drain", 0.3)) * 0.5
		"power":
			out["low"] = 0.2
			out["high"] = 0.8
			out["grace"] = 3.0
			out["wobble"] = 1.0
			out["duration"] = float(out.get("duration", 12.0)) * 0.5
	return out


static func _check_choice(step: Dictionary, i: int, errors: Array[String]) -> void:
	var rounds: Array = step.get("rounds", [])
	if rounds.is_empty():
		errors.append("step %d: choice has no rounds" % i)
	for r: Dictionary in rounds:
		var ids: Array[String] = []
		for o: Dictionary in r.get("options", []):
			ids.append(str(o.get("id", "")))
			if o.has("icon") and not ResourceLoader.exists(str(o.icon)):
				errors.append("step %d: choice icon missing" % i)
		var answers: Array = r.get("answers", [])
		if answers.is_empty():
			errors.append("step %d: choice round has no answer" % i)
		for a: Variant in answers:
			if not ids.has(str(a)):
				errors.append("step %d: choice answer %s unknown" % [i, a])


static func _check_map(step: Dictionary, i: int, errors: Array[String]) -> void:
	var logic := MapLogic.new(step)
	if not ResourceLoader.exists(str(step.get("image", ""))):
		errors.append("step %d: map image missing" % i)
	if logic.targets.is_empty():
		errors.append("step %d: map has no targets" % i)
	for t in logic.targets:
		if logic.place(str(t.get("place", ""))).is_empty():
			errors.append("step %d: map target %s unknown" % [i, t.get("place", "")])


static func _check_dialogue(level: Dictionary, step: Dictionary, i: int, errors: Array[String]) -> void:
	var path := str(level.get("dialogue", ""))
	if not FileAccess.file_exists(path):
		errors.append("step %d: dialogue file missing" % i)
		return
	var data := load_level(path)
	var scene := str(step.get("scene", ""))
	var lines: Array = data.get("scenes", {}).get(scene, [])
	if lines.is_empty():
		errors.append("step %d: dialogue scene %s missing" % [i, scene])
	for line: Dictionary in lines:
		if not data.get("speakers", {}).has(line.get("speaker", "")):
			errors.append("dialogue %s: unknown speaker %s" % [scene, line.get("speaker", "")])
		if str(line.get("text", "")).is_empty():
			errors.append("dialogue %s: empty line" % scene)
		if line.has("card") and HistoryDb.card(str(line.card)).is_empty():
			errors.append("dialogue %s: unknown card %s" % [scene, line.card])


static func _check_tuning(step: Dictionary, i: int, errors: Array[String]) -> void:
	var target := float(step.get("target", -1.0))
	if target < 0.0 or target > TuningLogic.DIAL_MAX:
		errors.append("step %d: tuning target out of range" % i)
	if str(step.get("callsign", "")).is_empty():
		errors.append("step %d: tuning callsign missing" % i)
	var width := float(step.get("lock_width", 6.0))
	for decoy: Dictionary in step.get("decoys", []):
		if absf(float(decoy.get("frequency", 0.0)) - target) <= width:
			errors.append("step %d: decoy overlaps target" % i)


static func _check_morse(step: Dictionary, i: int, errors: Array[String]) -> void:
	var table: Dictionary = step.get("code_table", {})
	var groups: Array = []
	groups.append_array(step.get("receive", []))
	groups.append_array(step.get("send", []))
	if groups.is_empty():
		errors.append("step %d: morse has no groups" % i)
	for group: Variant in groups:
		for digit in str(group):
			var code := str(table.get(digit, ""))
			if code.is_empty() or code.replace(".", "").replace("-", "") != "":
				errors.append("step %d: invalid morse code for %s" % [i, digit])
	var dot := float(step.get("dot_time", 0.15))
	var dash := float(step.get("dash_time", dot * 3.0))
	var tol := float(step.get("tolerance", 0.15))
	if dash <= dot or dash - tol > (dot + dash) / 2.0 + 0.0001:
		errors.append("step %d: morse timing leaves a gap between dot and dash" % i)


static func _check_cipher(step: Dictionary, i: int, errors: Array[String]) -> void:
	var logic := CipherLogic.new(step)
	if not CipherLogic.MODES.has(logic.mode):
		errors.append("step %d: unknown cipher mode %s" % [i, logic.mode])
	if logic.groups.is_empty():
		errors.append("step %d: cipher has no groups" % i)
	if logic.mode == "keyed" and logic.key.is_empty():
		errors.append("step %d: keyed cipher has no key" % i)
	var seen := {}
	for code: String in logic.codebook:
		var ch := str(logic.codebook[code])
		if seen.has(ch):
			errors.append("step %d: cipher repeats %s" % [i, ch])
		seen[ch] = true
	for g in logic.groups.size():
		var ok := logic.mode == "encode" or logic.groups[g].is_valid_int()
		if not ok or logic.answer_for(g).is_empty():
			errors.append("step %d: cipher group %s has no answer" % [i, logic.groups[g]])
