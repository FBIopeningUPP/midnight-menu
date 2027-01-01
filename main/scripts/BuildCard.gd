class_name BuildCard
extends Button

@onready var icon_rect: TextureRect = $VBox/Icon
@onready var swatch: ColorRect = $VBox/Swatch
@onready var name_label: Label = $VBox/NameLabel
@onready var info_label: Label = $VBox/InfoLabel

var prop_data: PropData = null
var item_index: int = 0

func setup_prop(prop: PropData, index: int, on_select: Callable) -> void:
	prop_data = prop
	item_index = index
	icon_rect.visible = true
	swatch.visible = false
	info_label.visible = true
	icon_rect.texture = prop.texture
	name_label.text = prop.display_name
	pressed.connect(func(): on_select.call(index))
	UIAnim.attach_bounce(self)

func setup_floor(color: Color, title: String, index: int, on_select: Callable) -> void:
	item_index = index
	icon_rect.visible = false
	swatch.visible = true
	swatch.color = color
	name_label.text = title
	info_label.visible = false
	pressed.connect(func(): on_select.call(index))
	UIAnim.attach_bounce(self)

func refresh_prop_state(selected_idx: int, is_place_mode: bool) -> void:
	var locked := prop_data.unlock_stage > Rating.restaurant_stage
	disabled = locked
	button_pressed = (item_index == selected_idx and is_place_mode)
	icon_rect.modulate = Color(0.4, 0.4, 0.4) if locked else Color.WHITE
	if locked:
		info_label.text = "Stage %d" % prop_data.unlock_stage
		info_label.modulate = Color(0.8, 0.6, 0.6)
	else:
		info_label.text = "$%d +%d" % [prop_data.cost, prop_data.atmosphere]
		info_label.modulate = Color(0.7, 1, 0.7) if Economy.money >= prop_data.cost else Color(1, 0.5, 0.6)
