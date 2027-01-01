class_name UIAnim
extends RefCounted

static func pop_in(control: Control, duration: float = 0.22) -> void:
	AudioDirector.play_sfx_id("menu-open", 0.02)
	control.visible = true
	control.pivot_offset = control.size * 0.5
	control.scale = Vector2(0.85, 0.85)
	control.modulate.a = 0
	
	var tw := control.create_tween().set_parallel(true)
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(control, "scale", Vector2.ONE, duration)
	tw.tween_property(control, "modulate:a", 1, duration * 0.7)
	
static func pop_out(control: Control, duration: float = 0.14) -> void:
	AudioDirector.play_sfx_id("menu-close", 0.02)
	control.pivot_offset = control.size * 0.5
	var tw := control.create_tween().set_parallel(true)
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(control, "scale", Vector2(0.9, 0.9), duration)
	tw.tween_property(control, "modulate:a", 0.0, duration)
	tw.chain().tween_callback(func(): control.visible = false)

static func slide_up_in(control: Control, offset_px: float = 40.0, duration: float = 0.22) -> void:
	AudioDirector.play_sfx_id("menu-open", 0.02)
	var target_y: float = control.get_meta("rest_y", control.position.y)
	control.set_meta("rest_y", target_y)
	control.visible = true
	control.position.y = target_y + offset_px
	control.modulate.a = 0.0
	var tw := control.create_tween().set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(control, "position:y", target_y, duration)
	tw.tween_property(control, "modulate:a", 1.0, duration * 0.7)

static func slide_down_out(control: Control, offset_px: float = 40.0, duration: float = 0.16) -> void:
	AudioDirector.play_sfx_id("menu-close", 0.02)
	var target_y: float = control.get_meta("rest_y", control.position.y)
	var tw := control.create_tween().set_parallel(true)
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(control, "position:y", target_y + offset_px, duration)
	tw.tween_property(control, "modulate:a", 0.0, duration)
	tw.chain().tween_callback(func():
		control.visible = false
		control.position.y = target_y
	)

static func attach_bounce(btn: BaseButton, hover_scale: float = 1.06) -> void:
	btn.mouse_entered.connect(func():
		if btn.disabled:
			return
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2(hover_scale, hover_scale), 0.12)
	)
	btn.mouse_exited.connect(func():
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.1)
	)
	btn.button_down.connect(func():
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2(1, 1), 0.06)
	)
	btn.button_up.connect(func():
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2(hover_scale, hover_scale), 0.1)
	)
