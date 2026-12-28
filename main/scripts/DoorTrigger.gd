extends Area2D

@export_file("*.tscn") var target_scene: String = ""
@export var door_label: String = "EXIT"

@onready var mat: ColorRect = $Mat
@onready var prompt: Label = $PromptLabel

var _pulse_t: float = 0
var _armed: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	prompt.text = door_label
	await get_tree().create_timer(0.35).timeout
	_armed = true

func _process(delta: float) -> void:
	_pulse_t += delta * 3
	var a := 0.35 + (sin(_pulse_t) * 0.2 + 0.2)
	mat.color.a = a
	prompt.modulate.a = 0.65 + (sin(_pulse_t) * 0.25 + 0.1)

func _on_body_entered(body: Node2D) -> void:
	if _armed and body.name == "Player" and target_scene != "":
		get_tree().call_deferred("change_scene_to_file", target_scene)
