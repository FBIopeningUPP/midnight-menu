extends Control

const DINER_SCENE := "res://scenes/LittleDiner.tscn"

@onready var card: PanelContainer = $Center/Card
@onready var continue_btn: Button = $Center/Card/VBox/ContinueBtn
@onready var new_game_btn: Button = $Center/Card/VBox/NewGameBtn
@onready var quit_btn: Button = $Center/Card/VBox/QuitBtn

func _ready() -> void:
	AudioDirector.play_music_id("07_star_chart")
	continue_btn.disabled = not FileAccess.file_exists(SaveManager.SAVE_PATH)
	
	continue_btn.pressed.connect(_on_continue)
	new_game_btn.pressed.connect(_on_new_game)
	quit_btn.pressed.connect(func():get_tree().quit())
	
	UIAnim.pop_in(card, 0.3)
	UIAnim.attach_bounce(continue_btn)
	UIAnim.attach_bounce(new_game_btn)
	UIAnim.attach_bounce(quit_btn)
	
func _on_continue() -> void:
	if SaveManager.load_game():
		get_tree().change_scene_to_file(DINER_SCENE)

func _on_new_game() -> void:
	GameClock.day = 1
	GameClock.hour = 8
	GameClock.minute = 0
	GameClock.phase = GameClock.Phase.PREP
	Economy.money = 250
	Economy.reset_daily_stats()
	Rating.stars = 2.5
	Rating.reputation = 0
	Rating.reviews_count = 0
	Rating.restaurant_stage = 1
	Inventory.stock_clear()
	OrderBus.reset_daily_stats()
	Journal.clear_all()
	SaveManager.pending_build = []
	GameClock._timer = 0
	get_tree().change_scene_to_file(DINER_SCENE)
