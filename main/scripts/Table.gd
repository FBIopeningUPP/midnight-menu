extends StaticBody2D

@export var table_id: int = 1
@export var menu_recipes: Array[Recipe] = []

var wanted_recipe: Recipe = null
var current_customer: Node2D = null
var is_reserved: bool = false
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

func _process(delta: float) -> void:
	if _player == null or _eating or wanted_recipe == null:
		return
	if Input.is_action_just_pressed("interact"):
		if _player.held_recipe == wanted_recipe:
			_serve_customer()

func seat_customer(customer: Node2D) -> void:
	current_customer = customer
	_new_order()

func clear_customer() -> void:
	dish_sprite.texture = null
	current_customer = null
	is_reserved = false
	wanted_recipe = null
	_eating = false
	order_label.text = ""

func _new_order() -> void:
	_eating = false
	if menu_recipes.is_empty():
		order_label.text = "No Menu"
		return
	wanted_recipe = menu_recipes.pick_random()
	var order := OrderBus.place_order("customer_%d" % table_id, wanted_recipe.id, table_id)
	current_order_id = order["id"]
	AudioDirector.play_sfx_id("new-order", 0.04)
	_update_label()

func _serve_customer(quality: String = "good") -> void:
	if _player != null and _player.held_recipe == wanted_recipe:
		quality = _player.held_quality
		_player.drop_item()
	
	dish_sprite.texture = wanted_recipe.sprite
	_eating = true
	if current_customer != null:
		current_customer.start_eating()
	
	var mult := 1.0
	var stars := 4.0
	var tag := ""
	match quality:
		"perfect":
			mult = 1.3
			stars = 5
			tag = "PERFECT! "
		"undercooked":
			mult = 0.6
			stars = 2.5
			tag = "Raw... "
	
	var tip := 0
	var value_mult := 1.0
	var bm := BuildManager.instance
	if bm:
		tip = int(bm.get_total_atmosphere() / 3)
		value_mult = bm.get_kitchen_bonuses()["value_mult"]
	
	var base_pay := int(round(wanted_recipe.price * mult * value_mult))
	var total_pay := base_pay + tip
	Economy.add_money(total_pay, wanted_recipe.display_name)
	Rating.add_review(stars)
	order_label.text = "%s+$%d" % [tag, total_pay] if tip == 0 else "%s+$%d (+$%d tip)" % [tag, base_pay, tip]
	AudioDirector.play_sfx_id("plate-place")
	AudioDirector.play_sfx_id("customer-happy")
	FX.play_once(get_parent(), "sparkle", global_position + Vector2(0, -8))
	AudioDirector.play_sfx(preload("res://assets/audio/sfx/cafe/cash-register.wav"))
	if current_order_id != -1:
		OrderBus.set_order_status(current_order_id, "served", stars)
		current_order_id = -1
	await get_tree().create_timer(2.2).timeout
	dish_sprite.texture = preload("res://assets/sprites/food/ghostpixxells_dishes/01_dish.png")
	await get_tree().create_timer(0.8).timeout
	if current_customer != null:
		current_customer.leave()
	clear_customer()
	
func serve_from_staff(staff: Node2D) -> void:
	var q: String = staff.held_quality if "held_quality" in staff else "good"
	staff.held_recipe = null
	_serve_customer(q)

func _update_label() -> void:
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

func fail_order() -> void:
	if current_order_id != -1:
		OrderBus.set_order_status(current_order_id, "failed")
		current_order_id = -1
	clear_customer()
