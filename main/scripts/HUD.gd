extends CanvasLayer

@onready var money_label: Label = %MoneyLabel
@onready var time_label: Label = %TimeLabel
@onready var rating_label: Label = %RatingLabel
@onready var shift_button: Button = %ShiftButton

const PHASE_NAMES := ["PREP", "SERVICE", "CLOSED"]

func _ready() -> void:
	Economy.money_changed.connect(_on_money_changed)
	GameClock.time_updated.connect(_on_time_updated)
	GameClock.phase_changed.connect(_on_phase_changed)
	Rating.rating_changed.connect(_on_rating_changed)
	shift_button.pressed.connect(_on_shift_button_pressed)

	money_label.text = "$%d" % Economy.money
	rating_label.text = "%.1f STARS" % Rating.stars
	_on_time_updated(GameClock.day, GameClock.hour, GameClock.minute)
	_on_phase_changed(PHASE_NAMES[GameClock.phase])

func _on_money_changed(new_balance: int, _delta: int) -> void:
	money_label.text = "$%d" % new_balance

func _on_time_updated(day: int, hour: int, minute: int) -> void:
	var ampm := "AM" if hour < 12 else "PM"
	var display_hr := hour % 12
	if display_hr == 0:
		display_hr = 12
	time_label.text = "DAY %d  %02d:%02d%s" % [day, display_hr, minute, ampm]

func _on_phase_changed(new_phase: String) -> void:
	if new_phase == "PREP":
		shift_button.text = "Open Diner"
		shift_button.disabled = false
	elif new_phase == "SERVICE":
		shift_button.text = "Close Diner"
		shift_button.disabled = false
	else:
		shift_button.text = "Closed"
		shift_button.disabled = true

func _on_rating_changed(new_stars: float, _new_rep: int) -> void:
	rating_label.text = "%.1f STARS" % new_stars

func _on_shift_button_pressed() -> void:
	if GameClock.phase == GameClock.Phase.PREP:
		GameClock.start_service()
	elif GameClock.phase == GameClock.Phase.SERVICE:
		GameClock.close_restaurant()
