class_name PropCatalog
extends RefCounted

const DINER_ATLAS := "res://assets/sprites/environments/diner_50s/50sdiner_set_withshadow.png"
const PRO_ATLAS := "res://assets/sprites/environments/professional_kitchen/professional_kitchen_withshadows.png"
const CAFE_DIR := "res://assets/sprites/food/cute_cafe_32x32/"
const BAR_DIR := "res://assets/sprites/food/bar_and_cafe_items/"
const COOK_DIR := "res://assets/sprites/food/slopbot_cooking/"

static func build_all(table_scene: PackedScene, stove_scene: PackedScene) -> Array[PropData]:
	var list: Array[PropData] = []
	
	list.append(_make("diner_table", "Diner Table", PropData.Category.SEATING, 40, Vector2i(1, 1),
		load(COOK_DIR + "tiles/counter.png"), table_scene, 2, 1))
	list.append(_make("diner_stove", "Diner Stove", PropData.Category.KITCHEN, 60, Vector2i(1, 1),
		load(COOK_DIR + "tiles/stove.png"), stove_scene, 1, 1))
	
	var cook_props := [
		["kitchen_sink", "Sink", PropData.Category.KITCHEN, 45, "tiles/sink.png", 1, 1, true],
		["prep_counter", "Counter", PropData.Category.KITCHEN, 20, "tiles/counter.png", 1, 1, true],
		["cutting_board", "Prep Board", PropData.Category.KITCHEN, 18, "tools/cutting_board.png", 1, 1, false],
		["recipe_stand", "Recipe Book", PropData.Category.DECOR, 30, "tools/recipe_book.png", 4, 1, false],
		["pot_decor", "Cooking Pot", PropData.Category.KITCHEN, 15, "tools/pot.png", 1, 1, false],
		["pan_decor", "Frying Pan", PropData.Category.KITCHEN, 15, "tools/pan.png", 1, 1, false],
	]
	for d in cook_props:
		var path: String = BAR_DIR + d[4]
		if ResourceLoader.exists(path):
			list.append(_make(d[0], d[1], d[2], d[3], Vector2i(1, 1), load(path), null, d[5], d[6], d[7]))

	
	var bar_props := [
		["coffee_pot_1", "Coffee Pot", PropData.Category.DRINKS, 35, "Coffe Pot Machine 1.png", 2, 1],
		["coffee_pot_2", "Coffee Pot II", PropData.Category.DRINKS, 40, "Coffe Pot Machine 2.png", 3, 1],
		["espresso_1", "Espresso I", PropData.Category.DRINKS, 75, "Espresso Machine 1.png", 4, 2],
		["espresso_2", "Espresso II", PropData.Category.DRINKS, 90, "Espresso Machine 2.png", 5, 2],
		["blender_1", "Blender", PropData.Category.DRINKS, 55, "Blender 1.png", 2, 2],
		["drink_1", "Cocktail Set", PropData.Category.DRINKS, 25, "Drink 1.png", 3, 1],
		["drink_2", "Berry Drink", PropData.Category.DRINKS, 25, "Drink 2.png", 3, 2],
		["drink_3", "Soda Set", PropData.Category.DRINKS, 20, "Drink 3.png", 2, 1],
		["cup_1", "Cafe Cup", PropData.Category.DECOR, 10, "Cup 1.png", 1, 1],
		["glass_1", "Glassware", PropData.Category.DECOR, 15, "Glass 1.png", 2, 1],
	]
	for d in bar_props:
		var path: String = BAR_DIR + d[4]
		if ResourceLoader.exists(path):
			list.append(_make(d[0], d[1], d[2], d[3], Vector2i(1, 1), load(path), null, d[5], d[6], false))
	
	for i in range(1, 26):
		var path := "%sCuteCafeFree%d.png" % [CAFE_DIR, i]
		if ResourceLoader.exists(path):
			list.append(_make("cute_face_%d" % i, "Cafe Item %d" % i, PropData.Category.DECOR,
				25 + (i % 4) * 10, Vector2i(1, 1), load(path), null, 2 + (i % 3), 1 if i <= 10 else 2, false))
	
	if ResourceLoader.exists(DINER_ATLAS):
		var diner_tex: Texture2D = load(DINER_ATLAS)
		list.append(_make("diner_booth_red", "Red Booth", PropData.Category.SEATING, 65, Vector2i(2, 1),
			_slice(diner_tex, 0, 0, 2, 1), table_scene, 4, 1, true))
		list.append(_make("diner_sofa", "Diner Sofa", PropData.Category.SEATING, 55, Vector2i(2, 1),
			_slice(diner_tex, 0, 2, 2, 1), null, 5, 1, true))
			
	if ResourceLoader.exists(PRO_ATLAS):
		var pro_tex: Texture2D = load(PRO_ATLAS)
		list.append(_make("pro_range", "Pro Range", PropData.Category.KITCHEN, 140, Vector2i(2, 1),
			_slice(pro_tex, 0, 0, 2, 1), stove_scene, 3, 3, true))
	return list

static func _slice(atlas: Texture2D, tile_x: int, tile_y: int, tiles_w: int, tiles_h: int) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = atlas
	at.region = Rect2(tile_x * 16, tile_y * 16, tiles_w * 16, tiles_h * 16)
	return at

static func _make(
	id: String,
	display_name: String,
	category: PropData.Category,
	cost: int, 
	footprint: Vector2i,
	texture: Texture2D,
	scene: PackedScene,
	atmosphere: int,
	unlock_stage: int,
	blocks_walk: bool = true
) -> PropData:
	var p := PropData.new()
	p.id = id
	p.display_name = display_name
	p.category = category
	p.cost = cost
	p.footprint = footprint
	p.texture = texture
	p.scene = scene
	p.atmosphere = atmosphere
	p.unlock_stage = unlock_stage
	p.blocks_walk = blocks_walk
	return p
	
