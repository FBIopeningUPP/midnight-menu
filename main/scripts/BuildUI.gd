extends CanvasLayer

@export var build_manager_path: NodePath = ^"../BuildManager"
const CARD_SCENE := preload("res://scenes/BuildCard.tscn")

var _active_cat: int = -1
var _bm: Node = null
var _cat_buttons: Dictionary = {}
var _cards: Array[BuildCard] = []
var _floor_cards: Array[BuildCard] = []

@onready var drawer: PanelContainer = $Drawer
@onready var all_btn: Button = $Drawer/VBox/TopRow/CategoryTabs/AllBtn
@onready var seating_btn: Button = $Drawer/VBox/TopRow/CategoryTabs/SeatingBtn
@onready var kitchen_btn: Button = $Drawer/VBox/TopRow/CategoryTabs/KitchenBtn
@onready var drinks_btn: Button = $Drawer/VBox/TopRow/CategoryTabs/DrinksBtn
@onready var decor_btn: Button = $Drawer/VBox/TopRow/CategoryTabs/DecorBtn
@onready var floor_tab_btn: Button = $Drawer/VBox/TopRow/CategoryTabs/FloorBtn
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
		return

	_bm.build_mode_changed.connect(_on_build_mode_changed)
	_bm.mode_changed.connect(_on_mode_changed)
	_bm.selected_prop_changed.connect(func(_p): _update_card_states())
	_bm.atmosphere_changed.connect(_on_atmosphere_changed)
	_bm.floor_style_changed.connect(func(_i): _update_floor_card_states())
	Economy.money_changed.connect(func(_m, _d): if drawer.visible: _update_card_states())

	place_btn.pressed.connect(func(): _bm.set_mode(_bm.Mode.PLACE))
	move_btn.pressed.connect(func(): _bm.set_mode(_bm.Mode.MOVE))
	sell_btn.pressed.connect(func(): _bm.set_mode(_bm.Mode.SELL))
	floor_btn.pressed.connect(func(): _bm.cycle_floor_style())
	close_btn.pressed.connect(func(): _bm.set_build_mode(false))

	for b in [place_btn, move_btn, sell_btn, floor_btn, close_btn]:
		UIAnim.attach_bounce(b, 1.04)

	_wire_category_tabs()
	_on_atmosphere_changed(DinerStats.get_total_atmosphere(_bm.placed))
	_on_mode_changed("PLACE")


func _wire_category_tabs() -> void:
	_wire_tab(all_btn, -1)
	_wire_tab(seating_btn, PropData.Category.SEATING)
	_wire_tab(kitchen_btn, PropData.Category.KITCHEN)
	_wire_tab(drinks_btn, PropData.Category.DRINKS)
	_wire_tab(decor_btn, PropData.Category.DECOR)
	_wire_tab(floor_tab_btn, PropData.Category.FLOOR)

func _wire_tab(btn: Button, cat_val: int) -> void:
	btn.pressed.connect(_on_category_pressed.bind(cat_val))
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
		for i in DinerStats.FLOOR_STYLES.size():
			var card: BuildCard = CARD_SCENE.instantiate()
			item_row.add_child(card)
			card.setup_floor(DinerStats.FLOOR_STYLES[i] * Color(0.78, 0.72, 0.64), DinerStats.FLOOR_STYLE_NAMES[i], i, _bm.set_floor_style)
			_floor_cards.append(card)
		_update_floor_card_states()
		return
	
	for i in _bm.catalog.size():
		var prop: PropData = _bm.catalog[i]
		if _active_cat != -1 and prop.category != _active_cat:
			continue
		var card: BuildCard = CARD_SCENE.instantiate()
		item_row.add_child(card)
		card.setup_prop(prop, i, _bm.select_prop)
		_cards.append(card)
	_update_card_states()

func _update_floor_card_states() -> void:
	for card: BuildCard in _floor_cards:
		card.button_pressed = (card.item_index == _bm.floor_style_idx)


func _update_card_states() -> void:
	_update_floor_card_states()
	for card: BuildCard in _cards:
		card.refresh_prop_state(_bm.selected_idx, _bm.mode == _bm.Mode.PLACE)

func _on_mode_changed(new_mode: String) -> void:
	place_btn.modulate = Color(0.6, 1, 0.6) if new_mode == "PLACE" else Color.WHITE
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
