class_name BuildOverlay
extends Node2D

var manager: BuildManager = null

func _draw() -> void:
	if manager == null or not manager.build_mode:
		return
	var cell := BuildManager.CELL_SIZE
	var line_color := Color(1, 1, 1, 0.12)
	var buildable := manager.room_bounds.grow(-1)
	var min_x := buildable.position.x * cell
	var max_x := buildable.end.x * cell
	var min_y := buildable.position.y * cell
	var max_y := buildable.end.y * cell

	for x in range(buildable.position.x, buildable.end.x + 1):
		draw_line(Vector2(x * cell, min_y), Vector2(x * cell, max_y), line_color)
	for y in range(buildable.position.y, buildable.end.y + 1):
		draw_line(Vector2(min_x, y * cell), Vector2(max_x, y * cell), line_color)

	if manager.mode == BuildManager.Mode.SELL or (manager.mode == BuildManager.Mode.MOVE and manager._moving_entry == null):
		var col := Color(1, 0.3, 0.3, 0.35) if manager.mode == BuildManager.Mode.SELL else Color(0.4, 0.8, 1, 0.35)
		var rect := Rect2(Vector2(manager._hover_cell) * cell, Vector2(cell, cell))
		draw_rect(rect, col, true)
