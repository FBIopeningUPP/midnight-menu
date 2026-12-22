extends Node2D

@export var table_scene: PackedScene = preload("res://scenes/Table.tscn")
@export var stove_scene: PackedScene = preload("res://scenes/Stove.tscn")
@export var menu_recipes: Array[Recipe] = []

var build_mode: bool = false
var selected_idx: int = 0

var _ghost: Sprite2D

func _ready() -> void:
	_ghost = Sprite2D.new()
	_ghost.modulate = Color(0.5 , 1, 0.5, 0.6)
	_ghost.visible = false
	add_child(_ghost)
	_update_ghost_texture()

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("toggle_build"):
		build_mode = not build_mode
		_ghost.visible = build_mode
	if not build_mode:
		return
	if Input.is_action_just_pressed("build_switch"):
		selected_idx = (selected_idx + 1) % 2
		_update_ghost_texture()
	var mouse_pos := get_global_mouse_position()
	_ghost.global_position = mouse_pos.snapped(Vector2(16, 16))
	if Input.is_action_just_pressed("build_place"):
		_try_place(_ghost.global_position)

func _try_place(pos: Vector2) -> void:
	var cost := 40 if selected_idx == 0 else 60
	var label := "Built Table" if selected_idx == 0 else "Built Stove"
	if not Economy.spend_money(cost, label):
		return
	var obj: Node2D
	if selected_idx == 0:
		obj = table_scene.instantiate()
		obj.menu_recipes = menu_recipes
	else:
		obj = stove_scene.instantiate()
		obj.recipes = menu_recipes
	obj.global_position = pos
	get_parent().add_child(obj)

func _update_ghost_texture() -> void:
	if selected_idx == 0:
		_ghost.texture = preload("res://assets/sprites/food/slopbot_cooking/tiles/counter.png")
	else:
		_ghost.texture = preload("res://assets/sprites/food/slopbot_cooking/tiles/stove.png")
