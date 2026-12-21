extends CharacterBody2D

@export var speed: float = 95.0

var held_recipe: Recipe = null

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var held_label: Label = $HeldLabel


func _physics_process(_delta: float) -> void:
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = dir * speed
	move_and_slide()

	if dir.x != 0:
		sprite.flip_h = dir.x < 0

	if sprite.sprite_frames != null:
		if dir.length() > 0.1 and sprite.sprite_frames.has_animation("walk"):
			sprite.play("walk")
		elif sprite.sprite_frames.has_animation("idle"):
			sprite.play("idle")

func pick_up(recipe: Recipe) -> bool:
	if held_recipe != null:
		return false
	held_recipe = recipe
	_update_held_ui()
	return true

func drop_item() -> Recipe:
	var recipe := held_recipe
	held_recipe = null
	_update_held_ui()
	return recipe

func _update_held_ui() -> void:
	held_label.text = held_recipe.display_name if held_recipe != null else ""
