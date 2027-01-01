extends Node

signal order_placed(order: OrderTicket)
signal order_updated(order: OrderTicket)
signal order_completed(order: OrderTicket)
signal order_failed(order: OrderTicket)
signal order_expired(order: OrderTicket)

const DEFAULT_EXPIRE_SEC := 45.0

var active_orders: Array[OrderTicket] = []
var _next_id: int = 1
var completed_today: int = 0
var failed_today: int = 0
var dish_counts: Dictionary = {}


func _process(delta: float) -> void:
	if GameClock.phase != GameClock.Phase.SERVICE:
		return
	# Collect first, then mutate: removing orders during iteration skips entries.
	var expired: Array[OrderTicket] = []
	for order in active_orders:
		if not _is_open(order):
			continue
		order.time_left -= delta
		if order.time_left <= 0.0:
			expired.append(order)

	for order in expired:
		if not active_orders.has(order):
			continue
		order_expired.emit(order)
		set_order_status(order.id, OrderTicket.Status.FAILED)


func place_order(customer_id: String, recipe_id: String, table_id: int = -1, expires_in: float = DEFAULT_EXPIRE_SEC) -> OrderTicket:
	var existing := _find_open_order(customer_id, recipe_id, table_id)
	if existing != null:
		return existing

	var order := OrderTicket.new()
	order.id = _allocate_id()
	order.customer_id = customer_id
	order.recipe_id = recipe_id
	order.table_id = table_id
	order.time_left = maxf(expires_in, 0.1)
	active_orders.append(order)
	order_placed.emit(order)
	return order


func get_order(order_id: int) -> OrderTicket:
	for order in active_orders:
		if order.id == order_id:
			return order
	return null


func claim_next_order(chef_id: String, available_recipes: Array[Recipe]) -> OrderTicket:
	var candidates: Array[OrderTicket] = []
	for order in active_orders:
		if order.status == OrderTicket.Status.QUEUED and order.assigned_chef.is_empty():
			candidates.append(order)
	candidates.sort_custom(func(a: OrderTicket, b: OrderTicket) -> bool:
		return a.time_left < b.time_left
	)

	for order in candidates:
		var recipe := _find_recipe(available_recipes, order.recipe_id)
		if recipe == null:
			continue
		if not Inventory.reserve_dict(recipe.ingredients):
			continue
		order.assigned_chef = chef_id
		order.reserved = recipe.ingredients.duplicate()
		order.status = OrderTicket.Status.COOKING
		order_updated.emit(order)
		return order
	return null


func release_order(order_id: int) -> void:
	var order := get_order(order_id)
	if order == null:
		return
	_release_reservation(order)
	order.assigned_chef = ""
	if order.status == OrderTicket.Status.COOKING:
		order.status = OrderTicket.Status.QUEUED
	order_updated.emit(order)


func set_order_status(order_id: int, new_status: OrderTicket.Status, quality: float = -1.0) -> void:
	var order := get_order(order_id)
	if order == null:
		return

	order.status = new_status
	if quality >= 0.0 and not is_nan(quality):
		order.quality = clampf(quality, 1.0, 5.0)
	order_updated.emit(order)

	match new_status:
		OrderTicket.Status.SERVED:
			_finish_order(order, true)
		OrderTicket.Status.FAILED:
			_finish_order(order, false)


func clear_all_orders() -> void:
	for order in active_orders:
		_release_reservation(order)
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
	_next_id = 1
	clear_all_orders()


func _finish_order(order: OrderTicket, completed: bool) -> void:
	_release_reservation(order)
	order.assigned_chef = ""
	active_orders.erase(order)

	if completed:
		completed_today += 1
		dish_counts[order.recipe_id] = int(dish_counts.get(order.recipe_id, 0)) + 1
		order_completed.emit(order)
	else:
		failed_today += 1
		order_failed.emit(order)


func _release_reservation(order: OrderTicket) -> void:
	if order.reserved.is_empty():
		return
	Inventory.release_dict(order.reserved)
	order.reserved = {}


func _find_open_order(customer_id: String, recipe_id: String, table_id: int) -> OrderTicket:
	for order in active_orders:
		if not _is_open(order):
			continue
		if order.customer_id == customer_id and order.recipe_id == recipe_id and order.table_id == table_id:
			return order
	return null


func _allocate_id() -> int:
	var used: Dictionary = {}
	for order in active_orders:
		used[order.id] = true
	while used.has(_next_id) or _next_id <= 0:
		_next_id += 1
	var id := _next_id
	_next_id += 1
	return id


func _is_open(order: OrderTicket) -> bool:
	return order.status == OrderTicket.Status.QUEUED or order.status == OrderTicket.Status.COOKING


func _find_recipe(list: Array[Recipe], rid: String) -> Recipe:
	for r in list:
		if r != null and r.id == rid:
			return r
	return null
