extends StaticBody2D

@export var table_id: int = 1
@export var menu_recipes: Array[Recipe] = []

var wanted_recipe: Recipe = null
var current_customer: Node2D = null
var is_reserved: bool = false
var _eating: bool = false
var _player: Node2D = null

@onready var order_label: Label = $OrderLabel
@onready var serve_zone: Area2D = $ServerZone

func _ready() -> void:
	serve_zone.body_entered.connect(_on_body_entered)
	serve_zone.body_exited.connect(_on_body_exited)
	_new_order()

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
	OrderBus.place_order("customer_%d" % table_id, wanted_recipe.id, table_id)
	_update_label()

func _serve_customer() -> void:
	if _player != null and _player.held_recipe == wanted_recipe: _player.drop_item()
	_eating = true
	if current_customer != null:
		current_customer.start_eating()
	Economy.add_money(wanted_recipe.price, wanted_recipe.display_name)
	Rating.add_review(5)
	order_label.text = "Yum! +$%d" % wanted_recipe.price
	await get_tree().create_timer(3).timeout
	if current_customer != null:
		current_customer.leave()
	clear_customer()

func serve_from_staff(staff: Node2D) -> void:
	staff.held_recipe = null
	_serve_customer()

func _update_label() -> void:
	if _eating or wanted_recipe == null:
		return
	if _player != null and _player.held_recipe == wanted_recipe:
		order_label.text = "[E] Server %s" % wanted_recipe.display_name
	else:
		order_label.text = "Wants: %s" % wanted_recipe.display_name

func _on_body_entered(body: Node2D) -> void:
	if body.name == "Player":
		_player = body
		_update_label()

func _on_body_exited(body: Node2D) -> void:
	if body.name == "Player":
		_player = null
		_update_label()
