extends Area2D

@export_file("*.tscn") var target_scene: String = ""

var _entered: bool = false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if _entered or target_scene.is_empty():
		return
	if body.name != "Player":
		return
	_entered = true
	get_tree().change_scene_to_file(target_scene)
