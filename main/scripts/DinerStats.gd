class_name DinerStats
extends RefCounted

const BASE_PERFECT_WINDOW := 1.9

const FLOOR_STYLES := [
	Color(1, 1, 1),
	Color(1, 0.9, 0.78),
	Color(0.82, 0.9, 0.95),
	Color(0.95, 0.5, 0.9),
]
const FLOOR_STYLE_NAMES := ["Classic", "Warm", "Kitchen", "Evening"]

static func get_total_atmosphere(placed: Array[PlacedProp]) -> int:
	var total := 0
	for entry in placed:
		total += entry.prop.atmosphere
	return total

static func get_kitchen_bonuses(placed: Array[PlacedProp]) -> KitchenBonuses:
	var bonuses := KitchenBonuses.new()
	var speed_bonus := 0
	var perfect_bonus := 0
	var has_pro_range := false
	
	for entry in placed:
		var id: String = entry.prop.id
		if id.begins_with("espresso_") or id.begins_with("coffee_pot_"):
			speed_bonus += 0.18
		elif id == "cutting_board":
			perfect_bonus += 0.8
		elif id == "pro_range":
			has_pro_range = true
	bonuses.speed_mult = 1 - minf(speed_bonus, 0.4)
	bonuses.perfect_window = BASE_PERFECT_WINDOW + minf(perfect_bonus, 2.4)
	bonuses.value_mult = 1.2 if has_pro_range else 1
	return bonuses
