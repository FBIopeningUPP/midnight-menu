extends Actor2D

enum State {WALKING_TO_TABLE, WAITING, EATING, LEAVING}

@export var max_patience: float = 30

var state: State = State.WALKING_TO_TABLE
var target_table: Node2D = null
var exit_pos: Vector2 = Vector2.ZERO
var patience: float = 30
var profile: CharacterProfile = null
@onready var mood_label: Label = $MoodLabel
@onready var patience_bar: ProgressBar = $PatienceBar

func _ready() -> void:
	if profile != null:
		sprite.modulate = profile.outfit_color
		mood_label.text = profile.display_name
	else:
		sprite.modulate = Color.from_hsv(randf(), 0.35, 0.95)
	patience = max_patience
	patience_bar.visible = false
	
	var bm := get_tree().current_scene.get_node_or_null("BuildManager")
	if bm != null and bm.has_method("get_total_atmosphere"):
		var bonus: float = minf(bm.get_total_atmosphere() * 1.5, 30)
		patience += bonus
		max_patience = patience

func _physics_process(delta: float) -> void:
	match state:
		State.WALKING_TO_TABLE:
			if target_table == null:
				return
			move_toward_pos(target_table.global_position + Vector2(0, 14))
			if global_position.distance_to(target_table.global_position + Vector2(0, 14)) < 6:
				state = State.WAITING
				sprite.play("idle")
				patience_bar.visible = true
				target_table.seat_customer(self)
		State.WAITING:
			patience -= delta
			patience_bar.value = (patience / max_patience) * 100.0
			if patience <= 10:
				mood_label.text = "..."
			if patience <= 0:
				mood_label.text = "!"
				AudioDirector.play_sfx_id("customer-unhappy", 0.04)
				Rating.add_review(1)
				FX.play_sheet_once(get_parent(), "impact_ring_ember", global_position + Vector2(0, -8))
				if target_table != null:
					target_table.fail_order()
				leave()
		State.EATING:
			pass
		State.LEAVING:
			move_toward_pos(exit_pos)
			if global_position.distance_to(exit_pos) < 8:
				queue_free()

func start_eating() -> void:
	state = State.EATING
	patience_bar.visible = false
	if profile != null and profile.story_line != "":
		Journal.add_entry(profile.id, profile.display_name, profile.story_line)
		var dlg := get_tree().current_scene.get_node_or_null("DialogueBox")
		if dlg != null:
			dlg.show_dialogue([{
				"speaker": profile.display_name,
				"text": profile.story_line,
				"portrait": profile.portrait,
				"tint": profile.outfit_color,
			}])
	mood_label.text = "YUM"
	FX.play_sheet_once(get_parent(), "heal_plus_ember", global_position + Vector2(0, -10))

func leave() -> void:
	state = State.LEAVING
	patience_bar.visible = false
	mood_label.text = ""
