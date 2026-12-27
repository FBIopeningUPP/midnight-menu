class_name RecipeCatalog
extends RefCounted

const DISH_DIR := "res://assets/sprites/food/ghostpixells_dishes/"

static func build_extras() -> Array[Recipe]:
	var list: Array[Recipe] = []
	var defs := [
		["apple_pie", "Apple Pie", "desserts", "stove", 3.5, 16, "06_apple_pie_dish.png", { "bun": 1 }],
		["fresh_bread", "Warm Bread", "breakfast", "stove", 2.0, 9, "08_bread_dish.png", { "bun": 1 }],
		["baguette", "Baguette", "sandwiches", "stove", 2.2, 11, "10_baguette_dish.png", { "bun": 1 }],
		["bacon_plate", "Bacon Plate", "breakfast", "stove", 2.4, 13, "14_bacon_dish.png", { "patty": 1 }],
		["classic_burger", "Classic Burger", "burgers", "stove", 3.0, 15, "16_burger_dish.png", { "bun": 1, "patty": 1 }],
		["burrito", "Burrito", "snacks", "stove", 3.2, 17, "19_burrito_dish.png", { "bun": 1, "patty": 1 }],
		["bagel", "Toasted Bagel", "breakfast", "stove", 1.8, 8, "21_bagel_dish.png", { "bun": 1 }],
		["cheesecake", "Cheesecake", "desserts", "stove", 3.8, 20, "23_cheesecake_dish.png", { "bun": 1 }],
		["chocolate_tart", "Choc Tart", "desserts", "stove", 3.0, 18, "27_chocolate_dish.png", { "coffee_beans": 1 }],
		["taco", "Street Taco", "snacks", "stove", 2.6, 14, "100_taco_dish.png", { "patty": 1 }],
		["waffle", "Golden Waffle", "breakfast", "stove", 2.5, 12, "102_waffle_dish.png", { "bun": 1 }],
	]
	
	for d in defs:
		var path: String = DISH_DIR + d[6]
		if not ResourceLoader.exists(path):
			continue
		var r := Recipe.new()
		r.id = d[0]
		r.display_name = d[1]
		r.category = d[2]
		r.station = d[3]
		r.cook_time = d[4]
		r.price = d[5]
		r.sprite = load(path)
		r.ingredients = d[7]
		list.append(r)
	return list
