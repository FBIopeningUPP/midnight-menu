extends Node

signal order_placed(order: Dictionary)
signal order_updated(order: Dictionary)
signal order_completed(order: Dictionary)
signal order_failed(order: Dictionary)

var active_orders: Array[Dictionary] = []
var _next_id: int = 1
var completed_today: int = 0
var failed_today: int = 0
var dish_counts: Dictionary = {}

func place_order(customer_id: String, recipe_id: String, table_id: int = -1) -> Dictionary:
	var order := {
		"id": _next_id,
		"customer_id": customer_id,
		"recipe_id": recipe_id,
		"table_id": table_id,
		"status": "queued",
		"quality": 1,
	}
	_next_id += 1
	active_orders.append(order)
	order_placed.emit(order)
	return order

func set_order_status(order_id: int, new_status: String, quality: float = -1) -> void:
	for order in active_orders:
		if order["id"] == order_id:
			order["status"] = new_status
			if quality >= 0:
				order["quality"] = quality
			order_updated.emit(order)
			if new_status == "served":
				active_orders.erase(order)
				completed_today += 1
				var rid: String = order["recipe_id"]
				dish_counts[rid] = dish_counts.get(rid, 0) + 1
				order_completed.emit(order)
			elif new_status == "failed":
				active_orders.erase(order)
				failed_today += 1
				order_failed.emit(order)

func clear_all_orders() -> void:
	active_orders.clear()

func get_top_dish() -> String:
	var best_id := "None"
	var best_count := 0
	for rid in dish_counts:
		if dish_counts[rid] > best_count:
			best_count = dish_counts[rid]
			best_id = rid
	return best_id
	
func reset_daily_stats() -> void:
	completed_today = 0
	failed_today = 0
	dish_counts.clear()
	active_orders.clear()
