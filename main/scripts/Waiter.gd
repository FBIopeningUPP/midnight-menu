extends Actor2D

const STOVE_REACH := 10.0
const SERVE_REACH := 12.0
const SEAT_APPROACH := Vector2(0, 8)

enum State {IDLE, GOING_TO_STOVE, GOING_TO_TABLE, GOING_TO_CLEAN, RESTING}

@export var base_speed: float = 70
@export var wage: int = 15

var state: State = State.IDLE
var held_recipe: Recipe = null
var held_quality: String = "good"
var target_stove: Stove = null
var target_table: Table = null
var role: String = "waiter"
var fatigue: float = 0
var happiness: float = 100
var skill_xp: float = 0
var skill_level: int = 1

@onready var held_label: Label = $HeldLabel

func _ready() -> void:
	add_to_group("waiter")
	add_to_group("staff")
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
			if target_stove == null or not is_instance_valid(target_stove) or target_stove.state != target_stove.State.READY:
				target_stove = null
				state = State.IDLE
				return
			move_toward_pos(target_stove.get_stand_pos())
			if global_position.distance_to(target_stove.get_stand_pos()) < STOVE_REACH:
				var stove := target_stove
				target_stove = null
				held_recipe = stove.try_grab()
				if held_recipe == null:
					state = State.IDLE
					return
				held_quality = stove.last_quality
				held_label.text = held_recipe.display_name
				state = State.GOING_TO_TABLE

		State.GOING_TO_TABLE:
			if target_table == null or not is_instance_valid(target_table) or target_table.wanted_recipe != held_recipe:
				held_recipe = null
				target_table = null
				_update_held_ui()
				state = State.IDLE
				return
			var seat: Vector2 = target_table.get_stand_pos()
			move_toward_pos(seat + SEAT_APPROACH)
			if global_position.distance_to(seat) < SERVE_REACH:
				target_table.serve_from_staff(self)
				held_recipe = null
				held_label.text = ""
				target_table = null
				_gain_xp(1.0)
				fatigue = minf(100, fatigue + 3)
				state = State.IDLE

		State.GOING_TO_CLEAN:
			if target_table == null or not is_instance_valid(target_table) or not target_table.is_dirty or target_table.current_customer != null:
				target_table = null
				state = State.IDLE
				return
			var seat: Vector2 = target_table.get_stand_pos()
			move_toward_pos(seat + SEAT_APPROACH)
			if global_position.distance_to(seat) < SERVE_REACH:
				target_table.clean_table()
				target_table = null
				_gain_xp(0.5)
				fatigue = minf(100, fatigue + 2)
				state = State.IDLE
				
func _find_work() -> void:
	target_stove = null
	target_table = null
	for node in get_tree().get_nodes_in_group("stove"):
		var stove := node as Stove
		if stove == null or not is_instance_valid(stove) or stove.state != stove.State.READY:
			continue
		var urgent := _find_most_urgent(stove.current_recipe)
		if urgent != null:
			target_stove = stove
			target_table = urgent
			state = State.GOING_TO_STOVE
			return
		
	for node in get_tree().get_nodes_in_group("table"):
		var table := node as Table
		if table != null and is_instance_valid(table) and table.is_dirty and table.current_customer == null:
			target_table = table
			state = State.GOING_TO_CLEAN
			return
	play_idle()

func _find_most_urgent(recipe: Recipe) -> Table:
	var best: Table = null
	var lowest_patience := INF
	for node in get_tree().get_nodes_in_group("table"):
		var table := node as Table
		if table == null or not is_instance_valid(table) or table.wanted_recipe != recipe or not table.is_waiting_for_food():
			continue
		var customer_patience: float = table.current_customer.patience if table.current_customer != null else 999
		if customer_patience < lowest_patience:
			lowest_patience = customer_patience
			best = table
	return best

func _gain_xp(amount: float) -> void:
	skill_xp += amount
	if skill_xp >= skill_level * 8 and skill_level < 5:
		skill_level += 1
		wage += 3
		FX.play_once(get_parent(), "sparkle", global_position + Vector2(0, -10))

func _update_held_ui() -> void:
	held_label.text = held_recipe.display_name if held_recipe != null else ""
