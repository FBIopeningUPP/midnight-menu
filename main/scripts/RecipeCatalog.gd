class_name RecipeCatalog
extends RefCounted

const DISH_DIR := "res://assets/sprites/food/ghostpixxells_dishes/"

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
		["cookies", "Warm Cookies", "desserts", "stove", 2.0, 10, "29_cookies_dish.png", { "bun": 1 }],
		["chocolate_cake", "Choc Cake", "cakes", "stove", 4.0, 22, "31_chocolatecake_dish.png", { "coffee_beans": 1, "bun": 1 }],
		["curry", "Night Curry", "rice", "stove", 3.8, 21, "33_curry_dish.png", { "patty": 1, "potato": 1 }],
		["donut", "Glazed Donut", "desserts", "stove", 2.0, 9, "35_donut_dish.png", { "bun": 1 }],
		["dumplings", "Dumplings", "asian", "stove", 3.2, 18, "37_dumplings_dish.png", { "patty": 1 }],
		["fried_egg", "Sunny Egg", "breakfast", "stove", 1.6, 8, "39_friedegg_dish.png", { "bun": 1 }],
		["egg_tart", "Egg Tart", "desserts", "stove", 2.4, 12, "43_eggtart_dish.png", { "bun": 1 }],
		["garlic_bread", "Garlic Bread", "snacks", "stove", 2.0, 10, "49_garlicbread_dish.png", { "bun": 1 }],
		["hotdog", "Diner Hotdog", "sandwiches", "stove", 2.5, 13, "56_hotdog_dish.png", { "bun": 1, "patty": 1 }],
		["lemon_pie", "Lemon Pie", "desserts", "stove", 3.4, 17, "64_lemonpie_dish.png", { "bun": 1 }],
		["mac_n_cheese", "Mac & Cheese", "pasta", "stove", 3.2, 16, "68_macncheese_dish.png", { "potato": 1 }],
		["meatballs", "Meatballs", "pasta", "stove", 3.5, 19, "70_meatball_dish.png", { "patty": 1 }],
		["nachos", "Loaded Nachos", "snacks", "stove", 2.6, 15, "72_nacho_dish.png", { "potato": 1 }],
		["omelet", "Cheese Omelet", "breakfast", "stove", 2.2, 12, "74_omlet_dish.png", { "bun": 1 }],
		["pudding", "Custard Pudding", "desserts", "stove", 2.8, 14, "76_pudding_dish.png", { "coffee_beans": 1 }],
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
