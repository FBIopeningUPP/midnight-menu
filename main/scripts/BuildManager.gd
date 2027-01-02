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
@export var catalog: Array[PropData] = []
@export var menu_recipes: Array[Recipe] = []
@export var room_bounds: Rect2i = Rect2i(0, 0, 20, 15)

var build_mode: bool = false
var mode: Mode = Mode.PLACE
var selected_idx: int = 0
var flip_h: bool = false

var _occupied: Dictionary[Vector2i, PlacedProp] = {}
var placed: Array[PlacedProp] = []

var _moving_entry: PlacedProp = null
var _hover_cell: Vector2i = Vector2i.ZERO
var _last_valid: bool = false
var _last_preview_cell: Vector2i = Vector2i(-9999, -9999)
var _last_preview_mode: int = -1

var _ghost: Sprite2D
var _grid_overlay: BuildOverlay
var _room_controller: RoomController
var _room_visuals: RoomVisuals

func _ready() -> void:
	instance = self
	_ghost = Sprite2D.new()
	_ghost.visible = false
	_ghost.z_index = 20
	add_child(_ghost)
	
	_grid_overlay = BuildOverlay.new()
	_grid_overlay.manager = self
	_grid_overlay.visible = false
	_grid_overlay.z_index = 19
	add_child(_grid_overlay)
	_room_controller = RoomController.new()
	add_child(_room_controller)
	_room_visuals = RoomVisuals.new()
	add_child(_room_visuals)
	
	if not catalog.is_empty():
		_update_ghost()
	_register_existing_nodes()
	if not SaveManager.pending_build.is_empty():
		load_save_data(SaveManager.pending_build)
		SaveManager.pending_build = []

func _register_existing_nodes() -> void:
	for node in get_parent().get_children():
		if not (node is Node2D) or not ("build_prop_id" in node):
			continue
		var prop := _find_prop_by_id(node.build_prop_id)
		if prop == null:
			continue
		var cell := world_to_cell(node.global_position)
		var cells := _footprint_cells(cell, prop.footprint)
		var entry := PlacedProp.new(node, prop, cell, cells, false)
		placed.append(entry)
		for c in cells:
			_occupied[c] = entry

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("toggle_build"):
		set_build_mode(not build_mode)
	if not build_mode:
		return
	
	if Input.is_action_just_pressed("build_move"):
		set_mode(Mode.MOVE)
	elif Input.is_action_just_pressed("build_sell"):
		set_mode(Mode.SELL)
	elif Input.is_action_just_pressed("build_cancel"):
		if _moving_entry != null:
			_cancel_move()
		elif mode != Mode.PLACE:
			set_mode(Mode.PLACE)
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
	if not active and _moving_entry != null:
		_cancel_move()
	build_mode = active
	_ghost.visible = active and mode == Mode.PLACE
	_grid_overlay.visible = active
	_grid_overlay.queue_redraw()
	_room_visuals.zoom_camera(get_parent(), active, room_bounds)
	build_mode_changed.emit(active)

func select_prop(index: int) -> void:
	if catalog.is_empty():
		return
	selected_idx = clampi(index, 0, catalog.size() - 1)
	set_mode(Mode.PLACE)
	_update_ghost()
	selected_prop_changed.emit(catalog[selected_idx])

func cycle_prop(step: int) -> void:
	if catalog.is_empty():
		return
	selected_idx = (selected_idx + step + catalog.size()) % catalog.size()
	_update_ghost()
	selected_prop_changed.emit(catalog[selected_idx])

func expand_room(new_bounds: Rect2i) -> void:
	room_bounds = new_bounds
	_room_controller.resize(get_parent(), room_bounds)
	_grid_overlay.queue_redraw()

var floor_style_idx: int = 0

func set_floor_style(index: int) -> void:
	_room_visuals.set_floor_style(get_parent(), index)
	floor_style_idx = _room_visuals.floor_style_idx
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

