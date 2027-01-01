extends Node

signal time_updated(day: int, hour: int, minute: int)
signal phase_changed(new_phase: String)
signal day_ended(day: int)

enum Phase {PREP, SERVICE, CLOSED}

const SERVICE_START_HOUR := 17
const PREP_START_HOUR := 8
const SERVICE_DURATION_MINUTES := 9 * 60

var day: int = 1
var hour: int = 0
var minute: int = 0
var phase: Phase = Phase.PREP
var midnight_special_id: String = ""
var mins_per_sec: float = 2.0
var paused: bool = false

var _timer: float = 0.0
var _service_minutes: int = 0


func _process(delta: float) -> void:
	if paused or phase != Phase.SERVICE:
		return
	_timer += delta * maxf(mins_per_sec, 0.1)
	if _timer >= 1.0:
		var add_mins := int(_timer)
		_timer -= add_mins
		_tick_minutes(add_mins)


func start_service() -> void:
	if phase == Phase.SERVICE:
		return
	phase = Phase.SERVICE
	hour = SERVICE_START_HOUR
	minute = 0
	_timer = 0.0
	_service_minutes = 0
	midnight_special_id = ""
	phase_changed.emit("SERVICE")
	time_updated.emit(day, hour, minute)


func close_restaurant() -> void:
	if phase == Phase.CLOSED:
		return
	phase = Phase.CLOSED
	_timer = 0.0
	phase_changed.emit("CLOSED")
	day_ended.emit(day)


func next_day() -> void:
	day += 1
	hour = PREP_START_HOUR
	minute = 0
	phase = Phase.PREP
	midnight_special_id = ""
	_timer = 0.0
	_service_minutes = 0
	phase_changed.emit("PREP")
	time_updated.emit(day, hour, minute)


func reset_new_game() -> void:
	day = 1
	hour = PREP_START_HOUR
	minute = 0
	phase = Phase.PREP
	midnight_special_id = ""
	paused = false
	_timer = 0.0
	_service_minutes = 0
	phase_changed.emit("PREP")
	time_updated.emit(day, hour, minute)


func set_paused(value: bool) -> void:
	paused = value


func restore_state(saved_day: int, saved_hour: int, saved_minute: int, saved_phase: int) -> void:
	day = maxi(1, saved_day)
	hour = clampi(saved_hour, 0, 23)
	minute = clampi(saved_minute, 0, 59)
	var phase_index := clampi(saved_phase, 0, 2)
	phase = [Phase.PREP, Phase.SERVICE, Phase.CLOSED][phase_index]
	_timer = 0.0
	# Rebuild elapsed service minutes so a restored shift still closes on time.
	if phase == Phase.SERVICE:
		var service_start := SERVICE_START_HOUR * 60
		var now_minutes := hour * 60 + minute
		_service_minutes = (now_minutes - service_start + 1440) % 1440
	else:
		_service_minutes = 0
	phase_changed.emit(["PREP", "SERVICE", "CLOSED"][phase_index])
	time_updated.emit(day, hour, minute)


func _tick_minutes(amount: int) -> void:
	if amount <= 0:
		return
	minute += amount
	while minute >= 60:
		minute -= 60
		hour += 1
		if hour >= 24:
			hour = 0
	time_updated.emit(day, hour, minute)

	if phase == Phase.SERVICE:
		_service_minutes += amount
		if _service_minutes >= SERVICE_DURATION_MINUTES:
			close_restaurant()
