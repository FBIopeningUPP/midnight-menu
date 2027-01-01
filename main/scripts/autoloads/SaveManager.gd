extends Node

const SAVE_PATH := "user://midnight_menu_save.json"
const BACKUP_PATH := "user://midnight_menu_save.json.bak"
const SAVE_VERSION := 2

signal game_saved
signal game_loaded

var pending_build: Array = []
var pending_staff: Array = []


func save_game() -> void:
	var build_data: Array = BuildManager.instance.get_save_data() if BuildManager.instance else []
	var data := build_save_dict(build_data)
	_backup_existing_save()

	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: couldn't open save file for writing")
		return
	file.store_string(JSON.stringify(data, "\t"))
	game_saved.emit()


func load_game() -> bool:
	var data := _read_json_dict(SAVE_PATH)
	if data.is_empty():
		data = _read_json_dict(BACKUP_PATH)
		if data.is_empty():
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

	Journal.entries.assign(player_data["journal"])
	Journal.mystery_solved = bool(player_data["mystery_solved"])

	GameClock.day = int(world_data["day"])
	Rating.restaurant_stage = int(world_data["restaurant_stage"])
	Economy.weather = str(world_data["weather"])
	Economy.current_prices = world_data["prices"].duplicate(true)

	pending_build = world_data["build"]
	pending_staff = world_data.get("staff", [])
	if BuildManager.instance:
		BuildManager.instance.load_save_data(pending_build)
		pending_build = []


func validate(data: Dictionary) -> Dictionary:
	var player_data: Dictionary = data.get("player", {}) if typeof(data.get("player")) == TYPE_DICTIONARY else {}
	var world_data: Dictionary = data.get("world", {}) if typeof(data.get("world")) == TYPE_DICTIONARY else {}

	player_data["money"] = maxi(0, int(player_data.get("money", 250)))
	player_data["stars"] = clampf(float(player_data.get("stars", 2.5)), 1.0, 5.0)
	player_data["reputation"] = maxi(0, int(player_data.get("reputation", 0)))
	player_data["stock"] = _restore_stock(player_data.get("stock", {}))
	player_data["journal"] = player_data.get("journal", []) if typeof(player_data.get("journal")) == TYPE_ARRAY else []
	player_data["mystery_solved"] = bool(player_data.get("mystery_solved", false))

	world_data["day"] = maxi(1, int(world_data.get("day", 1)))
	world_data["restaurant_stage"] = clampi(int(world_data.get("restaurant_stage", 1)), 1, 5)
	var weather_val := str(world_data.get("weather", "clear"))
	world_data["weather"] = weather_val if weather_val in Economy.WEATHERS else "clear"
	world_data["prices"] = world_data.get("prices", Economy.BASE_PRICES.duplicate()) if typeof(world_data.get("prices")) == TYPE_DICTIONARY else Economy.BASE_PRICES.duplicate()
	world_data["build"] = world_data.get("build", []) if typeof(world_data.get("build")) == TYPE_ARRAY else []
	world_data["staff"] = world_data.get("staff", []) if typeof(world_data.get("staff")) == TYPE_ARRAY else []

	return { "version": SAVE_VERSION, "player": player_data, "world": world_data }


func _backup_existing_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var src := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var dst := FileAccess.open(BACKUP_PATH, FileAccess.WRITE)
	if src and dst:
		dst.store_string(src.get_as_text())


func _read_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed = JSON.parse_string(file.get_as_text())
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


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
			"freshness": clampf(float(item.get("freshness", 1.0)), 0.0, 1.0),
			"spoil_rate": clampf(float(item.get("spoil_rate", 0.2)), 0.01, 1.0),
		}
	return restored


func _collect_staff_data() -> Array:
	var staff_data: Array = []
	for staff in get_tree().get_nodes_in_group("staff"):
		if "role" in staff:
			staff_data.append(staff.role)
	return staff_data
