extends Node2D

@onready var street_map: Node2D = $StreetMap
@onready var player: Node2D = $Player

func _ready() -> void:
	AudioDirector.play_music_id("06_rain_window")
	AudioDirector.play_sfx_id("door-bell", 0.03)

func _process(delta: float) -> void:
	if street_map == null or not ("doors" in street_map):
		return
	for door in street_map.doors:
		if not (door is Node2D):
			continue
		var door_pos: Vector2 = street_map.door_center(door)
		var is_near := player.global_position.distance_to(door_pos) < 28
		var was_open: bool = door.get_meta("is_open", false)
		if is_near != was_open:
			door.set_meta("is_open", is_near)
			street_map.set_door(door, is_near)
