extends Node

signal entry_added(entry: Dictionary)

var entries: Array[Dictionary] = []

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
	return true

func has_entry(id: String) -> bool:
	for e in entries:
		if e["id"] == id:
			return true
	return false

func clear_all() -> void:
	entries.clear()
