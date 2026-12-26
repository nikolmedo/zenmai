class_name UiTheme
extends RefCounted
## Dark glass look: palette, fonts and the shared Theme, all built in code.

const TEXT := Color("f2f8fb")
const SOFT := Color("9fb6c6") ## secondary text
const CYAN := Color("5fe0e6")
const AMBER := Color("ffb83d") ## only for what is chosen or equipped
const DANGER := Color("ff6b57")
const GOOD := Color("63d98a")
const DEEP := Color("0b1420") ## lettering over bright fills
const GLASS := Color(0.063, 0.11, 0.169, 0.8)
const RAISED := Color(0.13, 0.215, 0.3, 0.86) ## controls lying on glass
const LINE := Color(0.373, 0.878, 0.902, 0.42)
const TRACK := Color(1, 1, 1, 0.13) ## empty stretch of a gauge
const ELEMENTS := {"strike": Color("ff7350"), "shot": Color("ffd24d"), "slash": Color("58b4ff"), "spark": Color("c08bff")}
## Main colour of each family, lifted where the paint is too dark or too pale to tell on glass.
const FAMILIES := {"tsubame": Color("4b83ff"), "kamado": Color("f0483e"), "hanabi": Color("f79a3c"), "shirasagi": Color("8fd6ff"),
	"komainu": Color("a9bd5c"), "kitsune": Color("a57bf5"), "namazu": Color("c3ec55"), "silent": Color("c9cede"), "zenith": Color("ffd98a"),
	"nora": Color("e3a78c")}
const ELEMENT_NAMES := {"strike": "Strike", "shot": "Shot", "slash": "Slash", "spark": "Spark", "": "Support"}
const SLOT_NAMES := {"head": "Head", "torso": "Torso", "arm_r": "Right arm", "arm_l": "Left arm", "legs": "Legs"}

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


## Technical sans of the DIN family.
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


static func label(text: String, size := 20, color := TEXT, style := "body") -> Label:
	var node := Label.new()
	node.text = t(text)
	node.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	node.add_theme_font_override("font", {"body": body_font(), "bold": bold_font(), "heading": heading_font()}[style])
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


## Multi-line label. It needs a width to wrap against, given by its container.
static func paragraph(text: String, size := 20, color := TEXT) -> Label:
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
	var base := {"notch": 18.0, "brackets": true, "pad": Vector2(24, 20)}
	base.merge(options, true)
	node.add_theme_stylebox_override("panel", UiNotch.make(base))
	return node


## Small plate without brackets, for notes, tags and the HUD.
static func chip(options := {}) -> PanelContainer:
	var base := {"notch": 8.0, "brackets": false, "pad": Vector2(16, 8)}
	base.merge(options, true)
	return panel(base)


static func rule(color := Color(CYAN, 0.25)) -> Control:
	var node := ColorRect.new()
	node.color = color
	node.custom_minimum_size.y = 1.0
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func money(amount: int) -> String:
	var digits := str(absi(amount))
	var out := ""
	while digits.length() > 3:
		out = ("," if I18n.language() == "en" else ".") + digits.right(3) + out
		digits = digits.left(-3)
	return ("-" if amount < 0 else "") + digits + out


## Ring around the focused control.
static func ring(notch := 10.0) -> UiNotch:
	return UiNotch.make({"fill": Color.TRANSPARENT, "line": Color("d9fdff"), "width": 2.5, "notch": notch, "grow": 3.0, "glow": 9.0})


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = 20
	t.set_color("font_color", "Label", TEXT)
	t.set_stylebox("panel", "PanelContainer", UiNotch.make({"notch": 18.0, "brackets": true, "pad": Vector2(24, 20)}))
	var inks := ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]
	var pad := Vector2(22, 9)
	t.set_font("font", "Button", bold_font())
	t.set_font_size("font_size", "Button", 20)
	t.set_stylebox("normal", "Button", UiNotch.make({"fill": RAISED, "pad": pad}))
	t.set_stylebox("hover", "Button", UiNotch.make({"fill": RAISED.lightened(0.08), "line": CYAN, "pad": pad}))
	t.set_stylebox("pressed", "Button", UiNotch.make({"fill": RAISED.darkened(0.3), "line": CYAN, "pad": pad}))
	t.set_stylebox("disabled", "Button", UiNotch.make({"fill": Color(RAISED, 0.4), "line": Color(TEXT, 0.16), "pad": pad}))
	t.set_stylebox("focus", "Button", ring())
	for ink in inks:
		t.set_color(ink, "Button", TEXT)
	t.set_color("font_disabled_color", "Button", Color(TEXT, 0.4))
	# Main action of a screen: solid cyan.
	t.set_type_variation("StampButton", "Button")
	t.set_font("font", "StampButton", heading_font())
	t.set_font_size("font_size", "StampButton", 23)
	var fills := {"normal": CYAN, "hover": CYAN.lightened(0.25), "pressed": CYAN.darkened(0.2)}
	for state in fills:
		t.set_stylebox(state, "StampButton", UiNotch.make({"fill": fills[state], "line": Color("d9fdff"), "sheen": 0.25, "pad": Vector2(28, 11)}))
	t.set_stylebox("disabled", "StampButton", UiNotch.make({"fill": Color(RAISED, 0.5), "line": Color(TEXT, 0.16), "pad": Vector2(28, 11)}))
	t.set_stylebox("focus", "StampButton", UiNotch.make({"fill": Color.TRANSPARENT, "line": Color.WHITE, "width": 2.5, "grow": 5.0, "glow": 10.0}))
	for ink in inks:
		t.set_color(ink, "StampButton", DEEP)
	t.set_color("font_disabled_color", "StampButton", Color(TEXT, 0.5))
	t.set_stylebox("normal", "LineEdit", UiNotch.make({"fill": Color(DEEP, 0.85), "pad": Vector2(18, 10)}))
	t.set_stylebox("focus", "LineEdit", ring())
	t.set_font("font", "LineEdit", bold_font())
	t.set_font_size("font_size", "LineEdit", 25)
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("caret_color", "LineEdit", AMBER)
	t.set_color("font_placeholder_color", "LineEdit", Color(TEXT, 0.4))
	t.set_color("selection_color", "LineEdit", Color(CYAN, 0.35))
	var track := StyleBoxFlat.new()
	track.bg_color = TRACK
	track.content_margin_left = 3
	track.content_margin_right = 3
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = Color(CYAN, 0.75)
	t.set_stylebox("scroll", "VScrollBar", track)
	t.set_stylebox("scroll_focus", "VScrollBar", track)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(state, "VScrollBar", grabber)
	_theme = t
	return t
