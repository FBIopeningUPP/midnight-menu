class_name BuildManager
extends Node2D

static var instance: BuildManager

signal build_mode_changed(active: bool)
signal mode_changed(new_mode: String)
signal selected_prop_changed(prop: PropData)
signal atmosphere_changed(total: int)
signal floor_style_changed(index: int)

enum Mode {PLACE, MOVE, SELL}

const CELL_SIZE: int = 16
const SELL_REFUND_RATE: float = 0.7
const BASE_PERFECT_WINDOW := 1.8
@export var catalog: Array[PropData] = []
@export var menu_recipes: Array[Recipe] = []
@export var room_bounds: Rect2i = Rect2i(0, 0, 20, 15)

var build_mode: bool = false
var mode: Mode = Mode.PLACE
var selected_idx: int = 0
var flip_h: bool = false

var _occupied: Dictionary = {}
var _placed: Array[Dictionary] = []

var _moving_entry: Dictionary = {}
var _hover_cell: Vector2i = Vector2i.ZERO
var _last_valid: bool = false
var _last_preview_cell: Vector2i = Vector2i(-9999, -9999)
var _last_preview_mode: int = -1

var _ghost: Sprite2D
var _grid_overlay: Node2D

func _ready() -> void:
	instance = self
	_ghost = Sprite2D.new()
	_ghost.visible = false
	_ghost.z_index = 20
	add_child(_ghost)
	
	_grid_overlay = Node2D.new()
	_grid_overlay.visible = false
	_grid_overlay.z_index = 19
	_grid_overlay.draw.connect(_draw_grid)
	add_child(_grid_overlay)
	
	var auto_props := PropCatalog.build_all(
		preload("res://scenes/Table.tscn"),
		preload("res://scenes/Stove.tscn"),
		preload("res://scenes/SalesCounter.tscn")
	)
	for p in auto_props:
		if _find_prop_by_id(p.id) == null:
			catalog.append(p)
	if not catalog.is_empty():
		_update_ghost()
	_register_existing_nodes()
	if not SaveManager.pending_build.is_empty():
		load_save_data(SaveManager.pending_build)
		SaveManager.pending_build = []

func _register_existing_nodes() -> void:
	for group_name in ["table", "stove"]:
		for node in get_tree().get_nodes_in_group(group_name):
			if node is Node2D and node.get_parent() == get_parent():
				var cell := world_to_cell(node.global_position)
				var prop_id := "diner_table" if group_name == "table" else "diner_stove"
				var prop := _find_prop_by_id(prop_id)
				if prop == null:
					continue
				var cells := _footprint_cells(cell, prop.footprint)
				var entry := {
					"node": node,
					"prop": prop,
					"origin": cell,
					"cells": cells,
					"flip_h": false,
				}
				_placed.append(entry)
				for c in cells:
					_occupied[c] = entry
				_fit_prop_colliders(node, prop)

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("toggle_build"):
		set_build_mode(not build_mode)
	if not build_mode:
		return
	
	if Input.is_action_just_pressed("build_move"):
		_set_mode(Mode.MOVE)
	elif Input.is_action_just_pressed("build_sell"):
		_set_mode(Mode.SELL)
	elif Input.is_action_just_pressed("build_cancel"):
		if not _moving_entry.is_empty():
			_cancel_move()
		elif mode != Mode.PLACE:
			_set_mode(Mode.PLACE)
		else:
			set_build_mode(false)
	if Input.is_action_just_pressed("build_flip"):
		flip_h = not flip_h
		_ghost.flip_h = flip_h
	if Input.is_action_just_pressed("build_switch") and mode == Mode.PLACE:
		cycle_prop(1)
	_hover_cell = world_to_cell(get_global_mouse_position())
	_update_preview()
	if Input.is_action_just_pressed("build_place"):
		_handle_click()

