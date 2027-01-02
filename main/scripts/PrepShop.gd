extends CanvasLayer

const CAFE_UPGRADE_COST := 300
const RESTAURANT_UPGRADE_COST := 650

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
	buy_bun_btn.pressed.connect(func(): _buy("bun", Economy.get_price("bun")))
	buy_patty_bun.pressed.connect(func(): _buy("patty", Economy.get_price("patty")))
	buy_potato_btn.pressed.connect(func(): _buy("potato", Economy.get_price("potato")))
	buy_beans_btn.pressed.connect(func(): _buy("coffee_beans", Economy.get_price("coffee_beans")))
	Economy.market_updated.connect(func(_w): _refresh_prices())
	_refresh_prices()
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
		Economy.record_demand(id, 1)
		Inventory.add_ingredient(id, 1)

func _on_stock_changed(_id: String, _amount: int) -> void:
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
	if not Economy.can_afford(cost):
		return
	if scene == null or not Economy.spend_money(cost, reason):
		return
	var staff := scene.instantiate()
	get_parent().add_child(staff)
	staff.global_position = Vector2(120, 120)
	
func _ready_upgrade_button() -> void:
	if Rating.restaurant_stage == 1:
		upgrade_btn.text = "Upgrade: Cafe ($%d)" % CAFE_UPGRADE_COST
		upgrade_btn.visible = true
	elif Rating.restaurant_stage == 2:
		upgrade_btn.text = "Upgrade: Restaurant ($%d)" % RESTAURANT_UPGRADE_COST
		upgrade_btn.visible = true
	else:
		upgrade_btn.visible = false

func _on_upgrade_pressed() -> void:
	var bm: BuildManager = BuildManager.instance
	var dlg := get_tree().current_scene.get_node_or_null("DialogueBox")
	
	if Rating.restaurant_stage == 1:
		if Economy.spend_money(CAFE_UPGRADE_COST, "Upgraded to Growing Cafe"):
			Rating.restaurant_stage = 2
			if bm:
				bm.expand_room(Rect2i(0, 0, 26, 18))
			_ready_upgrade_button()
			if dlg != null:
				dlg.show_dialogue([{"speaker": "Milestone!", "text": "Your little diner is now the growing cafe! New machines and a bigger room are unlocked."}])
	elif Rating.restaurant_stage == 2:
		if Economy.spend_money(RESTAURANT_UPGRADE_COST, "Upgraded to Popular Restaurant"):
			Rating.restaurant_stage = 3
			if bm:
				bm.expand_room(Rect2i(0, 0, 32, 22))
			_ready_upgrade_button()
			if dlg != null:
				dlg.show_dialogue([{ "speaker": "Milestone!", "text": "Bellweather's talk of the town — welcome to The Popular Restaurant! Pro Range & Stage 3 gear unlocked." }])
func toggle_shop() -> void:
	if panel.visible:
		UIAnim.pop_out(panel)
	else:
		UIAnim.pop_in(panel)

func _refresh_prices() -> void:
	buy_bun_btn.text = "Bun $%d%s" % [Economy.get_price("bun"), Economy.get_price_trend("bun")]
	buy_patty_bun.text = "Patty $%d%s" % [Economy.get_price("patty"), Economy.get_price_trend("patty")]
	buy_potato_btn.text = "Potato $%d%s" % [Economy.get_price("potato"), Economy.get_price_trend("potato")]
	buy_beans_btn.text = "Beans $%d%s" % [Economy.get_price("coffee_beans"), Economy.get_price_trend("coffee_beans")]
