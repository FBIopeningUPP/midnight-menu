extends CanvasLayer

@onready var panel: PanelContainer = $Panel
@onready var title_label: Label = $Panel/VBox/TitleLabel
@onready var summary_label: Label = $Panel/VBox/SummaryLabel
@onready var next_day_btn: Button = $Panel/VBox/NextDayButton

func _ready() -> void:
	panel.visible = false
	GameClock.day_ended.connect(_on_day_ended)
	next_day_btn.pressed.connect(_on_next_day_pressed)

func _on_day_ended(day: int) -> void:
	title_label.text = "Day %d Complete" % day
	var rev := Economy.daily_revenue
	var exp := Economy.daily_expenses
	var profit := Economy.get_daily_profit()
	
	summary_label.text = (
		"Revenue: $%d\n" % rev +
		"Expenses: $%d\n" % exp +
		"Profit: $%d\n" % profit +
		"Rating: ★ %.1f" % Rating.stars
	)
	panel.visible = true

func _on_next_day_pressed() -> void:
	panel.visible = false
	Economy.reset_daily_stats()
	Inventory.process_spoilage()
	OrderBus.clear_all_orders()
	SaveManager.save_game()
	GameClock.next_day()
