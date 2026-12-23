class_name UiTheme
extends RefCounted
## Workshop manual look: palette, fonts and the shared Theme, all built in code.

const INK := Color("1f2440")
const SOFT := Color("55546a") ## secondary text
const INDIGO := Color("34508c")
const SEA := Color("2f9fa8")
const PAPER := Color("f3eddd")
const SHEET := Color("fcf9f0")
const AGED := Color("e2dac5")
const SEAL := Color("c6402a") ## vermilion deep enough for cream lettering
const SEAL_TEXT := Color("a9321f")
const GOOD := Color("3d7a35")
const BRASS := Color("c9984a")
const WOOD := Color("8a5a3c")
const ELEMENTS := {"golpe": Color("c6402a"), "disparo": Color("b07a22"), "corte": Color("1f7f8a"), "chispa": Color("76559f")}
const ELEMENT_NAMES := {"golpe": "Golpe", "disparo": "Disparo", "corte": "Corte", "chispa": "Chispa", "": "Apoyo"}
const SLOT_NAMES := {"head": "Cabeza", "torso": "Pecho", "arm_r": "Brazo der.", "arm_l": "Brazo izq.", "legs": "Piernas"}

static var _theme: Theme
static var _body: Font
static var _bold: Font
static var _heading: Font


static func body_font() -> Font:
	if _body == null:
		_body = _system(["Yu Gothic UI", "Segoe UI", "Hiragino Sans", "Avenir Next", "Noto Sans", "Roboto"], 500)
	return _body


static func bold_font() -> Font:
	if _bold == null:
		_bold = _system(["Yu Gothic UI", "Segoe UI", "Hiragino Sans", "Avenir Next", "Noto Sans", "Roboto"], 700)
	return _bold


## Drafting-table lettering: the DIN family used in technical drawings.
static func heading_font() -> Font:
	if _heading == null:
		_heading = _system(["Bahnschrift", "DIN Alternate", "DIN Condensed", "Segoe UI", "Roboto Condensed", "Noto Sans"], 700)
	return _heading


static func _system(names: Array, weight: int) -> SystemFont:
	var font := SystemFont.new()
	font.font_names = PackedStringArray(names)
	font.font_weight = weight
	font.allow_system_fallback = true
	font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	return font


## Translates a source text. Every widget below calls it, so callers only translate before formatting.
static func t(source: String) -> String:
	if source == "":
		return ""
	var whole := String(TranslationServer.translate(source))
	return whole if whole != source else I18n.text(source)


static func label(text: String, size := 20, color := INK, style := "body") -> Label:
	var node := Label.new()
	node.text = t(text)
	node.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	node.add_theme_font_override("font", {"body": body_font(), "bold": bold_font(), "heading": heading_font()}[style])
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


## Multi-line label. It needs a width to wrap against, given by its container.
static func paragraph(text: String, size := 20, color := INK) -> Label:
	var node := label(text, size, color)
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.custom_minimum_size.x = 120
	return node


static func box(vertical: bool, gap := 12) -> BoxContainer:
	var node: BoxContainer = VBoxContainer.new() if vertical else HBoxContainer.new()
	node.add_theme_constant_override("separation", gap)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func panel(options := {}) -> PanelContainer:
	var node := PanelContainer.new()
	var base := {"fill": SHEET, "notch": 14.0, "bolts": true, "pad": Vector2(26, 22), "drop": Vector2(4, 5)}
	base.merge(options, true)
	node.add_theme_stylebox_override("panel", UiNotch.make(base))
	return node


## Thin hand-ruled divider.
static func rule(color := Color(INK, 0.28)) -> Control:
	var node := ColorRect.new()
	node.color = color
	node.custom_minimum_size.y = 1.5
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func money(amount: int) -> String:
	var digits := str(absi(amount))
	var out := ""
	while digits.length() > 3:
		out = ("," if I18n.language() == "en" else ".") + digits.right(3) + out
		digits = digits.left(-3)
	return ("-" if amount < 0 else "") + digits + out


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = 20
	t.set_color("font_color", "Label", INK)
	t.set_stylebox("panel", "PanelContainer", UiNotch.make({"fill": SHEET, "bolts": true, "notch": 14.0, "pad": Vector2(26, 22)}))
	var ring := UiNotch.make({"fill": Color.TRANSPARENT, "line": SEAL, "width": 4.0, "notch": 9.0, "grow": 4.0})
	var pad := Vector2(22, 9)
	t.set_font("font", "Button", bold_font())
	t.set_font_size("font_size", "Button", 21)
	t.set_stylebox("normal", "Button", UiNotch.make({"fill": SHEET, "pad": pad, "drop": Vector2(2, 3)}))
	t.set_stylebox("hover", "Button", UiNotch.make({"fill": Color.WHITE, "pad": pad, "drop": Vector2(2, 3)}))
	t.set_stylebox("pressed", "Button", UiNotch.make({"fill": AGED, "pad": pad}))
	t.set_stylebox("disabled", "Button", UiNotch.make({"fill": Color(AGED, 0.55), "line": Color(INK, 0.35), "pad": pad}))
	t.set_stylebox("focus", "Button", ring)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(state, "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(INK, 0.5))
	# Vermilion stamp for the main action of a screen.
	t.set_type_variation("StampButton", "Button")
	t.set_font("font", "StampButton", heading_font())
	t.set_font_size("font_size", "StampButton", 24)
	var stamp := {"line": SEAL_TEXT, "pad": Vector2(28, 11), "inner": Color(PAPER, 0.75), "drop": Vector2(2, 3)}
	for state in {"normal": SEAL, "hover": Color("d54c34"), "pressed": SEAL_TEXT}:
		var options := stamp.duplicate()
		options.fill = {"normal": SEAL, "hover": Color("d54c34"), "pressed": SEAL_TEXT}[state]
		t.set_stylebox(state, "StampButton", UiNotch.make(options))
	t.set_stylebox("disabled", "StampButton", UiNotch.make({"fill": Color(AGED, 0.55), "line": Color(INK, 0.35), "pad": Vector2(28, 11)}))
	t.set_stylebox("focus", "StampButton", UiNotch.make({"fill": Color.TRANSPARENT, "line": INK, "width": 4.0, "grow": 5.0}))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(state, "StampButton", SHEET)
	t.set_color("font_disabled_color", "StampButton", Color(INK, 0.5))
	t.set_stylebox("normal", "LineEdit", UiNotch.make({"fill": Color.WHITE, "pad": Vector2(18, 10)}))
	t.set_stylebox("focus", "LineEdit", ring)
	t.set_font("font", "LineEdit", bold_font())
	t.set_font_size("font_size", "LineEdit", 26)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", SEAL)
	t.set_color("font_placeholder_color", "LineEdit", Color(INK, 0.45))
	t.set_color("selection_color", "LineEdit", Color(BRASS, 0.45))
	var track := StyleBoxFlat.new()
	track.bg_color = Color(INK, 0.12)
	track.content_margin_left = 5
	track.content_margin_right = 5
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = INDIGO
	t.set_stylebox("scroll", "VScrollBar", track)
	t.set_stylebox("scroll_focus", "VScrollBar", track)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(state, "VScrollBar", grabber)
	_theme = t
	return t
