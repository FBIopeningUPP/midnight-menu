extends CharacterBody2D

@export var speed: float = 95.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _physics_process(_delta: float) -> void:
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = dir * speed
	move_and_slide()

	if dir.x != 0:
		sprite.flip_h = dir.x < 0

	if sprite.sprite_frames != null:
		if dir.length() > 0.1 and sprite.sprite_frames.has_animation("walk"):
			sprite.play("walk")
		elif sprite.sprite_frames.has_animation("idle"):
			sprite.play("idle")
