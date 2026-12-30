extends Node

const SAVE_PATH := "user://midnight_menu_save.json"
const BACKUP_PATH := "user://midnight_menu_save.json.bak"
const SAVE_VERSION := 2

signal game_saved
signal game_loaded
signal recovered_from_backup

var pending_build: Array = []
var pending_staff: Array = []

func save_game() -> void:
	var build_data: Array = []
	var bm := _get_build_manager()
	if bm:
		build_data = bm.get_save_data()
	
	var data := build_save_dict(build_data)
	_backup_existing_save()
	
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: couldnt open save file for writing")
		return
	file.store_string(JSON.stringify(data, "\t"))
	game_saved.emit()

func load_game() -> bool:
	var data := _read_json_dict(SAVE_PATH)
	if data.is_empty():
		data = _read_json_dict(BACKUP_PATH)
		if data.is_empty():
			return false
		recovered_from_backup.emit()
	
	data = migrate(data)
	data = validate(data)
	apply_save_dict(data)
	game_loaded.emit()
	return true

func build_save_dict(build_data: Array) -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"player": {
			"money": Economy.money,
			"stars": Rating.stars,
			"reputation": Rating.reputation,
			"stock": Inventory.stock.duplicate(true),
			"journal": Journal.entries.duplicate(true),
			"mystery_solved": Journal.mystery_solved,
		},
		"world": {
			"day": GameClock.day,
			"restaurant_stage": Rating.restaurant_stage,
			"weather": Economy.weather,
			"prices": Economy.current_prices.duplicate(true),
			"build": build_data.duplicate(true),
			"staff": _collect_staff_data(),
		},
	}

func apply_save_dict(data: Dictionary) -> void:
	var p: Dictionary = data["player"]
	var w: Dictionary = data["world"]
	
	Economy.money = int(p["money"])
	Rating.stars = float(p["stars"])
	Rating.reputation = int(p["reputation"])
	Inventory.stock = _restore_stock(p["stock"])
	Inventory.reserved.clear()
	
	Journal.entries.assign(p["journal"])
	Journal.mystery_solved = bool(p["mystery_solved"])
	
	GameClock.day = int(w["day"])
	Rating.restaurant_stage = int(w["restaurant_stage"])
	Economy.weather = str(w["weather"])
	Economy.current_prices = w["prices"].duplicate(true)
	
	pending_build = w["build"]
	pending_staff = w.get("staff", [])
	var bm := _get_build_manager()
	if bm:
		bm.load_save_data(pending_build)
		pending_build = []

func migrate(raw: Dictionary) -> Dictionary:
	var ver := int(raw.get("version", 1))
	if ver >= 2 or raw.has("player"):
		return raw
	if ver == 1:
		return {
			"version": 2,
			"player": {
				"money": raw.get("money", 250),
				"stars": raw.get("stars", 2.5),
				"reputation": raw.get("reputation", 0),
				"stock": raw.get("stock", {}),
				"journal": raw.get("journal", []),
				"mystery_solved": raw.get("mystery_solved", false),
			},
			"world": {
				"day": raw.get("day", 1),
				"restaurant_stage": raw.get("restaurant_stage", 1),
				"weather": "clear",
				"prices": Economy.BASE_PRICES.duplicate(),
				"build": raw.get("build", []),
			},
		}
	return raw
func validate(data: Dictionary) -> Dictionary:
	var p: Dictionary = data.get("player", {}) if typeof(data.get("player")) == TYPE_DICTIONARY else {}
	var w: Dictionary = data.get("world", {}) if typeof(data.get("world")) == TYPE_DICTIONARY else {}
	p["money"] = maxi(0, int(p.get("money", 250)))
	p["stars"] = clampf(float(p.get("stars", 2.5)), 1.0, 5.0)
	p["reputation"] = maxi(0, int(p.get("reputation", 0)))
	p["stock"] = _restore_stock(p.get("stock", {}))
	p["journal"] = p.get("journal", []) if typeof(p.get("journal")) == TYPE_ARRAY else []
	p["mystery_solved"] = bool(p.get("mystery_solved", false))
	w["day"] = maxi(1, int(w.get("day", 1)))
	w["restaurant_stage"] = clampi(int(w.get("restaurant_stage", 1)), 1, 5)
	var weather_val := str(w.get("weather", "clear"))
	w["weather"] = weather_val if weather_val in Economy.WEATHERS else "clear"
	w["prices"] = w.get("prices", Economy.BASE_PRICES.duplicate()) if typeof(w.get("prices")) == TYPE_DICTIONARY else Economy.BASE_PRICES.duplicate()
	w["build"] = w.get("build", []) if typeof(w.get("build")) == TYPE_ARRAY else []
	return {
		"version": SAVE_VERSION,
		"player": p,
		"world": w,
	}

func _backup_existing_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var src := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if src == null:
		return
	var dst := FileAccess.open(BACKUP_PATH, FileAccess.WRITE)
	if dst == null:
		return
	dst.store_string(src.get_as_text())

func _read_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed

func _restore_stock(raw: Variant) -> Dictionary:
	var restored := {}
	if typeof(raw) != TYPE_DICTIONARY:
		return restored
	for id in raw.keys():
		var item: Variant = raw[id]
		if typeof(item) != TYPE_DICTIONARY:
			continue
		restored[id] = {
			"amount": maxi(0, int(item.get("amount", 0))),
			"freshness": clampf(float(item.get("freshness", 1)), 0, 1),
			"spoil_rate": clampf(float(item.get("spoil_rate", 0.2)), 0.01, 1),
		}
	return restored

func _collect_staff_data() -> Array:
	var staff_data: Array = []
	var scene := get_tree().current_scene
	if scene != null:
		for child in scene.get_children():
			if child.name.begins_with("Waiter"):
				staff_data.append("waiter")
			elif child.name.begins_with("Chef"):
				staff_data.append("chef")
	return staff_data

func _get_build_manager() -> BuildManager:
	return BuildManager.instance
