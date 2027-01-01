class_name RoomVisuals
extends Node

const CELL_SIZE := 16

var floor_style_idx: int = 0

func set_floor_style(room: Node2D, index: int) -> void:
	floor_style_idx = posmod(index, DinerStats.FLOOR_STYLES.size())
	var floor_node := room.get_node_or_null("Floor") as Sprite2D
	if floor_node != null:
		floor_node.modulate = DinerStats.FLOOR_STYLES[floor_style_idx]

func zoom_camera(room: Node2D, active: bool, bounds: Rect2i) -> void:
	var cam := room.get_node_or_null("Player/Camera2D") as Camera2D
	if cam == null:
		return
	var target_zoom := Vector2(1.6, 1.6)
	if active:
		var vp := room.get_viewport().get_visible_rect().size
		var room_px := Vector2(bounds.size) * CELL_SIZE
		var fit_zoom := maxf(vp.x / room_px.x, vp.y / room_px.y)
		target_zoom = Vector2(fit_zoom, fit_zoom)
	var tw := room.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(cam, "zoom", target_zoom, 0.25)
