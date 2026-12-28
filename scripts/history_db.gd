class_name HistoryDb
extends RefCounted
## Read-only access to the history cards shipped with the game.

const PATH := "res://data/history/cards.json"

static var _cards: Dictionary = {}
static var _chapters: Dictionary = {}
static var _sources: Dictionary = {}


static func _ensure() -> void:
	if not _cards.is_empty():
		return
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	for card: Dictionary in data.cards:
		_cards[card.id] = card
	for chapter: Dictionary in data.chapters:
		_chapters[chapter.id] = chapter
	for source: Dictionary in data.sources:
		_sources[source.id] = source


static func card(id: String) -> Dictionary:
	_ensure()
	return _cards.get(id, {})


static func chapter(id: String) -> Dictionary:
	_ensure()
	return _chapters.get(id, {})


static func chapter_cards(id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for card_id: String in chapter(id).get("cards", []):
		out.append(card(card_id))
	return out


static func source(id: String) -> Dictionary:
	_ensure()
	return _sources.get(id, {})


static func source_line(entry: Dictionary) -> String:
	var names: PackedStringArray = []
	for id: String in entry.get("sources", []):
		var publisher := str(source(id).get("publisher", ""))
		if not publisher.is_empty() and not names.has(publisher):
			names.append(publisher)
		if names.size() >= 3:
			break
	return "来源：" + "、".join(names)
