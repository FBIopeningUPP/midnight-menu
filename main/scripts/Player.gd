extends Actor2D

var held_recipe: Recipe = null
var held_quality: String = "good"
@onready var held_label: Label = $HeldLabel

func _physics_process(_delta: float) -> void:
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	move_in_dir(dir)
	if sprite.sprite_frames != null:
		if dir.length() > 0.1 and sprite.sprite_frames.has_animation("walk"):
			sprite.play("walk")
		elif sprite.sprite_frames.has_animation("idle"):
			sprite.play("idle")

func pick_up(recipe: Recipe, quality: String = "good") -> bool:
	if held_recipe != null:
		return false
	held_recipe = recipe
	held_quality = quality
	_update_held_ui()
	return true

func drop_item() -> Recipe:
	var recipe := held_recipe
	held_recipe = null
	held_quality = "good"
	_update_held_ui()
	return recipe

func _update_held_ui() -> void:
	held_label.text = held_recipe.display_name if held_recipe != null else ""
	$HeldSprite.texture = held_recipe.sprite if held_recipe != null else null
