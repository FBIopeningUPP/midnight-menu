extends Node

signal entry_added(entry: Dictionary)
signal mystery_unlocked

var entries: Array[Dictionary] = []
const KEY_CLUES := ["old_bill", "mina", "juno"]
var mystery_solved: bool = false

func add_entry(id: String, title: String, text: String) -> bool:
	for e in entries:
		if e["id"] == id:
			return false
	var entry := {
		"id": id,
		"title": title,
		"text": text,
		"day": GameClock.day,
	}
	entries.append(entry)
	entry_added.emit(entry)
	if not mystery_solved and _all_key_clues_found():
		mystery_solved = true
		mystery_unlocked.emit()
	return true

func has_entry(id: String) -> bool:
	for e in entries:
		if e["id"] == id:
			return true
	return false

func clear_all() -> void:
	entries.clear()
	mystery_solved = false

func _all_key_clues_found() -> bool:
	for clue_id in KEY_CLUES:
		if not has_entry(clue_id):
			return false
	return true
