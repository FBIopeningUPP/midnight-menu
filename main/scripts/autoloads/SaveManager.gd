extends Node

const SAVE_PATH := "user://midnight_menu_save.json"
const BACKUP_PATH := "user://midnight_menu_save.json.bak"
const SAVE_VERSION := 3
const STAFF_ROLES := ["waiter", "chef"]

signal game_saved
signal game_loaded

var pending_build: Array = []
var pending_staff: Array = []


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(BACKUP_PATH)


func save_game() -> bool:
	var build_data: Array = BuildManager.instance.get_save_data() if BuildManager.instance else []
	var data := build_save_dict(build_data)
	_backup_existing_save()

	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: couldn't open save file for writing")
		return false
	file.store_string(JSON.stringify(data, "\t"))
	game_saved.emit()
	return true


func load_game() -> bool:
	var data := _read_json_dict(SAVE_PATH)
	if not _looks_like_save(data):
		data = _read_json_dict(BACKUP_PATH)
		if not _looks_like_save(data):
			return false

	apply_save_dict(validate(data))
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
			"hour": GameClock.hour,
			"minute": GameClock.minute,
			"phase": int(GameClock.phase),
			"restaurant_stage": Rating.restaurant_stage,
			"weather": Economy.weather,
			"prices": Economy.current_prices.duplicate(true),
			"build": build_data.duplicate(true),
			"staff": _collect_staff_data(),
		},
	}


func apply_save_dict(data: Dictionary) -> void:
	var player_data: Dictionary = data["player"]
	var world_data: Dictionary = data["world"]

	Economy.money = int(player_data["money"])
	Rating.stars = float(player_data["stars"])
	Rating.reputation = int(player_data["reputation"])
	Inventory.stock = _restore_stock(player_data["stock"])
	Inventory.reserved.clear()
	OrderBus.reset_daily_stats()

	Journal.entries.assign(player_data["journal"])
	Journal.mystery_solved = bool(player_data["mystery_solved"])

	GameClock.restore_state(
		int(world_data["day"]),
		int(world_data["hour"]),
		int(world_data["minute"]),
		int(world_data["phase"])
	)
	Rating.restaurant_stage = int(world_data["restaurant_stage"])
	Economy.weather = str(world_data["weather"])
	Economy.current_prices = world_data["prices"].duplicate(true)

	pending_build = world_data["build"]
	pending_staff = world_data["staff"]
	if BuildManager.instance:
		BuildManager.instance.load_save_data(pending_build)
		pending_build = []


func validate(data: Dictionary) -> Dictionary:
	var migrated := _migrate(data)
	return {
		"version": SAVE_VERSION,
		"player": _validate_player(migrated.get("player", {})),
		"world": _validate_world(migrated.get("world", {})),
	}


func _migrate(data: Dictionary) -> Dictionary:
	# Version 1 stored money, day and progression fields at the top level.
	var version := maxi(1, _to_int(data.get("version"), 1))
	if version >= SAVE_VERSION:
		return data

	var migrated := data.duplicate(true)
	if not migrated.has("player"):
		migrated["player"] = {
			"money": data.get("money", 250),
			"stars": data.get("stars", 2.5),
			"reputation": data.get("reputation", 0),
			"stock": data.get("stock", data.get("inventory", {})),
			"journal": data.get("journal", []),
			"mystery_solved": data.get("mystery_solved", false),
		}
	if not migrated.has("world"):
		migrated["world"] = {
			"day": data.get("day", 1),
			"restaurant_stage": data.get("restaurant_stage", 1),
			"weather": data.get("weather", "clear"),
			"prices": data.get("prices", {}),
			"build": data.get("build", data.get("build_data", [])),
			"staff": data.get("staff", []),
		}
	migrated["version"] = SAVE_VERSION
	return migrated


func _validate_player(raw: Variant) -> Dictionary:
	var player_data: Dictionary = raw if raw is Dictionary else {}
	return {
		"money": maxi(0, _to_int(player_data.get("money"), 250)),
		"stars": clampf(_to_float(player_data.get("stars"), 2.5), 1.0, 5.0),
		"reputation": maxi(0, _to_int(player_data.get("reputation"), 0)),
		"stock": _restore_stock(player_data.get("stock", {})),
		"journal": _sanitize_journal(player_data.get("journal", [])),
		"mystery_solved": _to_bool(player_data.get("mystery_solved"), false),
	}


