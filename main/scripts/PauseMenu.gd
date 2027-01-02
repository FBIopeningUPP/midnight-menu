extends CanvasLayer

@onready var panel: PanelContainer = $Panel
@onready var vol_slider: HSlider = $Panel/VBox/VolumeSlider
@onready var resume_btn: Button = $Panel/VBox/ResumeBtn
@onready var title_btn: Button = $Panel/VBox/TitleBtn

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	panel.visible = false
	resume_btn.pressed.connect(toggle_pause)
	title_btn.pressed.connect(_on_title_pressed)
	vol_slider.value_changed.connect(_on_volume_changed)
	UIAnim.attach_bounce(resume_btn)
	UIAnim.attach_bounce(title_btn)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if not get_tree().paused:
			if BuildManager.instance != null and BuildManager.instance.build_mode:
				BuildManager.instance.set_build_mode(false)
				return
			var shop := get_tree().current_scene.get_node_or_null("PrepShop")
			if shop != null and shop.panel.visible:
				shop.toggle_shop()
				return
			var journal := get_tree().current_scene.get_node_or_null("JournalUI")
			if journal != null and journal.panel.visible:
				journal.toggle_journal()
				return
		toggle_pause()

func toggle_pause() -> void:
	var pausing := not get_tree().paused
	get_tree().paused = pausing
	GameClock.set_paused(pausing)
	if pausing:
		UIAnim.pop_in(panel)
	else:
		UIAnim.pop_out(panel)

func _on_volume_changed(val: float) -> void:
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(bus, val <= 0.01)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(val, 0.01)))

func _on_title_pressed() -> void:
	get_tree().paused = false
	GameClock.set_paused(false)
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
