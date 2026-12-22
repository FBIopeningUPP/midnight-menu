extends Actor2D

enum State {IDLE, GOING_TO_STOVE, GOING_TO_TABLE}

var state: State = State.IDLE
var held_recipe: Recipe = null
var target_stove: Node2D = null
var target_table: Node2D = null

@onready var held_label: Label = $HeldLabel

func _ready() -> void:
	sprite.modulate = Color(0.7, 0.85, 1)
	held_label.text = ""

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
				held_recipe = target_stove.current_recipe
				target_stove.state = target_stove.State.IDLE
				target_stove._timer = 0
				target_stove._update_prompt()
				held_label.text = held_recipe.display_name
				state = State.GOING_TO_TABLE
		State.GOING_TO_TABLE:
			if target_table == null or target_table.wanted_recipe != held_recipe:
				held_recipe = null
				held_label.text = ""
				state = State.IDLE
				return
			move_toward_pos(target_table.global_position + Vector2(0, 14))
			if global_position.distance_to(target_table.global_position + Vector2(0, 14)) < 12:
				target_table.serve_from_staff(self)
				held_label.text = ""
				state = State.IDLE

func _find_work() -> void:
	var parent := get_parent()
	for stove in parent.get_children():
		if stove.has_method("_handle_interact") and stove.state == stove.State.READY:
			var matching_table := _find_table_wanting(stove.current_recipe)
			if matching_table != null:
				target_stove = stove
				target_table = matching_table
				state = State.GOING_TO_STOVE
				return

func _find_table_wanting(recipe: Recipe) -> Node2D:
	for node in get_parent().get_children():
		if node.has_method("seat_customer"):
			if node.wanted_recipe == recipe and not node._eating:
				return node
	return null
