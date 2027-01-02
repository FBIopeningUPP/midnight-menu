extends Node2D

const FRAMES := preload("res://resources/animations/player_frames.tres")

var _walkers: Array[Dictionary] = []


func _ready() -> void:
	var defs := [
		[40.0, 150.0, 20.0, 265.0, 26.0, Color(0.85, 0.72, 0.65)],
		[210.0, 150.0, 20.0, 265.0, 22.0, Color(0.68, 0.82, 0.95)],
		[360.0, 150.0, 356.0, 505.0, 24.0, Color(0.92, 0.80, 0.58)],
		[110.0, 248.0, 20.0, 265.0, 28.0, Color(0.75, 0.90, 0.78)],
		[460.0, 248.0, 356.0, 510.0, 20.0, Color(0.88, 0.70, 0.84)],
	]

	for d in defs:
		var spr := AnimatedSprite2D.new()
		spr.sprite_frames = FRAMES
		spr.modulate = d[5]
		spr.position = Vector2(d[0], d[1])
		spr.offset = Vector2(0, -8)
		spr.play("walk")
		add_child(spr)

		_walkers.append({
			"node": spr,
			"min_x": d[2],
			"max_x": d[3],
			"speed": d[4],
			"dir": 1.0 if randf() > 0.5 else -1.0,
			"pause": 0.0,
		})

func _process(delta: float) -> void:
	for w in _walkers:
		var spr: AnimatedSprite2D = w["node"]
		if w["pause"] > 0.0:
			w["pause"] -= delta
			if w["pause"] <= 0.0:
				spr.play("walk")
			continue
		
		if not is_instance_valid(spr):
			continue

		spr.position.x += w["dir"] * w["speed"] * delta
		spr.flip_h = w["dir"] < 0.0

		if spr.position.x <= w["min_x"]:
			spr.position.x = w["min_x"]
			w["dir"] = 1.0
			w["pause"] = randf_range(0.6, 2.0)
			spr.play("idle")
		elif spr.position.x >= w["max_x"]:
			spr.position.x = w["max_x"]
			w["dir"] = -1.0
			w["pause"] = randf_range(0.6, 2.0)
			spr.play("idle")
