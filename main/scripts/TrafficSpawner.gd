extends Node2D

const MAP_W := 544.0
const MAP_H := 352.0
const PAD := 56.0

@onready var street_map: Node2D = $"../StreetMap"

var _cars: Array[Dictionary] = []


func _ready() -> void:
	call_deferred("_collect_road_cars")


func _collect_road_cars() -> void:
	if street_map == null:
		return
	var objs := street_map.get_node_or_null("Objects")
	var shadows := street_map.get_node_or_null("Shadows")
	if objs == null:
		return

	var car_types := ["car_sedan", "car_hatch", "car_taxi", "van"]
	for node in objs.get_children():
		if not node is Node2D:
			continue
		var is_car := false
		for t in car_types:
			if node.name.begins_with(t):
				is_car = true
				break
		if not is_car:
			continue

		var p: Vector2 = node.position
		var vel := Vector2.ZERO

		if absf(p.y - 184.0) < 4.0:
			vel = Vector2(-50.0, 0.0)
		elif absf(p.y - 214.0) < 4.0:
			vel = Vector2(54.0, 0.0)
		elif absf(p.x - 290.0) < 4.0:
			vel = Vector2(0.0, 44.0)
		elif absf(p.x - 322.0) < 4.0:
			vel = Vector2(0.0, -44.0)
		else:
			continue

		for child in node.get_children():
			if child is StaticBody2D:
				child.collision_layer = 0
				child.collision_mask = 0

		var shadow := _find_matching_shadow(shadows, p)
		var shadow_offset := Vector2.ZERO
		if shadow != null:
			shadow_offset = shadow.position - p

		_cars.append({
			"node": node,
			"shadow": shadow,
			"shadow_offset": shadow_offset,
			"vel": vel,
		})

func _find_matching_shadow(shadows: Node, car_pos: Vector2) -> Node2D:
	if shadows == null:
		return null
	var best: Node2D = null
	var best_dist := 48.0
	for s in shadows.get_children():
		if not (s is Node2D):
			continue
		var d := absf(s.position.x - car_pos.x) + absf(s.position.y - (car_pos.y - 16.0))
		if d < best_dist:
			best_dist = d
			best = s
	return best


func _process(delta: float) -> void:
	for car in _cars:
		var node: Node2D = car["node"]
		if not is_instance_valid(node):
			continue
		var vel: Vector2 = car["vel"]
		node.position += vel * delta
		
		if vel.x > 0 and node.position.x > MAP_W + PAD:
			node.position.x = -PAD
		elif vel.x < 0 and node.position.x < -PAD:
			node.position.x = MAP_W + PAD
		elif vel.y > 0 and node.position.y > MAP_H + PAD:
			node.position.y = -PAD
		elif vel.y < 0 and node.position.y < -PAD:
			node.position.y = MAP_H + PAD
			
		var shadow: Node2D = car["shadow"]
		if shadow != null and is_instance_valid(shadow):
			shadow.position = node.position + car["shadow_offset"]
