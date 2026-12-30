class_name UiConfirm
extends Control
## Small yes/no note over a dimmed page.

signal answered(accepted: bool)

var _no: UiButton


static func make(text: String, yes: String, no := "Never mind", heading: Control = null) -> UiConfirm:
	var node := UiConfirm.new()
	var column := UiTheme.box(true, 26)
	lay_card(node, column)
	if heading:
		column.add_child(heading)
	var words := UiTheme.paragraph(text, 21 if heading else 24, UiTheme.SOFT if heading else UiTheme.TEXT)
	words.custom_minimum_size.x = 520
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(words)
	var row := UiTheme.box(false, 20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)
	node._no = UiButton.make(no, func() -> void: node.answered.emit(false))
	node._no.sound = "cancel"
	row.add_child(node._no)
	row.add_child(UiButton.make(yes, func() -> void: node.answered.emit(true), true))
	return node


## Dims everything under `cover` and puts `content` on a card in the middle.
static func lay_card(cover: Control, content: Control) -> void:
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(UiTheme.DEEP, 0.6)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover.add_child(center)
	var panel := UiTheme.panel({"pad": Vector2(40, 32), "fill": Color(UiTheme.GLASS, 0.96)})
	center.add_child(panel)
	panel.add_child(content)


func _ready() -> void:
	_no.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		answered.emit(false)
