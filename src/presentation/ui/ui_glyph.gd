class_name UiGlyph
extends Control
## Shows the key or gamepad button of an action, following the last device used.

const KEYS := {KEY_ESCAPE: "Esc", KEY_ENTER: "Enter", KEY_SPACE: "Space", KEY_SHIFT: "Shift", KEY_LEFT: "←", KEY_RIGHT: "→", KEY_UP: "↑", KEY_DOWN: "↓"}
const XBOX := {0: "A", 1: "B", 2: "X", 3: "Y", 4: "View", 6: "Menu", 7: "L3", 9: "LB", 10: "RB", 11: "D-pad ↑", 12: "D-pad ↓", 13: "←", 14: "→"}
const SONY := {0: "×", 1: "○", 2: "□", 3: "△", 4: "Create", 6: "Options", 7: "L3", 9: "L1", 10: "R1", 11: "D-pad ↑", 12: "D-pad ↓", 13: "←", 14: "→"}

static var using_pad := false
static var _sony := false

var action := ""
var fixed := false ## keeps showing its first device, for the controls table
var _shown_pad := false


static func make(action_name: String) -> UiGlyph:
	var node := UiGlyph.new()
	node.action = action_name
	node._shown_pad = using_pad
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	node._fit()
	return node


## A panel with the key of an action and what it does, centered across the screen; the caller sets its height.
static func prompt(action_name: String, words: Label) -> PanelContainer:
	var panel := UiTheme.panel({"pad": Vector2(26, 12), "fill": Color(UiTheme.GLASS, 0.9)})
	var row := UiTheme.box(false, 12)
	panel.add_child(row)
	row.add_child(make(action_name))
	row.add_child(words)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	return panel


static func make_fixed(action_name: String, pad: bool) -> UiGlyph:
	var node := make(action_name)
	node.fixed = true
	node._shown_pad = pad
	node._fit()
	return node


static func text_for(action_name: String, pad: bool) -> String:
	for event in InputMap.action_get_events(action_name) if InputMap.has_action(action_name) else []:
		if pad and event is InputEventJoypadButton:
			return UiTheme.t((SONY if _sony else XBOX).get(event.button_index, str(event.button_index)))
		if not pad and event is InputEventKey:
			var code: int = event.physical_keycode if event.physical_keycode else event.keycode
			return UiTheme.t(KEYS.get(code, OS.get_keycode_string(code)))
	return "?"


static func note_event(event: InputEvent) -> void:
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		using_pad = true
		var pad_name := Input.get_joy_name(event.device).to_lower()
		_sony = pad_name.contains("ps4") or pad_name.contains("ps5") or pad_name.contains("sony") or pad_name.contains("dual")
	elif event is InputEventKey or event is InputEventMouseButton:
		using_pad = false


func _input(event: InputEvent) -> void:
	note_event(event)
	refresh()


func refresh() -> void:
	if not fixed and _shown_pad != using_pad:
		_shown_pad = using_pad
		_fit()
		queue_redraw()


func _fit() -> void:
	var text := text_for(action, _shown_pad)
	custom_minimum_size = Vector2(maxf(32.0, UiTheme.bold_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 18.0), 32)


func _draw() -> void:
	var text := text_for(action, _shown_pad)
	var font := UiTheme.bold_font()
	var ink := UiTheme.DEEP
	if _shown_pad and text.length() == 1:
		draw_circle(size * 0.5, 15.0, UiTheme.TEXT)
	else:
		draw_colored_polygon(UiNotch.outline(Rect2(0, 1, size.x, size.y - 2), 5.0), UiTheme.TEXT)
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	var base := size.y * 0.5 + (font.get_ascent(17) - font.get_descent(17)) * 0.5
	draw_string(font, Vector2((size.x - wide) * 0.5, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, ink)