func set_mode(new_mode: Mode) -> void:
	if _moving_entry != null and new_mode != Mode.MOVE:
		_cancel_move()
	mode = new_mode
	_ghost.visible = build_mode and (mode == Mode.PLACE or _moving_entry != null)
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
			if _moving_entry == null:
				if _occupied.has(_hover_cell):
					_pickup_entry(_occupied[_hover_cell])
			else:
				var prop: PropData = _moving_entry.prop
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
	if prop == null:
		return false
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
	if node == null:
		push_error("BuildManager: failed to spawn prop " + prop.id)
		return null
	node.global_position = cell_to_world(origin, prop.footprint)
	get_parent().add_child(node)
	FX.play_once(get_parent(), "sparkle", node.global_position)
	AudioDirector.play_sfx_id("cup-place", 0.05)
	
	var cells := _footprint_cells(origin, prop.footprint)
	var entry := PlacedProp.new(node, prop, origin, cells, flipped)
	placed.append(entry)
	for c in cells:
		_occupied[c] = entry
	atmosphere_changed.emit(DinerStats.get_total_atmosphere(placed))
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
			rect.size = prop.collider_size
			col.shape = rect
			col.position = prop.collider_offset
			body.add_child(col)
		node = body
	if node.has_node("Sprite2D"):
		var s: Sprite2D = node.get_node("Sprite2D")
		if prop.texture != null:
			s.texture = prop.texture
		s.flip_h = flipped
	return node

func _pickup_entry(entry: PlacedProp) -> void:
	_moving_entry = entry
	for c in entry.cells:
		_occupied.erase(c)
	entry.node.visible = false
	_grid_overlay.queue_redraw()
	flip_h = entry.flip_h
	_ghost.texture = entry.prop.texture
	_ghost.flip_h = flip_h
	_ghost.visible = true

func _finish_move(new_origin: Vector2i) -> void:
	var prop: PropData = _moving_entry.prop
	var node: Node2D = _moving_entry.node
	var new_cells := _footprint_cells(new_origin, prop.footprint)
	
	node.global_position = cell_to_world(new_origin, prop.footprint)
	node.visible = true
	if node.has_node("Sprite2D"):
		node.get_node("Sprite2D").flip_h = flip_h
	
	_moving_entry.origin = new_origin
	_moving_entry.cells = new_cells
	_moving_entry.flip_h = flip_h
	for c in new_cells:
		_occupied[c] = _moving_entry
	
	_moving_entry = null
	_ghost.visible = false
	_grid_overlay.queue_redraw()

func _cancel_move() -> void:
	if _moving_entry == null:
		return
	var node: Node2D = _moving_entry.node
	node.visible = true
	for c in _moving_entry.cells:
		_occupied[c] = _moving_entry
	_moving_entry = null
	_ghost.visible = false
	_grid_overlay.queue_redraw()

func _sell_entry(entry: PlacedProp) -> void:
	var prop: PropData = entry.prop
	for c in entry.cells:
		_occupied.erase(c)
	placed.erase(entry)
	entry.node.queue_free()
	FX.play_sheet_once(get_parent(), "dash_dust_mono", entry.node.global_position)
	AudioDirector.play_sfx_id("coins", 0.05)
	
	var refund := int(round(prop.cost * SELL_REFUND_RATE))
	if refund > 0:
		Economy.add_money(refund, "Sold " + prop.display_name)
	atmosphere_changed.emit(DinerStats.get_total_atmosphere(placed))

func _update_ghost() -> void:
	var prop := _current_prop()
	if prop == null:
		_ghost.texture = null
		return
	_ghost.texture = prop.texture
	_ghost.flip_h = flip_h

func _update_preview() -> void:
	var active_prop: PropData = _moving_entry.prop if _moving_entry != null else _current_prop()
	if mode == Mode.SELL or (mode == Mode.MOVE and _moving_entry == null):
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

func get_save_data() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for entry in placed:
		out.append({
			"id": entry.prop.id,
			"x": entry.origin.x,
			"y": entry.origin.y,
			"flip_h": entry.flip_h,
		})
	return out

func load_save_data(items: Array) -> void:
	for entry in placed:
		if is_instance_valid(entry.node):
			entry.node.queue_free()
	placed.clear()
	_occupied.clear()
	
	for item in items:
		if not item is Dictionary:
			continue
		var prop := _find_prop_by_id(str(item.get("id", "")))
		if prop == null or not item.has("x") or not item.has("y"):
			continue
		var origin := Vector2i(int(item.get("x", 0)), int(item.get("y", 0)))
		if not _can_place(prop, origin, false):
			continue
		_place_prop(prop, origin, bool(item.get("flip_h", false)), false)

func _find_prop_by_id(prop_id: String) -> PropData:
	for p in catalog:
		if p.id == prop_id:
			return p
	return null

func _exit_tree() -> void:
	if instance == self:
		instance = null
