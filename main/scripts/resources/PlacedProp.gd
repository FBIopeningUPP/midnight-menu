class_name PlacedProp
extends RefCounted

var node: Node
var prop: PropData
var origin: Vector2i
var cells: Array[Vector2i] = []
var flip_h: bool = false

func _init(p_node: Node2D, p_prop: PropData, p_origin: Vector2i, p_cells: Array[Vector2i], p_flip: bool) -> void:
	node = p_node
	prop = p_prop
	origin = p_origin
	cells = p_cells
	flip_h = p_flip
