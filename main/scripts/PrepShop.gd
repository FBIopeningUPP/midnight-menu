extends CanvasLayer

@onready var panel: PanelContainer = $Panel
@onready var stock_label: Label = $Panel/VBox/StockLabel
@onready var buy_bun_btn: Button = $Panel/VBox/BuyBunBtn
@onready var buy_patty_bun: Button = $Panel/VBox/BuyPattyBtn
@onready var buy_potato_btn: Button = $Panel/VBox/BuyPotatoBtn

func _ready() -> void:
	buy_bun_btn.pressed.connect(func(): _buy("bun", 2))
	buy_patty_bun.pressed.connect(func(): _buy("patty", 4))
	buy_potato_btn.pressed.connect(func(): _buy("potato", 2))
	Inventory.stock_changed.connect(_on_stock_changed)
	GameClock.phase_changed.connect(_on_phase_changed)
	_refresh_stock()

func _buy(id: String, cost: int) -> void:
	if Economy.spend_money(cost, "Bought " + id):
		Inventory.add_ingredient(id, 1)

func _on_stock_changed(id: String, cost: int) -> void:
	_refresh_stock()

func _on_phase_changed(new_phase: String) -> void:
	panel.visible = (new_phase == "PREP")

func _refresh_stock() -> void:
	stock_label.text = "Buns: %d | Patties: %d | Potatoes: %d" % [
		Inventory.get_amount("bun"),
		Inventory.get_amount("patty"),
		Inventory.get_amount("potato"),
	]
