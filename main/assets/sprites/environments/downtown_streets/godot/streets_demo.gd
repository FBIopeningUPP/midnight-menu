# Demo: arrow keys / WASD or drag to pan, mouse wheel to zoom. Doors open when the mouse comes near them.
extends "streets_loader.gd"

var _open := {}
var cam: Camera2D


func _ready() -> void:
	super._ready()
	cam = Camera2D.new()
	cam.zoom = Vector2(3, 3)
	cam.position = Vector2(270, 180)
	add_child(cam)
	cam.make_current()


func _process(dt: float) -> void:
	var v := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	cam.position += v * 240.0 * dt / cam.zoom.x
	var mp := get_global_mouse_position()
	for d in doors:
		var near := mp.distance_to(door_center(d)) < 28.0
		if near != _open.get(d, false):
			_open[d] = near
			set_door(d, near)


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT:
		cam.position -= ev.relative / cam.zoom.x
	elif ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam.zoom = (cam.zoom * 1.25).clamp(Vector2(1, 1), Vector2(8, 8))
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam.zoom = (cam.zoom / 1.25).clamp(Vector2(1, 1), Vector2(8, 8))
