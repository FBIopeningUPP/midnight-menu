extends Actor2D

const SEAT_REACH := 6.0
const ENTRY_REACH := 6.0
const EXIT_REACH := 8.0

enum State {
	SPAWNING,
	ENTERING,
	FINDING_TABLE,
	WAITING_FOR_ORDER,
	ORDERING,
	WAITING_FOR_FOOD,
	EATING,
	PAYING,
	LEAVING,
}

const PERSONALITIES := {
	"office_worker": { "patience": 0.75, "tip": 0.9, "clean_sens": 1.0, "budget": 18, "prefer_edge": false, "tint": Color(0.72, 0.78, 0.92) },
	"student":       { "patience": 1.25, "tip": 0.6, "clean_sens": 0.6, "budget": 14, "prefer_edge": false, "tint": Color(0.72, 0.92, 0.78) },
	"tourist":       { "patience": 1.10, "tip": 1.6, "clean_sens": 1.1, "budget": 30, "prefer_edge": true,  "tint": Color(0.95, 0.82, 0.58) },
	"food_critic":   { "patience": 0.85, "tip": 1.4, "clean_sens": 2.0, "budget": 40, "prefer_edge": true,  "tint": Color(0.92, 0.62, 0.70) },
	"regular":       { "patience": 1.30, "tip": 1.2, "clean_sens": 0.8, "budget": 25, "prefer_edge": false, "tint": Color(0.86, 0.78, 0.66) },
}

@export var max_patience: float = 30.0

var state: State = State.SPAWNING
var personality_id: String = "office_worker"
var group_size: int = 1
var target_table: Table = null
var exit_pos: Vector2 = Vector2.ZERO
var entry_pos: Vector2 = Vector2.ZERO
var patience: float = 30.0
var profile: CharacterProfile = null

var _state_timer: float = 0.0
var _saw_dirty: bool = false
var _last_quality: String = "good"

@onready var mood_label: Label = $MoodLabel
@onready var patience_bar: ProgressBar = $PatienceBar


func _ready() -> void:
	if profile != null:
		personality_id = "regular"
		sprite.modulate = profile.outfit_color
		mood_label.text = profile.display_name
	else:
		var keys := PERSONALITIES.keys()
		keys.erase("regular")
		personality_id = keys.pick_random()
		sprite.modulate = PERSONALITIES[personality_id]["tint"]

	group_size = 1 if randf() < 0.75 else 2
	var p := _p()
	patience = max_patience * p["patience"]
	if BuildManager.instance:
		patience += minf(DinerStats.get_total_atmosphere(BuildManager.instance.placed) * 1.5, 30.0)
	max_patience = patience
	patience_bar.visible = false
	entry_pos = exit_pos + Vector2(0, -24)


func _physics_process(delta: float) -> void:
	match state:
		State.SPAWNING:
			_state_timer += delta
			if _state_timer >= 0.15:
				_set_state(State.ENTERING)

		State.ENTERING:
			move_toward_pos(entry_pos)
			if global_position.distance_to(entry_pos) < ENTRY_REACH:
				_set_state(State.FINDING_TABLE)

		State.FINDING_TABLE:
			var table := _pick_best_table()
			if table != null:
				target_table = table
				table.is_reserved = true
				_walk_to_seat(delta)
				return

			play_idle()
			patience -= delta * 1.4
			mood_label.text = "Busy..."
			if patience <= max_patience * 0.4:
				mood_label.text = "Too busy!"
				Rating.add_review(2.0)
				_set_state(State.LEAVING)

		State.WAITING_FOR_ORDER:
			play_idle()
			_drain_patience(delta, 0.7)
			_state_timer += delta
			if _state_timer >= 0.8:
				_set_state(State.ORDERING)

		State.ORDERING:
			play_idle()
			_state_timer += delta
			if _state_timer >= 1.0:
				if target_table != null and is_instance_valid(target_table):
					target_table.place_customer_order(_p()["budget"])
				_set_state(State.WAITING_FOR_FOOD)

		State.WAITING_FOR_FOOD:
			play_idle()
			var dirt_mult: float = 1.0 + (0.6 * _p()["clean_sens"] if _saw_dirty else 0.0)
			_drain_patience(delta, dirt_mult)

		State.EATING:
			play_idle()
			_state_timer += delta
			if _state_timer >= 3.0:
				_set_state(State.PAYING)

		State.PAYING:
			play_idle()
			_state_timer += delta
			if _state_timer >= 0.5:
				if target_table != null and is_instance_valid(target_table):
					target_table.finish_and_dirty(self)
				_set_state(State.LEAVING)

		State.LEAVING:
			move_toward_pos(exit_pos)
			if global_position.distance_to(exit_pos) < EXIT_REACH:
				queue_free()

