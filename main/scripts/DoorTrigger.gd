extends Area2D

@export_file("*.tscn") var target_scene: String = ""

var _entered: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	monitoring = false
	get_tree().create_timer(0.25).timeout.connect(func(): monitoring = true)

func _on_body_entered(body: Node2D) -> void:
	if _entered or target_scene.is_empty():
		return
	if body.name != "Player":
		return
	_entered = true
	get_tree().call_deferred("change_scene_to_file", target_scene)
