class_name DinerStats
extends Node

const BASE_PERFECT_WINDOW := 1.9

const FLOOR_STYLES := [
	Color(1, 1, 1),
	Color(1, 0.9, 0.78),
	Color(0.82, 0.9, 0.95),
	Color(0.95, 0.5, 0.9),
]
const FLOOR_STYLE_NAMES := ["Classic", "Warm", "Kitchen", "Evening"]

static func get_total_atmosphere(placed: Array[Dictionary]) -> int:
	var total := 0
	for entry in placed:
		var prop: PropData = entry["prop"]
		total += prop.atmosphere
	return total
	
static func get_kitchen_bonuses(placed: Array[Dictionary]) -> Dictionary:
	var speed_bonus := 0
	var perfect_bonus := 0
	var has_pro_range := false
	
	for entry in placed:
		var id: String = entry["prop"].id
		if id.begins_with("espresso_") or id.begins_with("coffee_pot_"):
			speed_bonus += 0.1
		elif id == "cutting_board":
			perfect_bonus += 0.8
		elif id == "pro_range":
			has_pro_range = true
	
	return {
		"speed_mult": 1 - minf(speed_bonus, 0.4),
		"perfect_window": BASE_PERFECT_WINDOW + minf(perfect_bonus, 2.4),
		"value_mult": 1.2 if has_pro_range else 1,
	}
