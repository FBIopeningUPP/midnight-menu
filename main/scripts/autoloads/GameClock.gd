extends Node

signal time_updated(day: int, hour: int, minute: int)
signal phase_changed(new_phase: String)
signal day_ended(day: int)

enum Phase {PREP, SERVICE, CLOSED}

var day: int = 1
var hour: int = 0
var minute: int = 0
var phase: Phase = Phase.PREP
var midnight_special_id: String = ""
var mins_per_sec: float = 2
var paused: bool = false

var _timer: float = 0

func _process(delta: float) -> void:
	if paused or phase != Phase.SERVICE:
		return
	_timer += delta * mins_per_sec
	if _timer >= 1:
		var add_mins := int(_timer)
		_timer -= add_mins
		_tick_minutes(add_mins)

func start_service() -> void:
	phase = Phase.SERVICE
	hour = 17
	minute = 0
	phase_changed.emit("SERVICE")
	time_updated.emit(day, hour, minute)
	midnight_special_id = ""

func close_restaurant() -> void:
	phase = Phase.CLOSED
	phase_changed.emit("CLOSED")
	day_ended.emit(day)

func next_day() -> void:
	day += 1
	hour = 8
	minute = 0
	phase = Phase.PREP
	phase_changed.emit("PREP")
	time_updated.emit(day, hour, minute)
	midnight_special_id = ""

func _tick_minutes(amount: int) -> void:
	minute += amount
	while minute >= 60:
		minute -= 60
		hour += 1
		if hour >= 24:
			hour = 0
	time_updated.emit(day, hour, minute)
	if hour == 2 and phase == Phase.SERVICE:
		close_restaurant()
