extends CanvasLayer

@onready var panel: PanelContainer = $Panel
@onready var close_btn: Button = $Panel/VBox/Header/CloseBtn
@onready var entries_list: VBoxContainer = $Panel/VBox/Scroll/EntriesList

func _ready() -> void:
	panel.visible = false
	close_btn.pressed.connect(func(): UIAnim.pop_out(panel))
	Journal.entry_added.connect(func(_e): if panel.visible : _rebuild())
	UIAnim.attach_bounce(close_btn)
	
func toggle_journal() -> void:
	if panel.visible:
		UIAnim.pop_out(panel)
	else:
		_rebuild()
		UIAnim.pop_in(panel)

func _rebuild() -> void:
	for child in entries_list.get_children():
		child.queue_free()
	var found := 0
	for cid in Journal.KEY_CLUES:
		if Journal.has_entry(cid):
			found += 1
	$Panel/VBox/Header/TitleLabel.text = (
		"Grandma's Journal ✓" if Journal.mystery_solved
		else "Grandma's Journal (%d/%d)" % [found, Journal.KEY_CLUES.size()]
	)
	if Journal.entries.is_empty():
		var empty := Label.new()
		empty.text = "No clues yet. Serve regulars to hear their stories."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		entries_list.add_child(empty)
		return
	for e in Journal.entries:
		var title := Label.new()
		title.text = "Day %d · %s" % [e.get("day", 1), e.get("title", "???")]
		title.modulate = Color(1.0, 0.88, 0.62)
		entries_list.add_child(title)
		
		var body := Label.new()
		body.text = e.get("text", "")
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		entries_list.add_child(body)
		
		var sep := HSeparator.new()
		entries_list.add_child(sep)
