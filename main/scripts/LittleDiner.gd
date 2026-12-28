extends Node2D

const WAITER_WAGE := 15
const CHEF_WAGE := 20

@export var customer_scene: PackedScene = preload("res://scenes/Customer.tscn")
@export var spawn_interval: float = 5
@export var regulars: Array[CharacterProfile] = []
var _spawn_timer: float = 5

@onready var door_spawn: Marker2D = $DoorSpawn

func _ready() -> void:
	GameClock.day_ended.connect(_on_day_ended)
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
		for r in extras:
			if not _has_recipe(stove.recipes, r.id):
				stove.recipes.append(r)
	for table in get_tree().get_nodes_in_group("table"):
		for r in extras:
			if not _has_recipe(table.menu_recipes, r.id):
				table.menu_recipes.append(r)
	var bm := get_node_or_null("BuildManager")
	if bm != null:
		for r in extras:
			if not _has_recipe(bm.menu_recipes, r.id):
				bm.menu_recipes.append(r)
	var extra_regulars := CharacterCatalog.build_extras()
	for c in extra_regulars:
		var found := false
		for existing in regulars:
			if existing != null and existing.id == c.id:
				found = true
				break
		if not found:
			regulars.append(c)
	Journal.mystery_unlocked.connect(_on_mystery_unlocked)

func _on_phase_music(new_phase: String) -> void:
	if new_phase == "PREP":
		AudioDirector.play_music_id("08_tea_time")
	elif new_phase == "SERVICE":
		AudioDirector.play_sfx_id("jingle-cafe-open", 0.0)
		AudioDirector.play_music_id("03_paper_lanterns")
	else:
		AudioDirector.play_sfx_id("jingle-cafe-close", 0.0)

func _on_day_ended(_day: int) -> void:
	var wages: int = 0
	for child in get_children():
		if child.is_in_group("waiter"):
			wages += WAITER_WAGE
		elif child.is_in_group("chef"):
			wages += CHEF_WAGE
	if wages > 0:
		Economy.spend_money(wages, "Staff Wages")

func _process(delta: float) -> void:
	if GameClock.phase != GameClock.Phase.SERVICE:
		return
	_spawn_timer -= delta
	if _spawn_timer <= 0:
		_spawn_timer = spawn_interval
		_try_spawn_customer()

func _try_spawn_customer() -> void:
	var open_table := _find_open_table()
	if open_table == null:
		return
	open_table.is_reserved = true
	var customer := customer_scene.instantiate()
	customer.global_position = door_spawn.global_position
	customer.target_table = open_table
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

func _has_recipe(arr: Array, id: String) -> bool:
	for r in arr:
		if r != null and r.id == id:
			return true
	return false

func _on_mystery_unlocked() -> void:
	AudioDirector.play_music_id("10_last_piece")
	Journal.add_entry(
		"grandma_final",
		"The 11:45 Train",
		"Grandma hid the brass station key behind the fuse box. She signed the last ledger for the 11:45 night crew before they headed out."
	)
	$DialogueBox.show_dialogue([
		{ "speaker": "Grandma's Letter", "text": "If you're reading this, Bill still orders burgers, Mina still stares at her ticket stub, and Juno finally checked behind the fuse box." },
		{ "speaker": "Grandma's Letter", "text": "That 11:45 train wasn't an accident. When the rail line shut down, the night crew — Arthur's brother, the signalmen, and three young cooks — caught the last run west for work." },
		{ "speaker": "Grandma's Letter", "text": "Mina stopped the clock at 11:45 so they wouldn't be marked absent. I kept the key behind the fuse box in case the line ever reopened." },
		{ "speaker": "Grandma's Letter", "text": "Unlock the old ticket room when you're ready. Until then, feed whoever steps off the rain-soaked street." },
	])
