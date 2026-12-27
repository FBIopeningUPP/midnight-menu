extends CanvasLayer

signal dialogue_finished

var _lines: Array[Dictionary] = []
var _idx: int = 0

@onready var panel: PanelContainer = $Panel
@onready var speaker_label: Label = $Panel/VBox/SpeakerLabel
@onready var text_label: RichTextLabel = $Panel/VBox/TextLabel

func _ready() -> void:
	panel.visible = false
	
func show_dialogue(lines: Array) -> void:
	_lines.clear()
	for line in lines:
		if line is Dictionary:
			_lines.append(line)
	if _lines.is_empty():
		return
	_idx = 0
	UIAnim.slide_up_in(panel, 30.0)
	_show_current()

func _process(_delta: float) -> void:
	if not panel.visible:
		return
	if Input.is_action_just_pressed("interact"):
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
