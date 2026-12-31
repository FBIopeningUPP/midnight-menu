class_name Actor2D
extends CharacterBody2D

@export var speed: float = 70

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

func move_in_dir(dir: Vector2) -> void:
	velocity = dir * speed
	move_and_slide()
	if absf(dir.x) > 0.01:
		sprite.flip_h = dir.x < 0.0
	_play_anim("walk" if dir.length_squared() > 0.01 else "idle")

func move_toward_pos(pos: Vector2) -> void:
	var to_target := pos - global_position
	if to_target.length_squared() < 0.01:
		play_idle()
		return
	move_in_dir(to_target.normalized())

func play_idle() -> void:
	velocity = Vector2.ZERO
	_play_anim("idle")

func _play_anim(anim_name: String) -> void:
	if sprite.sprite_frames == null:
		return
	if sprite.sprite_frames.has_animation(anim_name) and sprite.animation != anim_name:
		sprite.play(anim_name)