func _unhandled_input(event: InputEvent) -> void:
	if not build_mode:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F:
		cycle_floor_style()
		get_viewport().set_input_as_handled()
		return
	if mode != Mode.PLACE:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cycle_prop(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cycle_prop(1)
			
func set_build_mode(active: bool) -> void:
	if not active and not _moving_entry.is_empty():
		_cancel_move()
	build_mode = active
	_ghost.visible = active and mode == Mode.PLACE
	_grid_overlay.visible = active
	_grid_overlay.queue_redraw()
	var cam := get_parent().get_node_or_null("Player/Camera2D") as Camera2D
	if cam:
		var target_zoom := Vector2(1.6, 1.6)
		if active:
			var vp := get_viewport_rect().size
			var room_px := Vector2(room_bounds.size * CELL_SIZE)
			var fit_zoom := maxf(vp.x / room_px.x, vp.y / room_px.y)
			target_zoom = Vector2(fit_zoom, fit_zoom)
		var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(cam, "zoom", target_zoom, 0.25)
	build_mode_changed.emit(active)

func select_prop(index: int) -> void:
	if catalog.is_empty():
		return
	selected_idx = clampi(index, 0, catalog.size() - 1)
	_set_mode(Mode.PLACE)
	_update_ghost()
	selected_prop_changed.emit(catalog[selected_idx])

func cycle_prop(step: int) -> void:
	if catalog.is_empty():
		return
	selected_idx = (selected_idx + step + catalog.size()) % catalog.size()
	_update_ghost()
	selected_prop_changed.emit(catalog[selected_idx])

func get_total_atmosphere() -> int:
	var total := 0
	for entry in _placed:
		var p: PropData = entry["prop"]
		total += p.atmosphere
	return total

func get_kitchen_bonuses() -> Dictionary:
	var speed_bonus := 0.0
	var perfect_bonus := 0.0
	var has_pro_range := false
	
	for entry in _placed:
		var id: String = entry["prop"].id
		if id.begins_with("espresso_") or id.begins_with("coffee_pot_"):
			speed_bonus += 0.10
		elif id == "cutting_board":
			perfect_bonus += 0.8
		elif id == "pro_range":
			has_pro_range = true
	return {
		"speed_mult": 1.0 - minf(speed_bonus, 0.40),
		"perfect_window": 1.8 + minf(perfect_bonus, 2.4),
		"value_mult": 1.2 if has_pro_range else 1.0,
	}

func expand_room(new_bounds: Rect2i) -> void:
	room_bounds = new_bounds
	var origin := Vector2(room_bounds.position) * CELL_SIZE
	var w := room_bounds.size.x * CELL_SIZE
	var h := room_bounds.size.y * CELL_SIZE
	var floor_node := get_parent().get_node_or_null("Floor") as Sprite2D
	if floor_node != null:
		floor_node.position = origin
		floor_node.region_rect = Rect2(Vector2.ZERO, Vector2(w, h))
	var cam := get_parent().get_node_or_null("Player/Camera2D") as Camera2D
	if cam:
		cam.limit_left = room_bounds.position.x * CELL_SIZE
		cam.limit_top = room_bounds.position.y * CELL_SIZE
		cam.limit_right = room_bounds.end.x * CELL_SIZE
		cam.limit_bottom = room_bounds.end.y * CELL_SIZE
	var wall_top := get_parent().get_node_or_null("WallTop") as Sprite2D
	if wall_top:
		wall_top.position = origin
		wall_top.region_rect = Rect2(0, 0, w, 16)
	var wall_bottom := get_parent().get_node_or_null("WallBottom") as Sprite2D
	if wall_bottom:
		wall_bottom.position = origin + Vector2(0, h - 16)
		wall_bottom.region_rect = Rect2(0, 0, w, 16)
	var wall_left := get_parent().get_node_or_null("WallLeft") as Sprite2D
	if wall_left:
		wall_left.position = origin
		wall_left.region_rect = Rect2(0, 0, 16, h)
	var wall_right := get_parent().get_node_or_null("WallRight") as Sprite2D
	if wall_right:
		wall_right.position = origin + Vector2(w - 16, 0)
		wall_right.region_rect = Rect2(0, 0, 16, h)
	var walls := get_parent().get_node_or_null("Walls")
	if walls != null:
		_resize_wall(walls.get_node_or_null("TopWall"), origin + Vector2(w * 0.5, 8), Vector2(w, 16))
		_resize_wall(walls.get_node_or_null("BottomWall"), origin + Vector2(w * 0.5, h - 8), Vector2(w, 16))
		_resize_wall(walls.get_node_or_null("LeftWall"), origin + Vector2(8, h * 0.5), Vector2(16, h))
		_resize_wall(walls.get_node_or_null("RightWall"), origin + Vector2(w - 8, h * 0.5), Vector2(16, h))
	var door := get_parent().get_node_or_null("DoorTrigger") as Node2D
	if door != null:
		door.position = origin + Vector2(w * 0.5, h - 24)
	var door_spawn := get_parent().get_node_or_null("DoorSpawn") as Node2D
	if door_spawn != null:
		door_spawn.position = origin + Vector2(w * 0.5, h - 24)
	_grid_overlay.queue_redraw()

func _resize_wall(shape_node: CollisionShape2D, new_position: Vector2, new_size: Vector2) -> void:
	if shape_node == null or not (shape_node.shape is RectangleShape2D):
		return
	var rect: RectangleShape2D = shape_node.shape.duplicate()
	rect.size = new_size
	shape_node.shape = rect
	shape_node.position = new_position

var floor_style_idx: int = 0
const FLOOR_STYLES := [
	Color(1.0, 1.0, 1.0),     # classic diner checker
	Color(1.0, 0.9, 0.78),    # warm wood/cafe tint
	Color(0.82, 0.9, 0.95),   # crisp pro kitchen slate
	Color(0.95, 0.85, 0.9),   # cozy evening rose
]
const FLOOR_STYLE_NAMES := ["Checker", "Warm", "Slate", "Rose"]

func set_floor_style(index: int) -> void:
	floor_style_idx = posmod(index, FLOOR_STYLES.size())
	var floor_node := get_parent().get_node_or_null("Floor") as Sprite2D
	if floor_node != null:
		floor_node.modulate = FLOOR_STYLES[floor_style_idx]
	floor_style_changed.emit(floor_style_idx)

func cycle_floor_style() -> void:
	set_floor_style(floor_style_idx + 1)

func world_to_cell(world_pos: Vector2) -> Vector2i:
	return Vector2i(floori(world_pos.x / CELL_SIZE), floori(world_pos.y / CELL_SIZE))

func cell_to_world(cell: Vector2i, footprint: Vector2i) -> Vector2:
	return Vector2(
		(cell.x + footprint.x * 0.5) * CELL_SIZE,
		(cell.y + footprint.y * 0.5) * CELL_SIZE
	)

func _set_mode(new_mode: Mode) -> void:
	if not _moving_entry.is_empty() and new_mode != Mode.MOVE:
		_cancel_move()
	mode = new_mode
	_ghost.visible = build_mode and (mode == Mode.PLACE or not _moving_entry.is_empty())
	var label := "PLACE" if mode == Mode.PLACE else ("MOVE" if mode == Mode.MOVE else "SELL")
	mode_changed.emit(label)
	_grid_overlay.queue_redraw()

func _handle_click() -> void:
	match mode:
		Mode.PLACE:
			var prop := _current_prop()
			if prop == null:
				return
			if _can_place(prop, _hover_cell, true):
				_place_prop(prop, _hover_cell, flip_h, true)
		Mode.MOVE:
			if _moving_entry.is_empty():
				if _occupied.has(_hover_cell):
					_pickup_entry(_occupied[_hover_cell])
			else:
				var prop: PropData = _moving_entry["prop"]
				if _can_place(prop, _hover_cell, false):
					_finish_move(_hover_cell)
		Mode.SELL:
			if _occupied.has(_hover_cell):
				_sell_entry(_occupied[_hover_cell])

func _current_prop() -> PropData:
	if catalog.is_empty():
		return null
	return catalog[selected_idx]

func _footprint_cells(origin: Vector2i, footprint: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for x in footprint.x:
		for y in footprint.y:
			cells.append(Vector2i(origin.x + x, origin.y + y))
	return cells

func _can_place(prop: PropData, origin: Vector2i, check_cost: bool) -> bool:
	if prop.unlock_stage > Rating.restaurant_stage:
		return false
	if check_cost and Economy.money < prop.cost:
		return false
	
	var door := get_parent().get_node_or_null("DoorSpawn")
	var door_cell := Vector2i(9999, 9999)
	if door != null:
		door_cell = world_to_cell(door.global_position)
	
	var buildable := room_bounds.grow(-1)
	for c in _footprint_cells(origin, prop.footprint):
		if not buildable.has_point(c):
			return false
		if _occupied.has(c):
			return false
		if c == door_cell:
			return false
	return true

func _place_prop(prop: PropData, origin: Vector2i, flipped: bool, charge: bool) -> Node2D:
	if charge and not Economy.spend_money(prop.cost, "Built " + prop.display_name):
		return null
		
	var node := _spawn_prop_node(prop, flipped)
	node.global_position = cell_to_world(origin, prop.footprint)
	get_parent().add_child(node)
	FX.play_once(get_parent(), "sparkle", node.global_position)
	AudioDirector.play_sfx_id("cup-place", 0.05)
	
	var cells := _footprint_cells(origin, prop.footprint)
	var entry := {
		"node": node,
		"prop": prop,
		"origin": origin,
		"cells": cells,
		"flip_h": flipped,
	}
	_placed.append(entry)
	for c in cells:
		_occupied[c] = entry
	atmosphere_changed.emit(get_total_atmosphere())
	return node

func _spawn_prop_node(prop: PropData, flipped: bool) -> Node2D:
	var node: Node2D
	if prop.scene != null:
		node = prop.scene.instantiate()
		if "menu_recipes" in node:
			node.menu_recipes = menu_recipes
		if "recipes" in node:
			node.recipes = menu_recipes
	else:
		var body := StaticBody2D.new()
		body.collision_layer = 2 if prop.blocks_walk else 0
		body.collision_mask = 0
		var spr := Sprite2D.new()
		spr.texture = prop.texture
		spr.flip_h = flipped
		body.add_child(spr)
		if prop.blocks_walk:
			var col := CollisionShape2D.new()
			var rect := RectangleShape2D.new()
			rect.size = _collider_size_for_prop(prop)
			col.shape = rect
			body.add_child(col)
		node = body
	if node.has_node("Sprite2D"):
		var s: Sprite2D = node.get_node("Sprite2D")
		if prop.texture != null:
			s.texture = prop.texture
		s.flip_h = flipped
	_fit_prop_colliders(node, prop)
	return node

func _collider_size_for_prop(prop: PropData) -> Vector2:
	var max_size := Vector2(prop.footprint) * CELL_SIZE
	var visual_size := prop.texture.get_size() if prop.texture != null else max_size
	var size := Vector2(minf(visual_size.x, max_size.x), minf(visual_size.y, max_size.y)) - Vector2(2, 2)
	return Vector2(maxf(size.x, 6.0), maxf(size.y, 6.0))

func _fit_prop_colliders(node: Node, prop: PropData) -> void:
	if not prop.blocks_walk:
		return
	var size := _collider_size_for_prop(prop)
	for child in node.get_children():
		if child is CollisionShape2D and child.shape is RectangleShape2D:
			var rect: RectangleShape2D = child.shape.duplicate()
			rect.size = size
			child.shape = rect
	var zone := node.get_node_or_null("ServerZone/CollisionShape2D")
	if zone != null and zone.shape is RectangleShape2D:
		var zone_rect: RectangleShape2D = zone.shape.duplicate()
		zone_rect.size = size + Vector2(16, 16)
		zone.shape = zone_rect

func _pickup_entry(entry: Dictionary) -> void:
	_moving_entry = entry
	for c in entry["cells"]:
		_occupied.erase(c)
	entry["node"].visible = false
	_grid_overlay.queue_redraw()
	flip_h = entry["flip_h"]
	_ghost.texture = entry["prop"].texture
	_ghost.flip_h = flip_h
	_ghost.visible = true

func _finish_move(new_origin: Vector2i) -> void:
	var prop: PropData = _moving_entry["prop"]
	var node: Node2D = _moving_entry["node"]
	var new_cells := _footprint_cells(new_origin, prop.footprint)
	
	node.global_position = cell_to_world(new_origin, prop.footprint)
	node.visible = true
	if node.has_node("Sprite2D"):
		node.get_node("Sprite2D").flip_h = flip_h
	
	_moving_entry["origin"] = new_origin
	_moving_entry["cells"] = new_cells
	_moving_entry["flip_h"] = flip_h
	for c in new_cells:
		_occupied[c] = _moving_entry
	
	_moving_entry = {}
	_ghost.visible = false
	_grid_overlay.queue_redraw()

func _cancel_move() -> void:
	if _moving_entry.is_empty():
		return
	var node: Node2D = _moving_entry["node"]
	node.visible = true
	for c in _moving_entry["cells"]:
		_occupied[c] = _moving_entry
	_moving_entry = {}
	_ghost.visible = false
	_grid_overlay.queue_redraw()

func _sell_entry(entry: Dictionary) -> void:
	var prop: PropData = entry["prop"]
	for c in entry["cells"]:
		_occupied.erase(c)
	_placed.erase(entry)
	entry["node"].queue_free()
	FX.play_sheet_once(get_parent(), "dash_dust_mono", entry["node"].global_position)
	AudioDirector.play_sfx_id("coins", 0.05)
	
	var refund := int(round(prop.cost * SELL_REFUND_RATE))
	if refund > 0:
		Economy.add_money(refund, "Sold " + prop.display_name)
	atmosphere_changed.emit(get_total_atmosphere())

func _update_ghost() -> void:
	var prop := _current_prop()
	if prop == null:
		_ghost.texture = null
		return
	_ghost.texture = prop.texture
	_ghost.flip_h = flip_h

func _update_preview() -> void:
	var active_prop: PropData = _moving_entry["prop"] if not _moving_entry.is_empty() else _current_prop()
	if mode == Mode.SELL or (mode == Mode.MOVE and _moving_entry.is_empty()):
		_ghost.visible = false
		_grid_overlay.queue_redraw()
		return
	if active_prop == null:
		_ghost.visible = false
		return
		
	_ghost.visible = true
	_ghost.global_position = cell_to_world(_hover_cell, active_prop.footprint)
	var check_cost := (mode == Mode.PLACE)
	_last_valid = _can_place(active_prop, _hover_cell, check_cost)
	_ghost.modulate = Color(0.45, 1, 0.5, 0.7) if _last_valid else Color(1, 0.35, 0.35, 0.7)
	if _hover_cell != _last_preview_cell or mode != _last_preview_mode:
		_last_preview_cell = _hover_cell
		_last_preview_mode = int(mode)
		_grid_overlay.queue_redraw()

func _draw_grid() -> void:
	if not build_mode:
		return
	
	var line_color := Color(1, 1, 1, 0.12)
	var buildable := room_bounds.grow(-1)
	var min_x := buildable.position.x * CELL_SIZE
	var max_x := buildable.end.x * CELL_SIZE
	var min_y := buildable.position.y * CELL_SIZE
	var max_y := buildable.end.y * CELL_SIZE
	
	for x in range(buildable.position.x, buildable.end.x + 1):
		_grid_overlay.draw_line(Vector2(x * CELL_SIZE, min_y), Vector2(x * CELL_SIZE, max_y), line_color)
	for y in range(buildable.position.y, buildable.end.y + 1):
		_grid_overlay.draw_line(Vector2(min_x, y * CELL_SIZE), Vector2(max_x, y * CELL_SIZE), line_color)
	
	if mode == Mode.SELL or (mode == Mode.MOVE and _moving_entry.is_empty()):
		var col := Color(1, 0.3, 0.3, 0.35) if mode == Mode.SELL else Color(0.4, 0.8, 1, 0.35)
		var rect := Rect2(Vector2(_hover_cell * CELL_SIZE), Vector2(CELL_SIZE, CELL_SIZE))
		_grid_overlay.draw_rect(rect, col, true)
	
func get_save_data() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry in _placed:
		var p: PropData = entry["prop"]
		var o: Vector2i = entry["origin"]
		out.append({
			"id": p.id,
			"x": o.x,
			"y": o.y,
			"flip_h": entry["flip_h"],
		})
	return out

func load_save_data(items: Array) -> void:
	for entry in _placed:
		entry["node"].queue_free()
	_placed.clear()
	_occupied.clear()
	
	for item in items:
		var prop := _find_prop_by_id(item.get("id", ""))
		if prop == null:
			continue
		var origin := Vector2i(item.get("x", 0), item.get("y", 0))
		_place_prop(prop, origin, item.get("flip_h", false), false)

func _find_prop_by_id(prop_id: String) -> PropData:
	for p in catalog:
		if p.id == prop_id:
			return p
	return null

func _default_cafe_props() -> void:
	var existing_ids := {}
	for p in catalog:
		existing_ids[p.id] = true
	
	var defs := [
		["espresso_1", "Espresso", PropData.Category.DRINKS, 75, "res://assets/sprites/food/bar_and_cafe_items/Espresso Machine 1.png", 3, 2],
		["coffee_pot_1", "Coffee Pot", PropData.Category.DRINKS, 35, "res://assets/sprites/food/bar_and_cafe_items/Coffe Pot Machine 1.png", 2, 1],
		["blender_1", "Blender", PropData.Category.DRINKS, 55, "res://assets/sprites/food/bar_and_cafe_items/Blender 1.png", 2, 2],
		["drink_bar_1", "Drink Set", PropData.Category.DECOR, 25, "res://assets/sprites/food/bar_and_cafe_items/Drink 1.png", 3, 1],
		["cutting_board", "Prep Board", PropData.Category.KITCHEN, 20, "res://assets/sprites/food/slopbot_cooking/tools/cutting_board.png", 1, 1],
		["recipe_stand", "Recipe Book", PropData.Category.DECOR, 30, "res://assets/sprites/food/slopbot_cooking/tools/recipe_book.png", 4, 1],
		["kitchen_sink", "Sink", PropData.Category.KITCHEN, 45, "res://assets/sprites/food/slopbot_cooking/tiles/sink.png", 1, 1],
	]
	
	for d in defs:
		if existing_ids.has(d[0]) or not ResourceLoader.exists(d[4]):
			continue
		var p := PropData.new()
		p.id = d[0]
		p.display_name = d[1]
		p.category = d[2]
		p.cost = d[3]
		p.texture = d[4]
		p.atmosphere = d[5]
		p.unlock_stage = d[6]
		catalog.append(p)

func _exit_tree() -> void:
	if instance == self:
		instance = null
