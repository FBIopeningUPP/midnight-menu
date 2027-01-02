extends CanvasLayer

@onready var money_label: Label = %MoneyLabel
@onready var time_label: Label = %TimeLabel
@onready var rating_label: Label = %RatingLabel
@onready var shift_button: Button = %ShiftButton
@onready var build_button: Button = $TopBar/Row/BuildButton
@onready var save_button: Button = $TopBar/Row/SaveButton
@onready var shop_button: Button = $TopBar/Row/ShopButton
@onready var journal_button: Button = $TopBar/Row/JournalButton

const PHASE_NAMES := ["PREP", "SERVICE", "CLOSED"]

var _goal_label: Label = null

func _ready() -> void:
	Economy.money_changed.connect(_on_money_changed)
	GameClock.time_updated.connect(_on_time_updated)
	GameClock.phase_changed.connect(_on_phase_changed)
	Rating.rating_changed.connect(_on_rating_changed)
	shift_button.pressed.connect(_on_shift_button_pressed)

	money_label.text = "$%d" % Economy.money
	rating_label.text = "%.1f STARS" % Rating.stars
	_on_time_updated(GameClock.day, GameClock.hour, GameClock.minute)
	_on_phase_changed(PHASE_NAMES[GameClock.phase])
	
	build_button.pressed.connect(_on_build_button_pressed)
	save_button.pressed.connect(_on_save_button_pressed)
	shop_button.pressed.connect(_on_shop_button_pressed)
	journal_button.pressed.connect(_on_journal_button_pressed)
	
	UIAnim.attach_bounce(shift_button)
	UIAnim.attach_bounce(build_button)
	UIAnim.attach_bounce(save_button)
	UIAnim.attach_bounce(shop_button)
	UIAnim.attach_bounce(journal_button)
	_setup_goal_hint()
	_update_scene_buttons()
	_update_journal_badge()
	if Journal.has_signal("entry_added"):
		Journal.entry_added.connect(func(_e): _update_journal_badge())
	call_deferred("_connect_build_mode")

func _setup_goal_hint() -> void:
	_goal_label = Label.new()
	_goal_label.add_theme_font_size_override("font_size", 8)
	_goal_label.add_theme_color_override("font_color", Color(0.95, 0.9, 0.65, 0.9))
	_goal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_goal_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_goal_label.offset_top = -14
	_goal_label.offset_bottom = -2
	_goal_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_goal_label)
	_update_goal_hint()

func _update_goal_hint() -> void:
	if _goal_label == null:
		return
	var show := GameClock.day == 1 and GameClock.phase != GameClock.Phase.CLOSED
	_goal_label.visible = show
	if not show:
		return
	if GameClock.phase == GameClock.Phase.PREP:
		_goal_label.text = "Day 1: Buy ingredients in Shop -> Click Open"
	else:
		_goal_label.text = "Day 1: Cook at Stove [E] -> Serve Tables [E]"

func _update_scene_buttons() -> void:
	var scene := get_tree().current_scene
	var in_diner := scene != null and scene.name == "LittleDiner"
	build_button.visible = in_diner
	shop_button.visible = in_diner
	journal_button.visible = scene != null and scene.get_node_or_null("JournalUI") != null

func _update_journal_badge() -> void:
	journal_button.tooltip_text = "Clues & Regulars"
	var count := Journal.entries.size() if "entries" in Journal else 0
	journal_button.text = "Notes (%d)" % count if count > 0 else "Notes"

func _connect_build_mode() -> void:
	var bm := BuildManager.instance
	if bm:
		bm.build_mode_changed.connect(func(active: bool):
			build_button.text = "Close" if active else "Build"
		)

func _on_money_changed(new_balance: int, _delta: int) -> void:
	money_label.text = "$%d" % new_balance

func _on_time_updated(day: int, hour: int, minute: int) -> void:
	var ampm := "AM" if hour < 12 else "PM"
	var display_hr := hour % 12
	if display_hr == 0:
		display_hr = 12
	time_label.text = "DAY %d  %02d:%02d%s" % [day, display_hr, minute, ampm]

func _on_phase_changed(new_phase: String) -> void:
	if new_phase == "PREP":
		shift_button.text = "Open"
		shift_button.disabled = false
	elif new_phase == "SERVICE":
		shift_button.text = "Close"
		shift_button.disabled = false
	else:
		shift_button.text = "Closed"
		shift_button.disabled = true
	_update_goal_hint()

func _on_rating_changed(new_stars: float, _new_rep: int) -> void:
	rating_label.text = "%.1f STARS" % new_stars

func _on_shift_button_pressed() -> void:
	if GameClock.phase == GameClock.Phase.PREP:
		GameClock.start_service()
	elif GameClock.phase == GameClock.Phase.SERVICE:
		GameClock.close_restaurant()

func _on_save_button_pressed() -> void:
	save_button.disabled = true
	save_button.text = "Saved!" if SaveManager.save_game() else "Save Failed"
	await get_tree().create_timer(1.2).timeout
	if not is_instance_valid(save_button):
		return
	save_button.text = "Save"
	save_button.disabled = false
	
func _on_build_button_pressed() -> void:
	var bm: BuildManager = BuildManager.instance
	if bm:
		bm.set_build_mode(not bm.build_mode)

func _on_shop_button_pressed() -> void:
	var shop := get_tree().current_scene.get_node_or_null("PrepShop")
	if shop:
		shop.toggle_shop()

func _on_journal_button_pressed() -> void:
	var journal := get_tree().current_scene.get_node_or_null("JournalUI")
	if journal:
		journal.toggle_journal()
