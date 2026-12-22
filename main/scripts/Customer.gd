extends Actor2D

enum State {WALKING_TO_TABLE, WAITING, EATING, LEAVING}

@export var max_patience: float = 30

var state: State = State.WALKING_TO_TABLE
var target_table: Node2D = null
var exit_pos: Vector2 = Vector2.ZERO
var patience: float = 30

@onready var mood_label: Label = $MoodLabel

func _ready() -> void:
	sprite.modulate = Color.from_hsv(randf(), 0.35, 0.95)
	patience = max_patience

func _physics_process(delta: float) -> void:
	match state:
		State.WALKING_TO_TABLE:
			if target_table == null:
				return
			move_toward_pos(target_table.global_position + Vector2(0, 14))
			if global_position.distance_to(target_table.global_position + Vector2(0, 14)) < 6:
				state = State.WAITING
				sprite.play("idle")
				target_table.seat_customer(self)
		State.WAITING:
			patience -= delta
			if patience <= 10:
				mood_label.text = "..."
			if patience <= 0:
				mood_label.text = "!"
				Rating.add_review(1)
				target_table.clear_customer()
				leave()
		State.EATING:
			pass
		State.LEAVING:
			move_toward_pos(exit_pos)
			if global_position.distance_to(exit_pos) < 8:
				queue_free()

func start_eating() -> void:
	state = State.EATING
	mood_label.text = "󰋑"

func leave() -> void:
	state = State.LEAVING
	mood_label.text = ""
