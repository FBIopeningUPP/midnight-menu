extends Node2D

@export var customer_scene: PackedScene = preload("res://scenes/Customer.tscn")
@export var regulars: Array[CharacterProfile] = []
var _spawn_timer: float = 5.0

@onready var door_spawn: Marker2D = $DoorSpawn


func _ready() -> void:
	GameClock.day_ended.connect(_on_day_ended)
	if not SaveManager.pending_staff.is_empty():
		var waiter_scene := preload("res://scenes/Waiter.tscn")
		var chef_scene := preload("res://scenes/Chef.tscn")
		for role in SaveManager.pending_staff:
			var s: Node2D = waiter_scene.instantiate() if role == "waiter" else chef_scene.instantiate()
			s.global_position = Vector2(160, 120)
			add_child(s)
		SaveManager.pending_staff = []

	GameClock.phase_changed.connect(_on_phase_music)
	_on_phase_music(["PREP", "SERVICE", "CLOSED"][GameClock.phase])

	if GameClock.day == 1:
		Journal.add_entry("grandma_note", "Grandma's Note", "The diner is yours now. Keep the lights on in Bellweather.")
		$DialogueBox.show_dialogue([
			{ "speaker": "Grandma's Note", "text": "The diner is yours now. Keep the lights on." },
			{ "speaker": "Grandma's Note", "text": "Buy some buns and patties, then open for the evening shift." }
		])

	var extras := RecipeCatalog.build_extras()
	for stove in get_tree().get_nodes_in_group("stove"):
		_merge_recipes(stove.recipes, extras)
	for table in get_tree().get_nodes_in_group("table"):
		_merge_recipes(table.menu_recipes, extras)
	if BuildManager.instance:
		_merge_recipes(BuildManager.instance.menu_recipes, extras)

	for c in CharacterCatalog.build_extras():
		var found := false
		for existing in regulars:
			if existing != null and existing.id == c.id:
				found = true
				break
		if not found:
			regulars.append(c)

	Journal.mystery_unlocked.connect(_on_mystery_unlocked)
	
	if GameClock.midnight_special_id == "":
		GameClock.midnight_special_id = "midnight_latte"


func _on_phase_music(new_phase: String) -> void:
	if new_phase == "PREP":
		AudioDirector.play_music_id("08_tea_time")
	elif new_phase == "SERVICE":
		AudioDirector.play_sfx_id("jingle-cafe-open", 0.0)
		AudioDirector.play_music_id("03_paper_lanterns")
	else:
		AudioDirector.play_sfx_id("jingle-cafe-close", 0.0)


func _on_day_ended(_day: int) -> void:
	var wages := 0
	for staff in get_tree().get_nodes_in_group("staff"):
		if "wage" in staff:
			wages += int(staff.wage)
	if wages > 0:
		Economy.spend_money(wages, "Staff Wages")


func _process(delta: float) -> void:
	if GameClock.phase != GameClock.Phase.SERVICE:
		return
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = Economy.get_spawn_interval()
		_try_spawn_customer()


func _try_spawn_customer() -> void:
	var open_table := _find_open_table()
	if open_table == null:
		return
	var customer := customer_scene.instantiate()
	customer.global_position = door_spawn.global_position
	customer.exit_pos = door_spawn.global_position
	if not regulars.is_empty() and randf() < 0.35:
		customer.profile = regulars.pick_random()
	add_child(customer)
	AudioDirector.play_sfx_id("door-bell", 0.03)


func _find_open_table() -> Node2D:
	for child in get_tree().get_nodes_in_group("table"):
		if not child.is_reserved and child.current_customer == null:
			return child
	return null


func _merge_recipes(target: Array, extras: Array[Recipe]) -> void:
	for r in extras:
		var exists := false
		for existing in target:
			if existing != null and existing.id == r.id:
				exists = true
				break
		if not exists:
			target.append(r)

func _on_mystery_unlocked() -> void:
	AudioDirector.play_music_id("10_last_piece")
	Journal.add_entry(
		"grandma_final",
		"Grandma's Letter",
		"The 11:45 train left the night the line shut down. Grandma hid the note and key behind the fuse box, and asked whoever reopened the diner to keep it going."
	)
	$DialogueBox.show_dialogue([
		{ "speaker": "Grandma's Letter", "text": "If Bill, Mina, and Juno told you about the 11:45 train, you know the truth now. The line shut down overnight and everyone left quietly." },
		{ "speaker": "Grandma's Letter", "text": "I stayed because somebody had to feed whoever was left. Thanks for keeping the diner open." },
	])
