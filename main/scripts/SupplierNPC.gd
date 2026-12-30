extends Area2D

@export var supplier_name: String = "Wholesale Market"
@export var ingredient_id: String = "bun"
@export var bulk_amount: int = 5
@export var bulk_cost: int = 7

var _player_near: bool = false

@onready var prompt: Label = $PromptLabel

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	prompt.text = ""
	var tints := {
		"bun": Color(1.0, 0.88, 0.65),
		"patty": Color(1.0, 0.65, 0.65),
		"potato": Color(0.7, 0.95, 0.65),
		"coffee_beans": Color(0.8, 0.68, 0.55),
	}
	$Sprite2D.modulate = tints.get(ingredient_id, Color.WHITE)

func _process(delta: float) -> void:
	if _player_near and Input.is_action_just_pressed("interact"):
		if Economy.spend_money(bulk_cost, "Bulk " + ingredient_id):
			Inventory.add_ingredient(ingredient_id, bulk_amount)
			prompt.text = "+%d %s!" % [bulk_amount, ingredient_id]

func _on_body_entered(body: Node2D) -> void:
	if body.name == "Player":
		_player_near = true
		prompt.text = "[E] %dx %s ($%d)" % [bulk_amount, ingredient_id, bulk_cost]

func _on_body_exited(body: Node2D) -> void:
	if body.name == "Player":
		_player_near = false
		prompt.text = ""
