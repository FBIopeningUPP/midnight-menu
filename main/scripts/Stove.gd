extends StaticBody2D

signal dish_cooked(quality: String)

enum State {IDLE, COOKING, READY, BURNT}

@export var cook_time: float = 3
@export var burn_time: float = 4

var state: State = State.IDLE
var _timer: float = 0
var _player_nearby: bool = false

@onready var prompt: Label = $PromptLabel
@onready var interact_zone: Area2D = $InteractZone

func _ready() -> void:
	interact_zone.body_entered.connect(_on_body_entered)
	interact_zone.body_exited.connect(_on_body_exited)
	_update_prompt()

func _process(delta: float) -> void:
	if state == State.COOKING:
		_timer += delta
		prompt.text = "Cooking... %d%%" % int((_timer / cook_time) * 100)
		if _timer >= cook_time:
			state = State.READY
			_timer = 0
			_update_prompt()
	elif state == State.READY:
		_timer += delta
		if _timer >= burn_time:
			state = State.BURNT
			_update_prompt()
	if _player_nearby and Input.is_action_just_pressed("interact"):
		_handle_interact()

func _handle_interact() -> void:
	match state:
		State.IDLE:
			state = State.COOKING
			_timer = 0
		State.READY:
			state = State.IDLE
			_timer = 0
			dish_cooked.emit("perfect")
			print("Tossed burnt food...")
	_update_prompt()

func _update_prompt() -> void:
	if not _player_nearby and state == State.IDLE:
		prompt.text = ""
		return
		
	match state:
		State.IDLE:
			prompt.text = "[E] Cook" if _player_nearby else ""
		State.COOKING:
			pass
		State.READY:
			prompt.text = "[E] Grab! (Hot!)" if _player_nearby else "READY!"
		State.BURNT:
			prompt.text = "[E] Clear Burnt" if _player_nearby else "BURNT!"
	
func _on_body_entered(body: Node2D) -> void:
	if body.name == "Player":
		_player_nearby = true
		_update_prompt() 

func _on_body_exited(body: Node2D) -> void:
	if body.name == "Player":
		_player_nearby = false
		_update_prompt()
