class_name FX
extends RefCounted

const FX_ROOT := "res://assets/sprites/vfx/tiny_pixel_fx/sheets_32px/"
const ANIM_ROOT := "res://assets/sprites/food/slopbot_cooking/anim/"

static var _frames_cache: Dictionary = {}

static func play_once(parent: Node, anim_name: String, world_pos: Vector2, fps: float = 10) -> void:
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = _get_frames(anim_name, fps, false)
	spr.global_position = world_pos
	spr.z_index = 25
	parent.add_child(spr)
	spr.play(anim_name)
	spr.animation_finished.connect(spr.queue_free)
	
static func create_loop(parent: Node2D, anim_name: String, local_pos: Vector2, fps: float = 9) -> AnimatedSprite2D:
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = _get_frames(anim_name, fps, true)
	spr.position = local_pos
	spr.z_index = 10
	spr.visible = false
	parent.add_child(spr)
	spr.play(anim_name)
	return spr

static func _get_frames(anim_name: String, fps: float, looping: bool) -> SpriteFrames:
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
	
static func play_sheet_once(parent: Node, sheet_name: String, world_pos: Vector2, fps: float = 16, scale_amt: float = 0.75) -> void:
	var sf := _get_sheet_frames(sheet_name, fps)
	if sf == null:
		return
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = sf
	spr.global_position = world_pos
	spr.scale = Vector2(scale_amt, scale_amt)
	spr.z_index = 26
	parent.add_child(spr)
	spr.play(sheet_name)
	spr.animation_finished.connect(spr.queue_free)

static func _get_sheet_frames(sheet_name: String, fps: float) -> SpriteFrames:
	var key := "sheet_" + sheet_name
	if _frames_cache.has(key):
		return _frames_cache[key]
	var path := FX_ROOT + sheet_name + ".png"
	if not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = load(path)
	var sf := SpriteFrames.new()
	sf.add_animation(sheet_name)
	sf.set_animation_speed(sheet_name, fps)
	sf.set_animation_loop(sheet_name, false)
	
	for i in 8:
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(i * 32, 0, 32, 32)
		sf.add_frame(sheet_name, atlas)
	_frames_cache[key] = sf
	return sf
