class_name MorseLogic
extends OperationLogic
## Receives and sends digit groups as dots and dashes.

enum Phase { RECEIVE, SEND }

var code_table: Dictionary = {}
var receive_groups: Array[String] = []
var send_groups: Array[String] = []
var dot_time: float = 0.15
var dash_time: float = 0.45
var tolerance: float = 0.15
var receive_unit: float = 0.25
## Seconds the waveform lingers after playback; negative keeps it, zero hides it.
var trace_hold: float = -1.0
## Manual replays allowed per burst; negative is unlimited.
var replays: int = -1
var receive_burst: int = 1
var check_whole: bool = false
var replays_left: int = 0
var after_time: float = 0.0

var phase: Phase = Phase.RECEIVE
var queue: Array[Dictionary] = []
var index: int = 0
var entered: String = ""
var playback_time: float = 0.0
var holding: bool = false
var hold_time: float = 0.0
var last_hold: float = 0.0
var stealth: bool = false
var exposure: float = 0.0
var exposure_rate: float = 0.6
var cool_rate: float = 0.35
var use_battery: bool = false
var battery: float = 1.0
var drain: float = 0.3


func _init(data: Dictionary = {}) -> void:
	super(data)
	code_table = config.get("code_table", {})
	dot_time = float(config.get("dot_time", 0.15))
	dash_time = float(config.get("dash_time", dot_time * 3.0))
	tolerance = float(config.get("tolerance", 0.15))
	receive_unit = float(config.get("receive_unit", 0.25))
	trace_hold = float(config.get("trace_hold", -1.0))
	replays = int(config.get("replays", -1))
	receive_burst = maxi(1, int(config.get("receive_burst", 1)))
	check_whole = bool(config.get("check_whole", false))
	stealth = bool(config.get("stealth", false))
	exposure_rate = float(config.get("exposure_rate", 0.6))
	cool_rate = float(config.get("cool_rate", 0.35))
	use_battery = bool(config.get("battery", false))
	drain = float(config.get("drain", 0.3))
	for group: Variant in config.get("receive", []):
		receive_groups.append(str(group))
	for group: Variant in config.get("send", []):
		send_groups.append(str(group))
	_enqueue(receive_groups, Phase.RECEIVE)
	_enqueue(send_groups, Phase.SEND)
	if queue.is_empty():
		message = "没有电码数据"
		return
	_start_current()


func _enqueue(groups: Array[String], which: Phase) -> void:
	if which == Phase.RECEIVE and receive_burst > 1:
		var all := "".join(groups)
		for i in range(0, all.length(), receive_burst):
			queue.append({"digit": all.substr(i, receive_burst), "group": floori(float(i) / receive_burst), "phase": which})
		return
	for g in groups.size():
		for digit in groups[g]:
			queue.append({"digit": digit, "group": g, "phase": which})


func _start_current() -> void:
	phase = queue[index].phase
	entered = ""
	playback_time = 0.0
	after_time = 0.0
	replays_left = replays
	holding = false
	hold_time = 0.0


func current_digit() -> String:
	return str(queue[index].digit) if index < queue.size() else ""


func expected() -> String:
	var out := ""
	for digit in current_digit():
		out += str(code_table.get(digit, ""))
	return out


func phase_progress() -> Vector2i:
	var total := 0
	var done := 0
	for i in queue.size():
		if queue[i].phase == phase:
			var n := str(queue[i].digit).length()
			total += n
			if i < index:
				done += n
	return Vector2i(done, total)


func playback_segments() -> Array[Vector2]:
	var segments: Array[Vector2] = []
	var t := receive_unit * 2.0
	for digit in current_digit():
		for symbol in str(code_table.get(digit, "")):
			var length := receive_unit if symbol == "." else receive_unit * 3.0
			segments.append(Vector2(t, t + length))
			t += length + receive_unit
		t += receive_unit * 2.0
	return segments


func playback_length() -> float:
	var segments := playback_segments()
	return segments[-1].y if not segments.is_empty() else 0.0


