extends CanvasModulate

@export var morning_color: Color = Color(0.92, 0.88, 0.8)
@export var evening_color: Color = Color(0.88, 0.72, 0.58)
@export var midnight_color: Color = Color(0.5, 0.56, 0.78)

func _ready() -> void:
	GameClock.time_updated.connect(_on_time_updated)
	_on_time_updated(GameClock.day, GameClock.hour, GameClock.minute)

func _on_time_updated(_day: int, hour: int, _minute: int) -> void:
	if hour >= 6 and hour < 17:
		color = morning_color
	elif hour >= 17 and hour < 21:
		color = evening_color
	else:
		color = midnight_color
