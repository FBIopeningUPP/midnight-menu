extends Actor2D

enum State {IDLE, GOING_TO_STOVE, GOING_TO_TABLE, GOING_TO_CLEAN, RESTING}

@export var base_speed: float = 70
@export var wage: int = 15

var state: State = State.IDLE
var held_recipe: Recipe = null
var held_quality: String = "good"
var target_stove: Node2D = null
var target_table: Node2D = null
var role: String = "waiter"
var fatigue: float = 0
var happiness: float = 100
var skill_xp: float = 0
var skill_level: int = 1

@onready var held_label: Label = $HeldLabel

func _ready() -> void:
	add_to_group("waiter")
	sprite.modulate = Color(0.7, 0.85, 1)
	held_label.text = ""

func _physics_process(delta: float) -> void:
	if GameClock.phase != GameClock.Phase.SERVICE:
		state = State.IDLE
		held_recipe = null
		held_label.text = ""
		fatigue = maxf(0, fatigue - delta * 25)
		play_idle()
		return
	
	var fatigue_mult := 0.65 if fatigue > 65 else 1.0
	var skill_mult := 1 + (skill_level - 1) * 0.1
	speed = base_speed * fatigue_mult * skill_mult
	
	if state == State.RESTING:
		play_idle()
		held_label.text = "Break..."
		fatigue = maxf(0, fatigue - delta * 18)
		happiness = minf(100, happiness + delta * 6)
		if fatigue <= 15:
			held_label.text = ""
			state = State.IDLE
		return
	
	fatigue = minf(100, fatigue + delta * 1.2)
	if fatigue > 75:
		happiness = maxf(20, happiness - delta * 1.5)
	if fatigue >= 95 and state == State.IDLE:
		state = State.RESTING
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
				if held_recipe == null:
					state = State.IDLE
					return
				held_quality = target_stove.last_quality
				held_label.text = held_recipe.display_name
				state = State.GOING_TO_TABLE
				
		State.GOING_TO_TABLE:
			if target_table == null or target_table.wanted_recipe != held_recipe:
				held_recipe = null
				held_label.text = ""
				_update_held_ui()
				state = State.IDLE
				return
			var seat := _seat_pos(target_table)
			move_toward_pos(seat)
			if global_position.distance_to(seat) < 12:
				target_table.serve_from_staff(self)
				held_label.text = ""
				_gain_xp(1.0)
				fatigue = minf(100, fatigue + 3)
				state = State.IDLE
		
		State.GOING_TO_CLEAN:
			if target_table == null or not target_table.is_dirty or target_table.current_customer != null:
				target_table = null
				state = State.IDLE
				return
			var seat := _seat_pos(target_table)
			move_toward_pos(seat)
			if global_position.distance_to(seat) < 12:
				target_table.clean_table()
				target_table = null
				_gain_xp(0.5)
				fatigue = minf(100, fatigue + 2)
				state = State.IDLE
				
func _find_work() -> void:
	for stove in get_tree().get_nodes_in_group("stove"):
		if stove.state == stove.State.READY:
			var urgent := _find_most_urgent(stove.current_recipe)
			if urgent != null:
				target_stove = stove
				target_table = urgent
				state = State.GOING_TO_STOVE
				return
	
	for t in get_tree().get_nodes_in_group("table"):
		if t.is_dirty and t.current_customer == null:
			target_table = t
			state = State.GOING_TO_CLEAN
			return
	play_idle()

func _find_most_urgent(recipe: Recipe) -> Node2D:
	var best: Node2D = null
	var lowest_patience := INF
	for t in get_tree().get_nodes_in_group("table"):
		if t.wanted_recipe != recipe or not t.is_waiting_for_food():
			continue
		var customer_patience: float = t.current_customer.patience if t.customer_customer != null else 999
		if customer_patience < lowest_patience:
			lowest_patience = customer_patience
			best = t
	return best

func _gain_xp(amount: float) -> void:
	skill_xp += amount
	if skill_xp >= skill_level * 8 and skill_level < 5:
		skill_level += 1
		wage += 3
		FX.play_once(get_parent(), "sparkle", global_position + Vector2(0, -10))

func _seat_pos(table: Node2D) -> Vector2:
	var seat: Vector2 = table.get_seat_position() if table.has_method("get_seat_position") else table.global_position + Vector2(0, 14)
	return seat + Vector2(0, 8)

func _update_held_ui() -> void:
	held_label.text = held_recipe.display_name if held_recipe != null else ""