func _walk_to_seat(_delta: float) -> void:
	if target_table == null or not is_instance_valid(target_table):
		_set_state(State.LEAVING)
		return
	var seat: Vector2 = target_table.get_stand_pos()
	if absf(global_position.x - seat.x) > 4.0 and global_position.y > seat.y + 6.0:
		move_toward_pos(Vector2(seat.x, global_position.y))
		return
	move_toward_pos(seat)
	if global_position.distance_to(seat) < SEAT_REACH:
		if target_table.is_dirty:
			_saw_dirty = true
			patience -= 6.0 * _p()["clean_sens"]
			mood_label.text = "Ew, dirty!"
		target_table.seat_customer(self)
		patience_bar.visible = true
		_set_state(State.WAITING_FOR_ORDER)

func _pick_best_table() -> Table:
	if target_table != null and is_instance_valid(target_table):
		return target_table

	var best: Table = null
	var best_score := -999.0
	var p := _p()
	for node in get_tree().get_nodes_in_group("table"):
		var t := node as Table
		if t == null or not is_instance_valid(t) or t.is_reserved or t.current_customer != null:
			continue
		var score := 10.0
		if t.is_dirty:
			score -= 8.0 * p["clean_sens"]
		if p["prefer_edge"] and t.global_position.x < 110.0:
			score += 3.0
		score -= global_position.distance_to(t.global_position) * 0.01
		if score > best_score:
			best_score = score
			best = t
	return best

func _drain_patience(delta: float, mult: float) -> void:
	patience -= delta * mult
	patience_bar.value = clampf((patience / max_patience) * 100.0, 0.0, 100.0)
	if patience <= max_patience * 0.35 and not _saw_dirty:
		mood_label.text = "..."
	if patience <= 0.0:
		mood_label.text = "!"
		AudioDirector.play_sfx_id("customer-unhappy", 0.04)
		var penalty := 1.0 if personality_id == "food_critic" else 1.5
		Rating.add_review(penalty)
		FX.play_sheet_once(get_parent(), "impact_ring_ember", global_position + Vector2(0, -8))
		if target_table != null:
			target_table.fail_order()
		_set_state(State.LEAVING)

func start_eating(quality: String = "good") -> void:
	_last_quality = quality
	patience_bar.visible = false
	_set_state(State.EATING)
	if profile != null and profile.story_line != "":
		if not Journal.has_entry(profile.id):
			var dlg := get_tree().current_scene.get_node_or_null("DialogueBox")
			if dlg != null:
				dlg.show_dialogue([{
					"speaker": profile.display_name,
					"text": profile.story_line,
					"portrait": profile.portrait,
					"tint": profile.outfit_color,
				}])
			Journal.add_entry(profile.id, profile.display_name, profile.story_line)
	mood_label.text = "YUM"
	FX.play_sheet_once(get_parent(), "heal_plus_ember", global_position + Vector2(0, -10))

func get_tip_multiplier() -> float:
	return _p()["tip"]

func _set_state(s: State) -> void:
	state = s
	_state_timer = 0.0
	if s == State.LEAVING:
		patience_bar.visible = false
		mood_label.text = ""

func _p() -> Dictionary:
	return PERSONALITIES.get(personality_id, PERSONALITIES["office_worker"])
