extends Node

const SAVE_PATH := "user://midnight_menu_save.json"
const SAVE_VERSION := 1
signal game_saved
signal game_loaded
var pending_build: Array = []
func save_game() -> void:
	var build_data: Array = []
	var bm := get_tree().current_scene.get_node_or_null("BuildManager")
	if bm != null:
		build_data = bm.get_save_data()
	var data := {
		"version": SAVE_VERSION,
		"day": GameClock.day,
		"hour": GameClock.hour,
		"minute": GameClock.minute,
		"phase": int(GameClock.phase),
		"money": Economy.money,
		"stars": Rating.stars,
		"reputation": Rating.reputation,
		"restaurant_stage": Rating.restaurant_stage,
		"stock": Inventory.stock,
		"build": build_data,
		"journal": Journal.entries,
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
	GameClock.hour = int(data.get("hour", 8))
	GameClock.minute = int(data.get("minute", 0))
	GameClock.phase = int(data.get("phase", 0)) as GameClock.Phase
	GameClock.time_updated.emit(GameClock.day, GameClock.hour, GameClock.minute)
	Economy.money = int(data.get("money", 250))
	Rating.stars = float(data.get("stars", 2.5))
	Rating.reputation = int(data.get("reputation", 0))
	Rating.restaurant_stage = int(data.get("restaurant_stage", 1))
	Inventory.stock = _restore_stock(data.get("stock", {}))
	Journal.entries.assign(data.get("journal", []))
	
	pending_build = data.get("build", [])
	var bm := get_tree().current_scene.get_node_or_null("BuildManager")
	if bm != null:
		bm.load_save_data(pending_build)
		pending_build = []
	
	game_loaded.emit()
	return true

func _get_build_manager() -> Node:
	var scene := get_tree().current_scene
	if scene == null:
		return null
	return scene.get_node_or_null("BuildManager")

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
