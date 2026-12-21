class_name Recipe
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var category: String = "burgers"
@export var station: String = "stove"
@export var cook_time: float = 3
@export var price: int = 15

@export var ingredients: Dictionary = {}
@export var sprite: Texture2D = null
