extends Node

signal stock_changed(ingredient_id: String, new_amount: int)
signal item_spoiled(ingredient_id: String, lost_amount: int)

var stock: Dictionary = {}
var reserved: Dictionary = {}

func add_ingredient(id: String, amount: int, spoil_rate: float = 0.2) -> void:
	if amount <= 0:
		return
	if not stock.has(id):
		stock[id]  = {"amount": 0, "freshness": 1, "spoil_rate": spoil_rate}
	stock[id]["amount"] += amount
	stock[id]["freshness"] = 1
	stock_changed.emit(id, stock[id]["amount"])

func get_amount(id: String) -> int:
	if not stock.has(id):
		return 0
	return stock[id]["amount"]

func get_available(id: String) -> int:
	return maxi(0, get_amount(id) - int(reserved.get(id, 0)))

func has_ingredient(id: String, needed: int = 1) -> bool:
	return stock[id]["amount"] >= needed

func reserve_dict(ings: Dictionary) -> bool:
	for id in ings:
		if get_available(id) < int(ings[id]):
			return false
	for id in ings:
		reserved[id] = int(reserved.get(id, 0)) + int(ings[id])
	return true

func release_dict(ings: Dictionary) -> void:
	for id in ings:
		var left := maxi(0, int(reserved.get(id, 0)) - int(ings[id]))
		if left == 0:
			reserved.erase(id)
		else:
			reserved[id] = left

func commit_reserved_dict(ings: Dictionary) -> void:
	release_dict(ings)
	for id in ings:
		use_ingredient(id, int(ings[id]))

func use_ingredient(id: String, amount: int = 1) -> bool:
	if not has_ingredient(id, amount):
		return false
	stock[id]["amount"] -= amount
	stock_changed.emit(id, stock[id]["amount"])
	return true

func process_spoilage() -> void:
	reserved.clear()
	for id in stock.keys():
		var item: Dictionary = stock[id]
		if item["amount"] <= 0:
			continue
		item["freshness"] -= item["spoil_rate"]
		if item["freshness"] <= 0:
			var lost: int = item["amount"]
			item["amount"] = 0
			item["freshness"] = 0
			item_spoiled.emit(id, lost)
			stock_changed.emit(id, 0)

func stock_clear() -> void:
	stock.clear()
	reserved.clear()
