extends Node

const ANIM_ROOT := "res://assets/sprites/food/slopbot_cooking/anim/"

var _frames_cache: Dictionary = {}

func play_once(parent: Node, anim_name: String, world_pos: Vector2, fps: float = 10) -> void:
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = _get_frames(anim_name, fps, false)
	spr.global_position = world_pos
	spr.z_index = 25
	parent.add_child(spr)
	spr.play(anim_name)
	spr.animation_finished.connect(spr.queue_free)
	
func create_loop(parent: Node2D, anim_name: String, local_pos: Vector2, fps: float = 9) -> AnimatedSprite2D:
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = _get_frames(anim_name, fps, true)
	spr.position = local_pos
	spr.z_index = 10
	spr.visible = false
	parent.add_child(spr)
	spr.play(anim_name)
	return spr

func _get_frames(anim_name: String, fps: float, looping: bool) -> SpriteFrames:
	var key := "%s_%s" % [anim_name, str(looping)]
	if _frames_cache.has(key):
		return _frames_cache[key]
	var sf := SpriteFrames.new()
	sf.add_animation(anim_name)
	sf.set_animation_speed(anim_name, fps)
	sf.set_animation_loop(anim_name, looping)
	
	for i in 4:
		var path := "%s%s_%02d.png" % [ANIM_ROOT, anim_name, i]
		if ResourceLoader.exists(path):
			sf.add_frame(anim_name, load(path))
	_frames_cache[key] = sf
	return sf
