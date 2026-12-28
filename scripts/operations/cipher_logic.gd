class_name CipherLogic
extends OperationLogic
## Turns code groups into characters with a paged codebook and a game rule.

const MODES: Array[String] = ["lookup", "page", "shift", "reverse", "grid", "encode", "keyed"]

var mode: String = "lookup"
var codebook: Dictionary = {}
var pages: Array[Dictionary] = []
var page: int = 0
var groups: Array[String] = []
var shift: int = 0
var key: Array[int] = []
var clue: String = ""
var slots: Array[String] = []
var selected: int = 0
var hints_used: int = 0
var _history: Array[Dictionary] = []


func _init(data: Dictionary = {}) -> void:
	super(data)
	mode = str(config.get("mode", "shift" if int(config.get("shift", 0)) != 0 else "lookup"))
	shift = int(config.get("shift", 0))
	clue = str(config.get("clue", ""))
	for k: Variant in config.get("key", []):
		key.append(int(k))
	if config.has("pages"):
		for p: Dictionary in config.pages:
			pages.append(p)
			codebook.merge(p.get("entries", {}))
	else:
		codebook = config.get("codebook", {})
		var codes: Array = codebook.keys()
		codes.sort()
		var size := int(config.get("page_size", 8))
		for start in range(0, codes.size(), size):
			var entries := {}
			for code: String in codes.slice(start, start + size):
				entries[code] = codebook[code]
			pages.append({"title": "第%d页" % (pages.size() + 1), "entries": entries})
	for group: Variant in config.get("groups", []):
		groups.append(str(group))
		slots.append("")
	message = "翻阅密本，为每个字找出电码" if mode == "encode" else "翻阅密本，为每组电码填入汉字"


func shift_for(i: int) -> int:
	if mode == "keyed" and not key.is_empty():
		return key[i % key.size()]
	return shift


func lookup_code(group: String, i: int = 0) -> String:
	match mode:
		"reverse":
			return group.reverse()
		"encode":
			return str(codebook.find_key(group)) if codebook.find_key(group) != null else ""
		"grid":
			# "PRC": page, row and column. Each page moves its rows down by its own offset.
			if group.length() != 3:
				return ""
			var p := int(group[0]) - 1
			if p < 0 or p >= pages.size():
				return ""
			var rows := int(pages[p].get("rows", 3))
			var row := posmod(int(group[1]) - 1 - int(pages[p].get("offset", 0)), rows) + 1
			return "%s%d%s" % [group[0], row, group[2]]
	var s := shift_for(i)
	var out := ""
	for ch in group:
		out += str(posmod(int(ch) - s, 10))
	return out


func answer_for(i: int) -> String:
	var code := lookup_code(groups[i], i)
	if not codebook.has(code):
		return ""
	return code if mode == "encode" else str(codebook[code])


## The value an entry of the codebook writes into a slot.
func entry_value(code: String) -> String:
	return code if mode == "encode" else str(codebook.get(code, ""))


func page_of(code: String) -> int:
	for p in pages.size():
		if (pages[p].entries as Dictionary).has(code):
			return p
	return 0


func turn_page(step: int) -> void:
	if pages.is_empty():
		return
	page = posmod(page + step, pages.size())
	changed.emit()


func select(i: int) -> void:
	if not is_playing() or slots.is_empty():
		return
	selected = clampi(i, 0, slots.size() - 1)
	changed.emit()


func place(character: String) -> void:
	if not is_playing() or slots.is_empty():
		return
	_snapshot()
	slots[selected] = character
	_advance_selection()
	message = "已填入“%s”" % character
	changed.emit()


func undo() -> bool:
	if not is_playing() or _history.is_empty():
		return false
	var snap: Dictionary = _history.pop_back()
	slots.assign(snap.slots)
	selected = snap.selected
	message = "已撤销"
	changed.emit()
	return true


func can_undo() -> bool:
	return not _history.is_empty()


func hint() -> void:
	if not is_playing():
		return
	for offset in slots.size():
		var i := (selected + offset) % slots.size()
		if slots[i] != answer_for(i):
			_snapshot()
			slots[i] = answer_for(i)
			hints_used += 1
			selected = i
			var code := lookup_code(groups[i], i)
			page = page_of(code)
			_advance_selection()
			message = "提示：%s 对应密本 %s" % [groups[i], code]
			changed.emit()
			return
	message = "电文已经正确，可以提交"
	changed.emit()


func is_filled() -> bool:
	return not slots.has("")


func submit() -> void:
	if not is_playing():
		return
	if not is_filled():
		message = "还有空格没有填写"
		changed.emit()
		return
	var wrong := 0
	for i in slots.size():
		if slots[i] != answer_for(i):
			wrong += 1
	if wrong == 0:
		if mode == "encode":
			_succeed("编出电码：%s" % " ".join(slots))
		else:
			_succeed("译出电文：%s" % "".join(slots))
	else:
		_mistake("有 %d 处不对，请核对密本" % wrong, "多次译错，电文作废")


func _snapshot() -> void:
	_history.append({"slots": slots.duplicate(), "selected": selected})


func _advance_selection() -> void:
	for offset in range(1, slots.size() + 1):
		var i := (selected + offset) % slots.size()
		if slots[i].is_empty():
			selected = i
			return
