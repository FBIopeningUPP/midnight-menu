class_name Actor2D
extends CharacterBody2D

@export var speed: float = 70

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func move_in_dir(dir: Vector2) -> void:
	velocity = dir * speed
	move_and_slide()
	if dir.x != 0:
		sprite.flip_h = dir.x < 0
	if sprite.sprite_frames != null:
		if dir.length() > 0.1 and sprite.sprite_frames.has_animation("walk"):
			sprite.play("walk")
		elif sprite.sprite_frames.has_animation("idle"):
			sprite.play("idle")

func move_toward_pos(pos: Vector2) -> void:
	var dir := (pos - global_position).normalized()
	move_in_dir(dir)

func play_idle() -> void:
	velocity = Vector2.ZERO
	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation("idle"):
		sprite.play("idle")
