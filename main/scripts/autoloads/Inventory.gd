extends Node

signal stock_changed(ingredient_id: String, new_amount: int)
signal item_spoiled(ingredient_id: String, lost_amount: int)

var stock: Dictionary = {}
var reserved: Dictionary = {}


func add_ingredient(id: String, amount: int, spoil_rate: float = 0.2) -> void:
	if id.is_empty() or amount <= 0:
		return
	_ensure_entry(id, spoil_rate)
	stock[id]["amount"] = get_amount(id) + amount
	stock[id]["freshness"] = 1.0
	stock_changed.emit(id, get_amount(id))


func get_amount(id: String) -> int:
	if not stock.has(id) or not stock[id] is Dictionary:
		return 0
	return maxi(0, int(stock[id].get("amount", 0)))


func get_reserved(id: String) -> int:
	return maxi(0, int(reserved.get(id, 0)))


func get_available(id: String) -> int:
	return maxi(0, get_amount(id) - get_reserved(id))


func has_ingredient(id: String, needed: int = 1) -> bool:
	if needed <= 0:
		return true
	return get_available(id) >= needed


func reserve_dict(ings: Dictionary) -> bool:
	var needed := {}
	for id in ings:
		var amount := int(ings[id])
		if amount <= 0:
			continue
		var key := str(id)
		needed[key] = int(needed.get(key, 0)) + amount

	for id in needed:
		if get_available(id) < int(needed[id]):
			return false
	for id in needed:
		reserved[id] = get_reserved(id) + int(needed[id])
	return true


func release_dict(ings: Dictionary) -> void:
	for id in ings:
		var key := str(id)
		var left := get_reserved(key) - int(ings[id])
		if left <= 0:
			reserved.erase(key)
		else:
			reserved[key] = left


func use_ingredient(id: String, amount: int = 1) -> bool:
	if amount <= 0:
		return false
	if not has_ingredient(id, amount):
		return false
	stock[id]["amount"] = get_amount(id) - amount
	stock_changed.emit(id, get_amount(id))
	return true


func process_spoilage() -> void:
	reserved.clear()
	for id in stock.keys():
		if not stock[id] is Dictionary:
			stock.erase(id)
			continue
		var item: Dictionary = stock[id]
		var amount := maxi(0, int(item.get("amount", 0)))
		if amount == 0:
			continue
		var spoil_rate := clampf(float(item.get("spoil_rate", 0.2)), 0.01, 1.0)
		var freshness := clampf(float(item.get("freshness", 1.0)) - spoil_rate, 0.0, 1.0)
		item["amount"] = amount
		item["spoil_rate"] = spoil_rate
		item["freshness"] = freshness
		if freshness <= 0.0:
			item["amount"] = 0
			item_spoiled.emit(id, amount)
			stock_changed.emit(id, 0)


func stock_clear() -> void:
	stock.clear()
	reserved.clear()


func _ensure_entry(id: String, spoil_rate: float) -> void:
	if stock.has(id) and stock[id] is Dictionary:
		stock[id]["amount"] = maxi(0, int(stock[id].get("amount", 0)))
		if not stock[id].has("freshness"):
			stock[id]["freshness"] = 1.0
		if not stock[id].has("spoil_rate"):
			stock[id]["spoil_rate"] = clampf(spoil_rate, 0.01, 1.0)
		return
	stock[id] = {
		"amount": 0,
		"freshness": 1.0,
		"spoil_rate": clampf(spoil_rate, 0.01, 1.0),
	}
