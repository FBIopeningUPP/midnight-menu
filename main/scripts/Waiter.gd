extends Actor2D

enum State {IDLE, GOING_TO_STOVE, GOING_TO_TABLE, GOING_TO_CLEAN, RESTING}

var state: State = State.IDLE
var held_recipe: Recipe = null
var held_quality: String = "good"
var target_stove: Node2D = null
var target_table: Node2D = null

@onready var held_label: Label = $HeldLabel
@onready var held_sprite: Sprite2D = $HeldSprite

func _ready() -> void:
	add_to_group("waiter")
	sprite.modulate = Color(0.7, 0.85, 1)
	_update_held_ui()

func _physics_process(_delta: float) -> void:
	if GameClock.phase != GameClock.Phase.SERVICE:
		state = State.IDLE
		play_idle()
		return
	match state:
		State.IDLE:
			_find_work()
		State.GOING_TO_STOVE:
			if target_stove == null or target_stove.state != target_stove.State.READY:
				state = State.IDLE
				return
			move_toward_pos(target_stove.global_position + Vector2(0, 14))
			if global_position.distance_to(target_stove.global_position + Vector2(0, 14)) < 10:
				held_recipe = target_stove.try_grab()
				held_quality = target_stove.last_quality
				_update_held_ui()
				state = State.GOING_TO_TABLE if held_recipe != null else State.IDLE
		State.GOING_TO_TABLE:
			if target_table == null or target_table.wanted_recipe != held_recipe:
				held_recipe = null
				_update_held_ui()
				state = State.IDLE
				return
			move_toward_pos(target_table.global_position + Vector2(0, 14))
			if global_position.distance_to(target_table.global_position + Vector2(0, 14)) < 12:
				target_table.serve_from_staff(self)
				held_recipe = null
				_update_held_ui()
				state = State.IDLE

func _find_work() -> void:
	for stove in get_tree().get_nodes_in_group("stove"):
		if stove.state == stove.State.READY:
			var matching_table := _find_table_wanting(stove.current_recipe)
			if matching_table != null:
				target_stove = stove
				target_table = matching_table
				state = State.GOING_TO_STOVE
				return

func _find_table_wanting(recipe: Recipe) -> Node2D:
	for node in get_tree().get_nodes_in_group("table"):
		if node.wanted_recipe == recipe and not node._eating:
			return node
	return null

func _update_held_ui() -> void:
	held_label.text = held_recipe.display_name if held_recipe != null else ""
	held_sprite.texture = held_recipe.sprite if held_recipe != null else null