func _validate_world(raw: Variant) -> Dictionary:
	var world_data: Dictionary = raw if raw is Dictionary else {}
	var weather_val := str(world_data.get("weather", "clear"))
	var staff_raw: Variant = world_data.get("staff", [])
	var staff: Array = []
	if staff_raw is Array:
		for role in staff_raw:
			var role_name := str(role)
			if role_name in STAFF_ROLES and not staff.has(role_name):
				staff.append(role_name)

	return {
		"day": maxi(1, _to_int(world_data.get("day"), 1)),
		"hour": clampi(_to_int(world_data.get("hour"), GameClock.PREP_START_HOUR), 0, 23),
		"minute": clampi(_to_int(world_data.get("minute"), 0), 0, 59),
		"phase": clampi(_to_int(world_data.get("phase"), 0), 0, 2),
		"restaurant_stage": clampi(_to_int(world_data.get("restaurant_stage"), 1), 1, 5),
		"weather": weather_val if weather_val in Economy.WEATHERS else "clear",
		"prices": _restore_prices(world_data.get("prices", {})),
		"build": _sanitize_build(world_data.get("build", [])),
		"staff": staff,
	}


func _restore_prices(raw: Variant) -> Dictionary:
	var prices := {}
	var source: Dictionary = raw if raw is Dictionary else {}
	for id in Economy.BASE_PRICES:
		var base := int(Economy.BASE_PRICES[id])
		prices[id] = clampi(_to_int(source.get(id), base), 1, base * 2)
	return prices


func _sanitize_build(raw: Variant) -> Array:
	var result: Array = []
	if not raw is Array:
		return result
	for item in raw:
		if not item is Dictionary:
			continue
		var id := str(item.get("id", ""))
		if id.is_empty():
			continue
		result.append({
			"id": id,
			"x": _to_int(item.get("x"), 0),
			"y": _to_int(item.get("y"), 0),
			"flip_h": _to_bool(item.get("flip_h"), false),
		})
	return result


func _sanitize_journal(raw: Variant) -> Array:
	var result: Array = []
	if not raw is Array:
		return result
	var seen: Dictionary = {}
	for item in raw:
		if not item is Dictionary:
			continue
		var id := str(item.get("id", ""))
		if id.is_empty() or seen.has(id):
			continue
		seen[id] = true
		result.append({
			"id": id,
			"title": str(item.get("title", "")),
			"text": str(item.get("text", "")),
			"day": maxi(1, _to_int(item.get("day"), 1)),
		})
	return result


func _backup_existing_save() -> void:
	# Keep the last known-good backup if the current file is already corrupt.
	if not FileAccess.file_exists(SAVE_PATH):
		return
	if not _looks_like_save(_read_json_dict(SAVE_PATH)):
		return
	var src := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var dst := FileAccess.open(BACKUP_PATH, FileAccess.WRITE)
	if src != null and dst != null:
		dst.store_string(src.get_as_text())


func _looks_like_save(data: Dictionary) -> bool:
	if data.is_empty():
		return false
	return data.has("player") or data.has("world") or data.has("money") or data.has("day")


func _read_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parser := JSON.new()
	if parser.parse(file.get_as_text()) != OK:
		return {}
	var parsed = parser.data
	return parsed if parsed is Dictionary else {}


func _to_int(value: Variant, fallback: int) -> int:
	if value is int:
		return value
	if value is float:
		if is_nan(value) or is_inf(value):
			return fallback
		return int(value)
	if value is String:
		var text: String = value.strip_edges()
		if text.is_valid_int():
			return int(text)
		if text.is_valid_float():
			return int(float(text))
	return fallback


func _to_float(value: Variant, fallback: float) -> float:
	if value is int or value is float:
		var result := float(value)
		return fallback if is_nan(result) or is_inf(result) else result
	if value is String:
		var text: String = value.strip_edges()
		if text.is_valid_float():
			return float(text)
	return fallback


func _to_bool(value: Variant, fallback: bool) -> bool:
	if value is bool:
		return value
	if value is int or value is float:
		return value != 0
	if value is String:
		var text: String = value.strip_edges().to_lower()
		if text in ["true", "1", "yes"]:
			return true
		if text in ["false", "0", "no"]:
			return false
	return fallback


func _restore_stock(raw: Variant) -> Dictionary:
	var restored := {}
	if typeof(raw) != TYPE_DICTIONARY:
		return restored
	for id in raw.keys():
		var item: Variant = raw[id]
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var amount := maxi(0, _to_int(item.get("amount"), 0))
		if amount == 0:
			continue
		restored[str(id)] = {
			"amount": amount,
			"freshness": clampf(_to_float(item.get("freshness"), 1.0), 0.0, 1.0),
			"spoil_rate": clampf(_to_float(item.get("spoil_rate"), 0.2), 0.01, 1.0),
		}
	return restored


func _collect_staff_data() -> Array:
	var staff_data: Array = []
	for staff in get_tree().get_nodes_in_group("staff"):
		if "role" in staff:
			var role_name := str(staff.role)
			if role_name in STAFF_ROLES and not staff_data.has(role_name):
				staff_data.append(role_name)
	return staff_data
