extends Node

const SAVE_PATH := "user://midnight_menu_save.json"
const SAVE_VERSION := 1

signal game_saved
signal game_loaded

func save_game() -> void:
	var data := {
		"version": SAVE_VERSION,
		"day": GameClock.day,
		"money": Economy.money,
		"stars": Rating.stars,
		"reputation": Rating.reputation,
		"stock": Inventory.stock
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: couldnt open save file for writing")
		return
	file.store_string(JSON.stringify(data, "\t"))
	game_saved.emit()

func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = _migrate(parsed)
	GameClock.day = int(data.get("day", 1))
	Economy.money = int(data.get("money", 250))
	Rating.stars = float(data.get("stars", 2.5))
	Rating.reputation = int(data.get("reputation", 0))
	Inventory.stock = _restore_stock(data.get("stock", {}))
	
	game_loaded.emit()
	return true

func _restore_stock(raw: Variant) -> Dictionary:
	var restored := {}
	if typeof(raw) != TYPE_DICTIONARY:
		return restored
	for id in raw.keys():
		var item: Variant = raw[id]
		if typeof(item) != TYPE_DICTIONARY:
			continue
		restored[id] = {
			"amount": int(item.get("amount", 0)),
			"freshness": float(item.get("freshness", 1)),
			"spoil_rate": float(item.get("spoil_rate", 0.2)),
		}
	return restored


func _migrate(data: Dictionary) -> Dictionary:
	var ver: int = data.get("version", 1)
	if ver < SAVE_VERSION:
		data["version"] = SAVE_VERSION
	return data
