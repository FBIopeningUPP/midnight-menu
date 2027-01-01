class_name RoomController
extends Node

const CELL_SIZE := 16

func resize(room: Node2D, bounds: Rect2i) -> void:
	var origin := Vector2(bounds.position) * CELL_SIZE
	var w := bounds.size.x * CELL_SIZE
	var h := bounds.size.y * CELL_SIZE
	var floor_node := room.get_node_or_null("Floor") as Sprite2D
	if floor_node != null:
		floor_node.position = origin
		floor_node.region_rect = Rect2(Vector2.ZERO, Vector2(w, h))
	var cam := room.get_node_or_null("Player/Camera2D") as Camera2D
	if cam:
		cam.limit_left = bounds.position.x * CELL_SIZE
		cam.limit_top = bounds.position.y * CELL_SIZE
		cam.limit_right = bounds.end.x * CELL_SIZE
		cam.limit_bottom = bounds.end.y * CELL_SIZE
	var wall_top := room.get_node_or_null("WallTop") as Sprite2D
	if wall_top:
		wall_top.position = origin
		wall_top.region_rect = Rect2(0, 0, w, 16)
	var wall_bottom := room.get_node_or_null("WallBottom") as Sprite2D
	if wall_bottom:
		wall_bottom.position = origin + Vector2(0, h - 16)
		wall_bottom.region_rect = Rect2(0, 0, w, 16)
	var wall_left := room.get_node_or_null("WallLeft") as Sprite2D
	if wall_left:
		wall_left.position = origin
		wall_left.region_rect = Rect2(0, 0, 16, h)
	var wall_right := room.get_node_or_null("WallRight") as Sprite2D
	if wall_right:
		wall_right.position = origin + Vector2(w - 16, 0)
		wall_right.region_rect = Rect2(0, 0, 16, h)
	var walls := room.get_node_or_null("Walls")
	if walls != null:
		_resize_wall(walls.get_node_or_null("TopWall"), origin + Vector2(w * 0.5, 8), Vector2(w, 16))
		_resize_wall(walls.get_node_or_null("BottomWall"), origin + Vector2(w * 0.5, h - 8), Vector2(w, 16))
		_resize_wall(walls.get_node_or_null("LeftWall"), origin + Vector2(8, h * 0.5), Vector2(16, h))
		_resize_wall(walls.get_node_or_null("RightWall"), origin + Vector2(w - 8, h * 0.5), Vector2(16, h))
	var door := room.get_node_or_null("DoorTrigger") as Node2D
	if door != null:
		door.position = origin + Vector2(w * 0.5, h - 24)
	var door_spawn := room.get_node_or_null("DoorSpawn") as Node2D
	if door_spawn != null:
		door_spawn.position = origin + Vector2(w * 0.5, h - 24)

func _resize_wall(shape_node: CollisionShape2D, new_position: Vector2, new_size: Vector2) -> void:
	if shape_node == null or not (shape_node.shape is RectangleShape2D):
		return
	var rect: RectangleShape2D = shape_node.shape.duplicate()
	rect.size = new_size
	shape_node.shape = rect
	shape_node.position = new_position
