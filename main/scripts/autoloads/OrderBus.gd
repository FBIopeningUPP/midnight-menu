extends Node

class OrderTicker:
	var id: int
	var customer_id: String
	var recipe_id: String
	var table_id: int
	var status: String = "queued"
	var quality: float = 1
	var assigned_chef: String = ""
	var reserved: Dictionary = {}
	var time_left: float = 45

signal order_placed(order: OrderTicker)
signal order_updated(order: OrderTicker)
signal order_completed(order: OrderTicker)
signal order_failed(order: OrderTicker)
signal order_expired(order: OrderTicker)

const DEFAULT_EXPIRE_SEC := 45.0

var active_orders: Array[OrderTicker] = []
var _next_id: int = 1
var completed_today: int = 0
var failed_today: int = 0
var dish_counts: Dictionary = {}


func _process(delta: float) -> void:
	if GameClock.phase != GameClock.Phase.SERVICE:
		return
	var expired_ids: Array[int] = []
	for order in active_orders:
		if order.status == "served" or order.status == "failed":
			continue
		order.time_left -= delta
		if order.time_left <= 0.0:
			expired_ids.append(order.id)

	for oid in expired_ids:
		var ord := get_order(oid)
		if ord != null:
			order_expired.emit(ord)
		set_order_status(oid, "failed")


func place_order(customer_id: String, recipe_id: String, table_id: int = -1, expires_in: float = DEFAULT_EXPIRE_SEC) -> OrderTicker:
	var order := OrderTicker.new()
	order.id = _next_id
	order.customer_id = customer_id
	order.recipe_id = recipe_id
	order.table_id = table_id
	order.time_left = expires_in
	active_orders.append(order)
	order_placed.emit(order)
	return order


func get_order(order_id: int) -> OrderTicker:
	for order in active_orders:
		if order.id == order_id:
			return order
	return null


func claim_next_order(chef_id: String, available_recipes: Array[Recipe]) -> OrderTicker:
	var best: OrderTicker = null
	for order in active_orders:
		if order.status != "queued" or order.assigned_chef != "":
			continue
		if best != null and order.time_left >= best.time_left:
			continue
		var recipe := _find_recipe(available_recipes, order.recipe_id)
		if recipe == null:
			continue
		if Inventory.reserve_dict(recipe.ingredients):
			best = order
			best.assigned_chef = chef_id
			best.reserved = recipe.ingredients.duplicate()
			best.status = "cooking"
			order_updated.emit(best)
			return best
	return null


func release_order(order_id: int) -> void:
	var order := get_order(order_id)
	if order == null:
		return
	if not order.reserved.is_empty():
		Inventory.release_dict(order.reserved)
		order.reserved = {}
	order.assigned_chef = ""
	if order.status == "cooking":
		order.status = "queued"
	order_updated.emit(order)


func set_order_status(order_id: int, new_status: String, quality: float = -1.0) -> void:
	for i in range(active_orders.size() - 1, -1, -1):
		var order := active_orders[i]
		if order.id != order_id:
			continue
		order.status = new_status
		if quality >= 0.0:
			order.quality = quality
		order_updated.emit(order)

		if new_status == "served":
			if not order.reserved.is_empty():
				Inventory.release_dict(order.reserved)
				order.reserved = {}
			active_orders.remove_at(i)
			completed_today += 1
			var rid: String = order.recipe_id
			dish_counts[rid] = dish_counts.get(rid, 0) + 1
			order_completed.emit(order)
		elif new_status == "failed":
			if not order.reserved.is_empty():
				Inventory.release_dict(order.reserved)
				order.reserved = {}
			active_orders.remove_at(i)
			failed_today += 1
			order_failed.emit(order)
		return


func clear_all_orders() -> void:
	for order in active_orders:
		if not order.reserved.is_empty():
			Inventory.release_dict(order.reserved)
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
	clear_all_orders()


func _find_recipe(list: Array[Recipe], rid: String) -> Recipe:
	for r in list:
		if r != null and r.id == rid:
			return r
	return null
