class_name PropData
extends Resource

enum Category {SEATING, KITCHEN, DRINKS, DECOR, FLOOR}

@export var id: String = ""
@export var display_name: String = ""
@export var category: Category = Category.DECOR
@export var cost: int = 20
@export var footprint: Vector2i = Vector2i(1, 1)
@export var texture: Texture2D = null
@export var scene: PackedScene = null
@export var atmosphere: int = 0
@export var unlock_stage: int = 1
@export var can_flip: bool = true
@export var blocks_walk: bool = true
@export var collider_size: Vector2 = Vector2(14, 14)
@export var collider_offset: Vector2 = Vector2.ZERO
