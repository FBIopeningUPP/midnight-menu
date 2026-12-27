extends CanvasLayer

@onready var panel: PanelContainer = $Panel
@onready var stock_label: Label = $Panel/VBox/StockLabel
@onready var buy_bun_btn: Button = $Panel/VBox/BuyBunBtn
@onready var buy_patty_bun: Button = $Panel/VBox/BuyPattyBtn
@onready var buy_potato_btn: Button = $Panel/VBox/BuyPotatoBtn
@onready var buy_beans_btn: Button = $Panel/VBox/BuyBeansBtn
@onready var upgrade_btn: Button = $Panel/VBox/UpgradeBtn
@export var waiter_scene: PackedScene = preload("res://scenes/Waiter.tscn")
@export var chef_scene: PackedScene = preload("res://scenes/Chef.tscn")
@onready var hire_waiter_btn: Button = $Panel/VBox/HireWaiterBtn
@onready var hire_chef_btn: Button = $Panel/VBox/HireChefBtn
 
func _ready() -> void:
	buy_bun_btn.pressed.connect(func(): _buy("bun", 2))
	buy_patty_bun.pressed.connect(func(): _buy("patty", 4))
	buy_potato_btn.pressed.connect(func(): _buy("potato", 2))
	buy_beans_btn.pressed.connect(func(): _buy("coffee_beans", 3))
	Inventory.stock_changed.connect(_on_stock_changed)
	GameClock.phase_changed.connect(_on_phase_changed)
	hire_waiter_btn.pressed.connect(func(): _hire(waiter_scene, 50, "Hired Waiter"))
	hire_chef_btn.pressed.connect(func(): _hire(chef_scene, 60, "Hired Chef"))
	upgrade_btn.pressed.connect(_on_upgrade_pressed)
	_ready_upgrade_button()
	panel.visible = false
	_refresh_stock()

func _buy(id: String, cost: int) -> void:
	if Economy.spend_money(cost, "Bought " + id):
		Inventory.add_ingredient(id, 1)

func _on_stock_changed(id: String, cost: int) -> void:
	_refresh_stock()

func _on_phase_changed(new_phase: String) -> void:
	if new_phase != "PREP" and panel.visible:
		UIAnim.pop_out(panel)

func _refresh_stock() -> void:
	stock_label.text = "BUN %d  PAT %d  POT %d  BEAN %d" % [
		Inventory.get_amount("bun"),
		Inventory.get_amount("patty"),
		Inventory.get_amount("potato"),
		Inventory.get_amount("coffee_beans"),
	]

func _hire(scene: PackedScene, cost: int, reason: String) -> void:
	if Economy.spend_money(cost, reason):
		var staff := scene.instantiate()
		staff.global_position = Vector2(120, 120)
		get_parent().add_child(staff)

func _ready_upgrade_button() -> void:
	if Rating.restaurant_stage == 1:
		upgrade_btn.text = "Upgrade: Cafe ($300)"
		upgrade_btn.visible = true
	elif Rating.restaurant_stage == 2:
		upgrade_btn.text = "Upgrade: Restaurant ($650)"
		upgrade_btn.visible = true
	else:
		upgrade_btn.visible = false

func _on_upgrade_pressed() -> void:
	var bm := get_parent().get_node_or_null("BuildManager")
	var dlg := get_tree().current_scene.get_node_or_null("DialogueBox")
	
	if Rating.restaurant_stage == 1:
		if Economy.spend_money(300, "Upgraded to Growing Cafe"):
			Rating.restaurant_stage = 2
			if bm != null and bm.has_method("expand_room"):
				bm.expand_room(Rect2i(0, 0, 26, 18))
			_ready_upgrade_button()
			if dlg != null:
				dlg.show_dialogue([{"speaker": "Milestone!", "text": "Your little diner is now the growing cafe! New machines and a bigger room are unlocked."}])
	elif Rating.restaurant_stage == 2:
		if Economy.spend_money(650, "Upgraded to Popular Restaurant"):
			Rating.restaurant_stage = 3
			if bm != null and bm.has_method("expand_room"):
				bm.expand_room(Rect2i(0, 0, 32, 22))
			_ready_upgrade_button()
			if dlg != null:
				dlg.show_dialogue([{ "speaker": "Milestone!", "text": "Bellweather's talk of the town — welcome to The Popular Restaurant! Pro Range & Stage 3 gear unlocked." }])
func toggle_shop() -> void:
	if panel.visible:
		UIAnim.pop_out(panel)
	else:
		UIAnim.pop_in(panel)
