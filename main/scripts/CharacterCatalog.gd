class_name CharacterCatalog
extends RefCounted

const PORTRAIT_SHEET := "res://assets/sprites/characters/portraits/Pixelart Study - Expression Sheet - Profile - 32x32.png"


static func build_extras() -> Array[CharacterProfile]:
	var list: Array[CharacterProfile] = []
	var tex: Texture2D = load(PORTRAIT_SHEET) if ResourceLoader.exists(PORTRAIT_SHEET) else null

	var defs := [
		["arthur", "Arthur", Color(0.75, 0.85, 0.7), "bacon_plate", 0,
			"I used to run the bakery next to the station. We baked extra rolls for the 11:45 passengers every Friday."],
		["clara", "Clara", Color(0.95, 0.8, 0.55), "apple_pie", 1,
			"Your grandmother knew the conductor personally. She left the porch light on until sunrise that night."],
		["dev", "Dev", Color(0.65, 0.75, 0.95), "espresso_shot", 2,
			"The rail signal box down by the underpass still clicks every midnight. Nobody ever turned it off."],
		["nora", "Nora", Color(0.9, 0.68, 0.82), "cheesecake", 3,
			"People left town after the train stopped, sure — but the diner staying open is why I moved back."],
		["harold", "Harold", Color(0.82, 0.74, 0.62), "classic_burger", 0,
			"I was the night watchman. I swear I saw a single lantern swinging past the old bridge at 11:52."],
		["juno", "Juno", Color(0.62, 0.9, 0.85), "waffle", 1,
			"I found a brass station key tucked behind the diner's fuse box when your grandma let me help clean up."],
	]

	for d in defs:
		var c := CharacterProfile.new()
		c.id = d[0]
		c.display_name = d[1]
		c.outfit_color = d[2]
		c.favorite_recipe_id = d[3]
		c.story_line = d[5]
		if tex != null:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(d[4] * 32, 0, 32, 32)
			c.portrait = at
		list.append(c)

	return list
