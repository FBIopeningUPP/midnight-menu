extends Node2D

@export var customer_scene: PackedScene = preload("res://scenes/Customer.tscn")
@export var spawn_interval: float = 5

var _spawn_timer: float = 5

@onready var door_spawn: Marker2D = $DoorSpawn

func _ready() -> void:
	GameClock.day_ended.connect(_on_day_ended)

func _on_day_ended(_day: int) -> void:
	var wages: int = 0
	for child in get_children():
		if child.name.begins_with("Waiter"):
			wages += 15
		elif child.name.begins_with("Chef"):
			wages += 20
	if wages > 0:
		Economy.spend_money(wages, "Staff Wages")

func _process(delta: float) -> void:
	if GameClock.phase != GameClock.Phase.SERVICE:
		return
	_spawn_timer -= delta
	if _spawn_timer <= 0:
		_spawn_timer = spawn_interval
		_try_spawn_customer()

func _try_spawn_customer() -> void:
	var open_table := _find_open_table()
	if open_table == null:
		return
	open_table.is_reserved = true
	var customer := customer_scene.instantiate()
	customer.global_position = door_spawn.global_position
	customer.target_table = open_table
	customer.exit_pos = door_spawn.global_position
	add_child(customer)

func _find_open_table() -> Node2D:
	for child in get_children():
		if child.has_method("seat_customer"):
			if not child.is_reserved and child.current_customer == null:
				return child
	return null