## Opacity of the received waveform, fading out once trace_hold runs down.
func trace_alpha() -> float:
	if trace_hold < 0.0:
		return 1.0
	if trace_hold == 0.0:
		return 0.0
	# Stay fully visible for most of the hold, then fade out.
	var fade := minf(0.3, trace_hold)
	return clampf((trace_hold - after_time) / fade, 0.0, 1.0)


func is_playing_back() -> bool:
	return is_playing() and phase == Phase.RECEIVE and playback_time < playback_length()


func signal_on() -> bool:
	if not is_playing():
		return false
	if phase == Phase.SEND:
		return holding
	for segment in playback_segments():
		if playback_time >= segment.x and playback_time < segment.y:
			return true
	return false


func tick(delta: float) -> void:
	if not is_playing():
		return
	if phase == Phase.RECEIVE:
		var length := playback_length()
		var next := playback_time + delta
		playback_time = minf(next, length)
		if next > length:
			after_time += next - length
	elif holding:
		hold_time += delta
	if stealth and phase == Phase.SEND:
		exposure = clampf(exposure + (exposure_rate if holding else -cool_rate) * delta, 0.0, 1.0)
		if exposure >= 1.0:
			cancel_hold()
			entered = ""
			exposure = 0.4
			_mistake("发报太久，差点暴露！停一停再发", "连续发报过久，电台暴露")
	if use_battery and phase == Phase.SEND and holding:
		battery = maxf(0.0, battery - drain * delta)
		if battery <= 0.0:
			cancel_hold()
			entered = ""
			battery = 0.3
			_mistake("电量耗尽！按 C 充电后再发", "电量耗尽，联络中断")


func charge() -> void:
	if not is_playing() or not use_battery or holding:
		return
	battery = minf(1.0, battery + 0.5)
	message = "蓄电池已充电"
	changed.emit()


func can_replay() -> bool:
	return replays < 0 or replays_left > 0


func replay() -> void:
	if not is_playing() or phase != Phase.RECEIVE:
		return
	if not can_replay():
		message = "这一段的重听次数用完了"
		changed.emit()
		return
	if replays >= 0:
		replays_left -= 1
	_restart_playback()
	changed.emit()


func _restart_playback() -> void:
	playback_time = 0.0
	after_time = 0.0


func enter_symbol(symbol: String) -> void:
	if not is_playing() or phase != Phase.RECEIVE:
		return
	_append(symbol)


func key_down() -> void:
	if not is_playing() or phase != Phase.SEND or holding:
		return
	holding = true
	hold_time = 0.0
	changed.emit()


func key_up() -> void:
	if not holding:
		return
	holding = false
	last_hold = hold_time
	if not is_playing():
		return
	var symbol := classify(hold_time)
	if symbol.is_empty():
		entered = ""
		_mistake("按键 %.2f 秒，过长，请重发这一位" % hold_time, "收发错误过多，电报中断")
		return
	_append(symbol)


func cancel_hold() -> void:
	holding = false
	hold_time = 0.0


func classify(duration: float) -> String:
	var midpoint := (dot_time + dash_time) / 2.0
	if duration < midpoint:
		return "."
	if absf(duration - dash_time) <= tolerance + 0.0001:
		return "-"
	return ""


func undo() -> void:
	if not is_playing() or entered.is_empty():
		return
	entered = entered.substr(0, entered.length() - 1)
	changed.emit()


func _append(symbol: String) -> void:
	entered += symbol
	var want := expected()
	var wrong := not want.begins_with(entered)
	if check_whole and phase == Phase.RECEIVE:
		wrong = entered.length() >= want.length() and entered != want
	if wrong:
		entered = ""
		if phase == Phase.RECEIVE:
			_restart_playback()
		_mistake("点划不对，重新来这一位", "收发错误过多，电报中断")
		return
	if entered.length() < want.length():
		changed.emit()
		return
	var digit := current_digit()
	var finished_phase := phase
	index += 1
	if index >= queue.size():
		entered = ""
		holding = false
		_succeed("电报收发完成")
		return
	_start_current()
	if phase != finished_phase:
		message = "收报完成，开始发报"
	else:
		message = "%s %s 正确" % ["收到" if phase == Phase.RECEIVE else "发出", digit]
	changed.emit()
