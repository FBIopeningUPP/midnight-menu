extends Actor2D

const STOVE_REACH := 10.0

enum State {IDLE, GOING_TO_STOVE, RESTING}

@export var wage: int = 20
var skill_level: int = 1
var happiness: float = 100

var state: State = State.IDLE
var target_stove: Stove = null
var target_recipe: Recipe = null
var current_order_id: int = -1
var role: String = "chef"
var fatigue: float = 0
var skill_xp: float = 0

func _ready() -> void:
	add_to_group("chef")
	add_to_group("staff")
	sprite.modulate = Color(1, 0.95, 0.85)

func _physics_process(delta: float) -> void:
	if GameClock.phase != GameClock.Phase.SERVICE:
		_release_current()
		state = State.IDLE
		play_idle()
		return
	
	if state == State.RESTING:
		play_idle()
		fatigue = maxf(0, fatigue - delta * 18)
		if fatigue <= 10:
			state = State.IDLE
		return
	
	fatigue = minf(100, fatigue + delta * 1.4)
	if fatigue >= 95 and state == State.IDLE:
		state = State.RESTING
		return
	
	match state:
		State.IDLE:
			_claim_work()
		State.GOING_TO_STOVE:
			if target_stove == null or target_stove.state != target_stove.State.IDLE:
				_release_current()
				state = State.IDLE
				return
			move_toward_pos(target_stove.get_stand_pos())
			if global_position.distance_to(target_stove.get_stand_pos()) < STOVE_REACH:
				_commit_and_cook()
				state = State.IDLE

func _claim_work() -> void:
	var free_stove := _find_free_stove()
	if free_stove == null:
		return
	var ord := OrderBus.claim_next_order(name, free_stove.recipes)
	if ord == null:
		return
	
	for r in free_stove.recipes:
		if r != null and r.id == ord.recipe_id:
			target_recipe = r
			target_stove = free_stove
			current_order_id = ord.id
			state = State.GOING_TO_STOVE
			return
	
	OrderBus.release_order(ord.id)

func _commit_and_cook() -> void:
	var ord := OrderBus.get_order(current_order_id)
	if ord == null or ord.status != OrderTicket.Status.COOKING:
		_release_current()
		return
	if target_stove == null or target_recipe == null:
		_release_current()
		return
	if not ord.reserved.is_empty():
		Inventory.release_dict(ord.reserved)
		ord.reserved = {}
		
	if target_stove.try_cook(target_recipe):
		skill_xp += 1
		fatigue = minf(100, fatigue + 4)
	else:
		OrderBus.release_order(current_order_id)
	
	current_order_id = -1
	target_stove = null
	target_recipe = null

func _release_current() -> void:
	if current_order_id != -1:
		OrderBus.release_order(current_order_id)
		current_order_id = -1
	target_stove = null
	target_recipe = null

func _find_free_stove() -> Stove:
	for node in get_tree().get_nodes_in_group("stove"):
		var stove := node as Stove
		if stove != null and stove.state == stove.State.IDLE:
			return stove
	return null
