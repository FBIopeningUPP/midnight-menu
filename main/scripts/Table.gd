class_name Table
extends StaticBody2D

const STAND_OFFSET := Vector2(0, 14)

@export var table_id: int = 1
@export var menu_recipes: Array[Recipe] = []
@export var build_prop_id: String = "diner_table"

var wanted_recipe: Recipe = null
var current_customer: Node2D = null
var is_reserved: bool = false
var is_dirty: bool = false
var _eating: bool = false
var _player: Node2D = null
var current_order_id: int = -1

@onready var order_label: Label = $OrderLabel
@onready var serve_zone: Area2D = $ServerZone
@onready var dish_sprite: Sprite2D = $DishSprite


func _ready() -> void:
	serve_zone.body_entered.connect(_on_body_entered)
	serve_zone.body_exited.connect(_on_body_exited)
	add_to_group("table")
	order_label.text = ""


func _process(_delta: float) -> void:
	if _player == null or not Input.is_action_just_pressed("interact"):
		return
	if is_dirty and current_customer == null:
		clean_table()
		return
	if not _eating and wanted_recipe != null and _player.held_recipe == wanted_recipe:
		_serve_customer()


func get_stand_pos() -> Vector2:
	return global_position + STAND_OFFSET

func seat_customer(customer: Node2D) -> void:
	current_customer = customer
	is_reserved = true
	order_label.text = "..."

func is_waiting_for_food() -> bool:
	return wanted_recipe != null and not _eating

func place_customer_order(budget: int = 999) -> void:
	_eating = false
	if menu_recipes.is_empty():
		order_label.text = "No Menu"
		return

	var affordable: Array[Recipe] = []
	for r in menu_recipes:
		if r != null and r.price <= budget:
			affordable.append(r)
	var pool: Array[Recipe] = affordable if not affordable.is_empty() else menu_recipes
	wanted_recipe = pool.pick_random()

	var order := OrderBus.place_order("customer_%d" % table_id, wanted_recipe.id, table_id)
	current_order_id = order.id
	AudioDirector.play_sfx_id("new-order", 0.04)
	_update_label()


func clean_table() -> void:
	is_dirty = false
	dish_sprite.texture = null
	order_label.text = ""
	AudioDirector.play_sfx_id("plate-place", 0.08)
	FX.play_once(get_parent(), "sparkle", global_position + Vector2(0, -6))


func clear_customer() -> void:
	if not is_dirty:
		dish_sprite.texture = null
	current_customer = null
	is_reserved = false
	wanted_recipe = null
	_eating = false
	order_label.text = "[E] Clean" if (is_dirty and _player != null) else ("Dirty!" if is_dirty else "")


func finish_and_dirty(customer: Node2D) -> void:
	if current_customer == customer:
		is_dirty = true
		dish_sprite.texture = preload("res://assets/sprites/food/ghostpixxells_dishes/01_dish.png")
		clear_customer()


func _serve_customer(quality: String = "good") -> void:
	if _player != null and _player.held_recipe == wanted_recipe:
		quality = _player.held_quality
		_player.drop_item()

	dish_sprite.texture = wanted_recipe.sprite
	_eating = true

	var mult := 1.0
	var tag := ""
	match quality:
		"perfect":
			mult = 1.3
			tag = "PERFECT! "
		"undercooked":
			mult = 0.6
			tag = "Raw... "

	var tip := 0
	var value_mult := 1.0
	var bm := BuildManager.instance
	if bm:
		tip = int(DinerStats.get_total_atmosphere(bm.placed) / 3)
		value_mult = DinerStats.get_kitchen_bonuses(bm.placed).value_mult
	if current_customer != null:
		tip = int(round(tip * current_customer.get_tip_multiplier()))

	var base_pay := int(round(wanted_recipe.price * mult * value_mult))
	var total_pay := base_pay + tip
	Economy.add_money(total_pay, wanted_recipe.display_name)
	
	if (GameClock.hour >= 23 or GameClock.hour < 3) and wanted_recipe.id == GameClock.midnight_special_id:
		base_pay = int(round(base_pay * 1.5))
		tag = "MIDNIGHT!" + tag
	
	var review_score := 4
	if current_customer != null:
		current_customer.start_eating(quality)
		var wait_r: float = clampf(current_customer.patience / current_customer.max_patience, 0, 1)
		var who: String = current_customer.profile.display_name if current_customer.profile != null else current_customer.personality_id.capitalize()
		var staff_mood := 100
		for st in get_tree().get_nodes_in_group("staff"):
			if "happiness" in st:
				staff_mood = minf(staff_mood, float(st.happiness))
		review_score = Rating.submit_detailed_review(
			who, quality, wait_r, current_customer._saw_dirty, total_pay <= 25, staff_mood
		)
	else:
		Rating.add_review(review_score)

	order_label.text = "%s+$%d" % [tag, total_pay] if tip == 0 else "%s+$%d (+$%d tip)" % [tag, base_pay, tip]
	AudioDirector.play_sfx_id("plate-place")
	AudioDirector.play_sfx_id("customer-happy")
	FX.play_once(get_parent(), "sparkle", global_position + Vector2(0, -8))
	AudioDirector.play_sfx(preload("res://assets/audio/sfx/cafe/cash-register.wav"))
	if current_order_id != -1:
		OrderBus.set_order_status(current_order_id, OrderTicket.Status.SERVED, review_score)
		current_order_id = -1


func serve_from_staff(staff: Node2D) -> void:
	var q: String = staff.held_quality if "held_quality" in staff else "good"
	staff.held_recipe = null
	_serve_customer(q)


func fail_order() -> void:
	if current_order_id != -1:
		OrderBus.set_order_status(current_order_id, OrderTicket.Status.FAILED)
		current_order_id = -1
	clear_customer()


func _update_label() -> void:
	if is_dirty and current_customer == null:
		order_label.text = "[E] Clean" if _player != null else "Dirty!"
		return
	if _eating or wanted_recipe == null:
		return
	if _player != null and _player.held_recipe == wanted_recipe:
		order_label.text = "[E] Serve"
	else:
		order_label.text = wanted_recipe.display_name


func _on_body_entered(body: Node2D) -> void:
	if body.name == "Player":
		_player = body
		_update_label()


func _on_body_exited(body: Node2D) -> void:
	if body.name == "Player":
		_player = null
		_update_label()
