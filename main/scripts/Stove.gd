class_name Stove
extends StaticBody2D

const STAND_OFFSET := Vector2(0, 14)

signal dish_cooked(recipe: Recipe, quality: String)

enum State {IDLE, COOKING, READY, BURNT}

@export var recipes: Array[Recipe] = []
var _recipe_idx: int = 0
var current_recipe: Recipe:
	get: return recipes[_recipe_idx] if not recipes.is_empty() else null
@export var burn_time: float = 4
@export var build_prop_id: String = "diner_stove"

var state: State = State.IDLE
var _timer: float = 0
var _player: Node2D = null
var _fx_steam: AnimatedSprite2D
var _fx_smoke: AnimatedSprite2D
var last_quality: String = "good"
@onready var prompt: Label = $PromptLabel
@onready var interact_zone: Area2D = $InteractZone
@onready var cook_bar: ProgressBar = $CookBar
func _ready() -> void:
	interact_zone.body_entered.connect(_on_body_entered)
	interact_zone.body_exited.connect(_on_body_exited)
	_update_prompt()
	add_to_group("stove")
	cook_bar.visible = false
	_fx_steam = FX.create_loop(self, "steam", Vector2(0, -10))
	_fx_smoke = FX.create_loop(self, "burnt_smoke", Vector2(0, -10))

func _process(delta: float) -> void:
	if current_recipe == null:
		return
	if state == State.COOKING:
		_timer += delta
		var effective_time := maxf(current_recipe.cook_time * _get_bonuses().speed_mult, 0.1)
		prompt.text = "%d%%" % int((_timer / effective_time) * 100)
		if _timer >= effective_time:
			state = State.READY
			_timer = 0
			AudioDirector.play_sfx_id("order-ready", 0.0)
			_update_prompt()
			return
		cook_bar.visible = true
		cook_bar.value = (_timer / effective_time) * 100
	elif state == State.READY:
		_timer += delta
		if _timer >= burn_time:
			state = State.BURNT
			_timer = 0
			_update_prompt()
			return
		if _timer < _get_bonuses().perfect_window:
			cook_bar.modulate = Color(1, 0.9, 0.3)
			if _player != null:
				prompt.text = "[E] PERFECT!"
			else:
				prompt.text = "PERFECT!"
		else:
			cook_bar.modulate = Color(0.9, 0.5, 0.3)
			if _player != null:
				prompt.text = "[E] Grab"
			else:
				prompt.text = "READY!"
				
func _unhandled_input(event: InputEvent) -> void:
	if _player and event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_handle_interact()
	if _player != null and state == State.IDLE and Input.is_action_just_pressed("switch_recipe"):
		if recipes.size() > 1:
			_recipe_idx = (_recipe_idx + 1) % recipes.size()
			_update_prompt()

func _handle_interact() -> void:
	if current_recipe == null:
		return
	match state:
		State.IDLE:
			try_cook(current_recipe)
		State.COOKING, State.READY:
			if _player.held_recipe != null:
				return
			var dish := try_grab()
			if dish != null:
				_player.pick_up(dish, last_quality)
		State.BURNT:
			state = State.IDLE
			_timer = 0
			cook_bar.visible = false
			cook_bar.modulate = Color.WHITE
	_update_prompt()

func _update_prompt() -> void:
	if current_recipe == null:
		prompt.text = "No Recipe"
		return
	var near := _player != null
	if not near and state == State.IDLE:
		prompt.text = ""
		return

	match state:
		State.IDLE:
			prompt.text = "[E] %s\n[Q] Next" % current_recipe.display_name if near else ""
		State.COOKING:
			pass
		State.READY:
			if not near:
				prompt.text = "READY!"
			elif _player.held_recipe != null:
				prompt.text = "Hands full!"
			else:
				prompt.text = "[E] Grab"
		State.BURNT:
			prompt.text = "[E] Clear Burnt" if near else "BURNT!"
	if _fx_steam != null:
		_fx_steam.visible = (state == State.COOKING or state == State.READY)
	if _fx_smoke != null:
		_fx_smoke.visible = (state == State.BURNT)

func _on_body_entered(body: Node2D) -> void:
	if body.name == "Player":
		_player = body
		_update_prompt()

func _on_body_exited(body: Node2D) -> void:
	if body.name == "Player":
		_player = null
		_update_prompt()

func _has_all_ingredients() -> bool:
	for ing_id in current_recipe.ingredients:
		var needed: int = current_recipe.ingredients[ing_id]
		if not Inventory.has_ingredient(ing_id, needed):
			return false
	return true

func _consume_ingredients() -> void:
	for ing_id in current_recipe.ingredients:
		var needed: int = current_recipe.ingredients[ing_id]
		Inventory.use_ingredient(ing_id, needed)

func try_cook(recipe: Recipe) -> bool:
	if state != State.IDLE or recipe == null:
		return false
	var idx := recipes.find(recipe)
	if idx != -1:
		_recipe_idx = idx
	if not _has_all_ingredients():
		prompt.text = "Need Ingredients!"
		return false
	_consume_ingredients()
	state = State.COOKING
	_timer = 0
	AudioDirector.play_sfx(preload("res://assets/audio/sfx/cafe/sizzle.wav"))
	_update_prompt()
	return true

func try_grab() -> Recipe:
	if current_recipe == null:
		return null
	if state == State.COOKING and _timer >= current_recipe.cook_time * 0.5:
		last_quality = "undercooked"
	elif state == State.READY:
		last_quality = "perfect" if _timer < _get_bonuses().perfect_window else "good"
	else:
		return null
	
	var dish := current_recipe
	state = State.IDLE
	_timer = 0
	cook_bar.visible = false
	cook_bar.modulate = Color.WHITE
	if last_quality == "perfect":
		AudioDirector.play_sfx_id("jingle-perfect-order", 0.0)
		FX.play_sheet_once(get_parent(), "parry_flash_ember", global_position + Vector2(0, -10))
	dish_cooked.emit(dish, last_quality)
	_update_prompt()
	return dish

func _get_bonuses() -> KitchenBonuses:
	if BuildManager.instance:
		return DinerStats.get_kitchen_bonuses(BuildManager.instance.placed)
	return KitchenBonuses.new()

func get_stand_pos() -> Vector2:
	return global_position + STAND_OFFSET
