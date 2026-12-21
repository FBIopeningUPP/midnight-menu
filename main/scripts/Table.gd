extends StaticBody2D

@export var table_id: int = 1
@export var menu_recipes: Array[Recipe] = []

var wanted_recipe: Recipe = null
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

func _new_order() -> void:
	_eating = false
	if menu_recipes.is_empty():
		wanted_recipe = null
		order_label.text = "No Menu"
		return
	wanted_recipe = menu_recipes.pick_random()
	OrderBus.place_order("customer_1", wanted_recipe.id, table_id)
	_update_label()

func _serve_customer() -> void:
	_player.drop_item()
	_eating = true
	Economy.add_money(wanted_recipe.price, wanted_recipe.display_name)
	Rating.add_review(5)
	order_label.text = "Yum! +$%d" % wanted_recipe.price
	await get_tree().create_timer(3).timeout
	_new_order()

func _update_label() -> void:
	if _eating:
		return
	if wanted_recipe == null:
		order_label.text = "No Menu"
		return
	if _player != null and _player.held_recipe == wanted_recipe:
		order_label.text = "[E] Serve %s" % wanted_recipe.display_name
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
