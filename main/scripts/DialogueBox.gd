extends CanvasLayer

signal dialogue_finished

const CHARS_PER_SEC := 45.0

var _lines: Array[Dictionary] = []
var _idx: int = 0
var _char_progress: float = 0.0
var _typing: bool = false

@onready var panel: PanelContainer = $Panel
@onready var portrait_rect: TextureRect = $Panel/Row/Portrait
@onready var speaker_label: Label = $Panel/Row/VBox/SpeakerLabel
@onready var text_label: RichTextLabel = $Panel/Row/VBox/TextLabel


func _ready() -> void:
	panel.visible = false


func show_dialogue(lines: Array) -> void:
	var incoming: Array[Dictionary] = []
	for line in lines:
		if line is Dictionary:
			incoming.append(line)
	if incoming.is_empty():
		return
	if panel.visible:
		_lines.append_array(incoming)
		return
	_lines = incoming
	_idx = 0
	UIAnim.slide_up_in(panel, 30.0)
	_show_current()


func _process(delta: float) -> void:
	if not panel.visible:
		return

	if _typing:
		_char_progress += delta * CHARS_PER_SEC
		text_label.visible_characters = int(_char_progress)
		if text_label.visible_characters >= text_label.get_total_character_count():
			_typing = false

	if Input.is_action_just_pressed("interact"):
		if _typing:
			# finish line instantly on first press
			text_label.visible_characters = -1
			_typing = false
			return
		_idx += 1
		if _idx >= _lines.size():
			UIAnim.slide_down_out(panel, 30.0)
			dialogue_finished.emit()
		else:
			_show_current()


func _show_current() -> void:
	var line := _lines[_idx]
	speaker_label.text = line.get("speaker", "???")
	text_label.text = line.get("text", "")
	text_label.visible_characters = 0
	_char_progress = 0.0
	_typing = true

	var tex: Texture2D = line.get("portrait", null)
	if tex != null:
		portrait_rect.texture = tex
		portrait_rect.modulate = line.get("tint", Color.WHITE)
		portrait_rect.visible = true
	else:
		portrait_rect.visible = false
