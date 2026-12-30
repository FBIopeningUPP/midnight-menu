extends Control

const DINER_SCENE := "res://scenes/LittleDiner.tscn"

@onready var card: PanelContainer = $Center/Card
@onready var continue_btn: Button = $Center/Card/VBox/ContinueBtn
@onready var new_game_btn: Button = $Center/Card/VBox/NewGameBtn
@onready var quit_btn: Button = $Center/Card/VBox/QuitBtn
@onready var live_viewport: SubViewport = $LiveBG/SubViewport
@onready var fade_rect: ColorRect = $FadeRect

var _transitioning: bool = false

func _ready() -> void:
	AudioDirector.play_music_id("07_star_chart")
	continue_btn.disabled = not FileAccess.file_exists(SaveManager.SAVE_PATH)
	
	_setup_live_bg()
	
	continue_btn.pressed.connect(_on_continue)
	new_game_btn.pressed.connect(_on_new_game)
	quit_btn.pressed.connect(func():get_tree().quit())
	
	UIAnim.pop_in(card, 0.3)
	UIAnim.attach_bounce(continue_btn)
	UIAnim.attach_bounce(new_game_btn)
	UIAnim.attach_bounce(quit_btn)

func _setup_live_bg() -> void:
	var street_scene := load("res://scenes/DowntownStreet.tscn") as PackedScene
	if street_scene == null:
		return
	var preview := street_scene.instantiate()
	var hud := preview.get_node_or_null("Hud")
	if hud:
		hud.visible = false
	var player := preview.get_node_or_null("Player")
	if player:
		player.set_physics_process(false)
		player.set_process_unhandled_input(false)
	live_viewport.add_child(preview)

func _fade_to_diner() -> void:
	if _transitioning:
		return
	_transitioning = true
	fade_rect.visible = true
	fade_rect.color = Color(0, 0, 0, 0)
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 1.0, 0.25)
	await tw.finished
	get_tree().change_scene_to_file(DINER_SCENE)
	
func _on_continue() -> void:
	if SaveManager.load_game():
		_fade_to_diner()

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
	Rating.reset_daily_reviews()
	Economy.roll_next_day_market()
	Inventory.stock_clear()
	OrderBus.reset_daily_stats()
	Journal.clear_all()
	SaveManager.pending_build = []
	SaveManager.pending_staff = []
	GameClock._timer = 0
	_fade_to_diner()
