extends Actor2D

enum State {IDLE, GOING_TO_STOVE}

var state: State = State.IDLE
var target_stove: Node2D = null
var target_recipe: Recipe = null

func _ready() -> void:
	add_to_group("chef")
	sprite.modulate = Color(1, 0.95, 0.85)

func _physics_process(_delta: float) -> void:
	if GameClock.phase != GameClock.Phase.SERVICE:
		state = State.IDLE
		play_idle()
		return
	match state:
		State.IDLE:
			_find_order_to_cook()
		State.GOING_TO_STOVE:
			if target_stove == null or target_stove.state != target_stove.State.IDLE:
				state = State.IDLE
				return
			move_toward_pos(target_stove.global_position + Vector2(0, 14))
			if global_position.distance_to(target_stove.global_position + Vector2(0, 14)) < 10:
				_start_cooking_on_stove()
				state = State.IDLE

func _find_order_to_cook() -> void:
	var needed_recipe: Recipe = null
	for node in get_tree().get_nodes_in_group("table"):
		if node.wanted_recipe != null and not node._eating:
			needed_recipe = node.wanted_recipe
			break
	if needed_recipe == null:
		return

	for stove in get_tree().get_nodes_in_group("stove"):
		if stove.state == stove.State.IDLE and needed_recipe in stove.recipes:
			target_stove = stove
			target_recipe = needed_recipe
			state = State.GOING_TO_STOVE
			return

func _start_cooking_on_stove() -> void:
	target_stove.try_cook(target_recipe)
