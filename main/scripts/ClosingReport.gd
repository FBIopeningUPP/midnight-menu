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
		"RATING  %.1f\n" % Rating.stars +
		"Orders: %d served / %d failed\n" % [OrderBus.completed_today, OrderBus.failed_today] +
		"Top Dish: %s" % OrderBus.get_top_dish() +
		"\n\n--- Reviews ---\n" + Rating.get_daily_review_lines(3)
	)
	AudioDirector.play_sfx_id("jingle-day-earnings", 0.0)
	UIAnim.pop_in(panel)

func _on_next_day_pressed() -> void:
	UIAnim.pop_out(panel)
	Economy.reset_daily_stats()
	Inventory.process_spoilage()
	OrderBus.reset_daily_stats()
	Rating.reset_daily_reviews()
	GameClock.next_day()
	Economy.roll_next_day_market()
	SaveManager.save_game()
