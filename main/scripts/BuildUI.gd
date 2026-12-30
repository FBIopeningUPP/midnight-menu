extends CanvasLayer

@export var build_manager_path: NodePath = ^"../BuildManager"

const CATEGORIES := {
	"All": -1,
	"Seating": PropData.Category.SEATING,
	"Kitchen": PropData.Category.KITCHEN,
	"Drinks": PropData.Category.DRINKS,
	"Decor": PropData.Category.DECOR,
	"Floor": PropData.Category.FLOOR,
}

var _active_cat: int = -1
var _bm: Node = null
var _cat_buttons: Dictionary = {}
var _cards: Array[Dictionary] = []
var _floor_cards: Array[Dictionary] = []

@onready var drawer: PanelContainer = $Drawer
@onready var cat_tabs: HBoxContainer = $Drawer/VBox/TopRow/CategoryTabs
@onready var atmo_label: Label = $Drawer/VBox/TopRow/AtmoLabel
@onready var place_btn: Button = $Drawer/VBox/ModeRow/PlaceBtn
@onready var move_btn: Button = $Drawer/VBox/ModeRow/MoveBtn
@onready var sell_btn: Button = $Drawer/VBox/ModeRow/SellBtn
@onready var floor_btn: Button = $Drawer/VBox/ModeRow/FloorBtn
@onready var close_btn: Button = $Drawer/VBox/ModeRow/CloseBtn
@onready var item_row: HBoxContainer = $Drawer/VBox/Scroll/ItemRow

func _ready() -> void:
	drawer.visible = false
	_bm = get_node_or_null(build_manager_path)
	if _bm == null:
		push_warning("BuildUI: couldn't find BuildManager at %s" % build_manager_path)
		return
	_bm.build_mode_changed.connect(_on_build_mode_changed)
	_bm.mode_changed.connect(_on_mode_changed)
	_bm.selected_prop_changed.connect(func(_p): _update_card_states())
	_bm.atmosphere_changed.connect(_on_atmosphere_changed)
	_bm.floor_style_changed.connect(func(_i): _update_floor_card_states())
	Economy.money_changed.connect(func(_m, _d): if drawer.visible: _update_card_states())
	
	place_btn.pressed.connect(func(): _bm._set_mode(_bm.Mode.PLACE))
	move_btn.pressed.connect(func(): _bm._set_mode(_bm.Mode.MOVE))
	sell_btn.pressed.connect(func(): _bm._set_mode(_bm.Mode.SELL))
	floor_btn.pressed.connect(func(): _bm.cycle_floor_style())
	close_btn.pressed.connect(func(): _bm.set_build_mode(false))
	for b in [place_btn, move_btn, sell_btn, floor_btn, close_btn]:
		UIAnim.attach_bounce(b, 1.04)
	
	_build_category_tabs()
	_on_atmosphere_changed(_bm.get_total_atmosphere())
	_on_mode_changed("PLACE")

func _build_category_tabs() -> void:
	for label_text in CATEGORIES.keys():
		var cat_val: int = CATEGORIES[label_text]
		var btn := Button.new()
		btn.text = label_text
		btn.toggle_mode = true
		btn.button_pressed = (cat_val == _active_cat)
		btn.pressed.connect(_on_category_pressed.bind(cat_val))
		cat_tabs.add_child(btn)
		UIAnim.attach_bounce(btn, 1.04)
		_cat_buttons[cat_val] = btn

func _on_category_pressed(cat_val: int) -> void:
	_active_cat = cat_val
	for k in _cat_buttons.keys():
		_cat_buttons[k].button_pressed = (k == cat_val)
	_rebuild_items()

func _rebuild_items() -> void:
	for child in item_row.get_children():
		item_row.remove_child(child)
		child.queue_free()
	_cards.clear()
	_floor_cards.clear()
	if _active_cat == PropData.Category.FLOOR:
		_build_floor_cards()
		return
	for i in _bm.catalog.size():
		var prop: PropData = _bm.catalog[i]
		if _active_cat != -1 and prop.category != _active_cat:
			continue
		
		var card := Button.new()
		card.custom_minimum_size = Vector2(78, 62)
		card.toggle_mode = true
		card.pressed.connect(func(): _bm.select_prop(i))
		
		var vb := VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card.add_child(vb)
		
		var icon := TextureRect.new()
		icon.texture = prop.texture
		icon.custom_minimum_size = Vector2(28, 28)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(icon)
		
		var name_lbl := Label.new()
		name_lbl.text = prop.display_name
		name_lbl.clip_text = true
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 8)
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(name_lbl)
		
		var info_lbl := Label.new()
		info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		info_lbl.add_theme_font_size_override("font_size", 8)
		info_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(info_lbl)
		
		item_row.add_child(card)
		UIAnim.attach_bounce(card)
		_cards.append({"card": card, "icon": icon, "info": info_lbl, "prop": prop, "index": i})
	_update_card_states()

func _build_floor_cards() -> void:
	for i in _bm.FLOOR_STYLES.size():
		var card := Button.new()
		card.custom_minimum_size = Vector2(78, 62)
		card.toggle_mode = true
		card.pressed.connect(func(): _bm.set_floor_style(i))
		var vb := VBoxContainer.new()
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card.add_child(vb)
		var swatch := ColorRect.new()
		swatch.custom_minimum_size = Vector2(28, 28)
		swatch.color = _bm.FLOOR_STYLES[i] * Color(0.78, 0.72, 0.64)
		swatch.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(swatch)
		var lbl := Label.new()
		lbl.text = _bm.FLOOR_STYLE_NAMES[i]
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 8)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(lbl)
		item_row.add_child(card)
		UIAnim.attach_bounce(card)
		_floor_cards.append({"card": card, "index": i})
	_update_floor_card_states()

func _update_floor_card_states() -> void:
	for data in _floor_cards:
		var card: Button = data.card
		card.button_pressed = data.index == _bm.floor_style_idx

func _update_card_states() -> void:
	_update_floor_card_states()
	for data in _cards:
		var prop: PropData = data.prop
		var card: Button = data.card
		var locked: bool = prop.unlock_stage > Rating.restaurant_stage
		card.disabled = locked
		card.button_pressed = (data.index == _bm.selected_idx and _bm.mode == _bm.Mode.PLACE)
		var icon: TextureRect = data.icon
		icon.modulate = Color(0.4, 0.4, 0.4) if locked else Color.WHITE
		var info_lbl: Label = data.info
		if locked:
			info_lbl.text = "Stage %d" % prop.unlock_stage
			info_lbl.modulate = Color(0.8, 0.6, 0.6)
		else:
			info_lbl.text = "$%d  +%d" % [prop.cost, prop.atmosphere]
			info_lbl.modulate = Color(0.7, 1, 0.7) if Economy.money >= prop.cost else Color(1, 0.5, 0.6)

func _on_mode_changed(new_mode: String) -> void:
	place_btn.modulate = Color(0.6, 1, .6) if new_mode == "PLACE" else Color.WHITE
	move_btn.modulate = Color(0.6, 0.85, 1) if new_mode == "MOVE" else Color.WHITE
	sell_btn.modulate = Color(1, 0.6, 0.6) if new_mode == "SELL" else Color.WHITE
	if drawer.visible:
		_update_card_states()

func _on_atmosphere_changed(total: int) -> void:
	atmo_label.text = "Atmo: %d" % total

func _on_build_mode_changed(active: bool) -> void:
	if active:
		_rebuild_items()
		UIAnim.slide_up_in(drawer, 48)
	else:
		UIAnim.slide_down_out(drawer, 48)
