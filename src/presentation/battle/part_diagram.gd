class_name PartDiagram
extends Control
## Hologram of the target. Every part is a focusable label tied to the drawing by a leader line.

signal chosen(slot: String)
signal focused(slot: String)

const SIZE := Vector2(570, 500)
const LABEL := Vector2(160, 74)
const PLACES := {"head": Vector2(22, 78), "arm_r": Vector2(22, 208), "torso": Vector2(388, 130), "arm_l": Vector2(388, 260), "legs": Vector2(22, 338)}
const ANCHORS := {"head": Vector2(36, 16), "arm_r": Vector2(9, 84), "torso": Vector2(66, 54), "arm_l": Vector2(91, 86), "legs": Vector2(33, 126)}
const DRAWING := Vector2(187, 112)
const SCALE := 2.02

var _target: Battler
var _facts := {} ## slot -> {hp, max, damage, breaks, works}
var _title := ""
var _chance := 0.0
var _hits := 1
var _factor := 1.0
var _lit := "torso"
var _labels := {}
var _paper := UiNotch.make({"brackets": true, "notch": 18.0, "fill": Color(UiTheme.GLASS, 0.88)})


func _init() -> void:
	custom_minimum_size = SIZE
	size = SIZE


func open(battle: Battle, actor: Fighter, target: Battler, action: Dictionary) -> void:
	_target = target
	_title = I18n.text(action.name)
	_chance = battle.hit_chance(actor, target.fighter, action)
	_hits = int(action.get("hits", 1))
	_factor = Battle.element_factor(action.get("element", ""), target.fighter.element())
	var damage := battle.expected_hit(actor, target.fighter, action)
	for slot in Catalog.SLOTS:
		var part: Dictionary = target.fighter.parts[slot]
		_facts[slot] = {"hp": part.hp, "max": part.max_hp, "damage": roundi(damage), "breaks": damage * _hits >= part.hp, "works": target.fighter.works(slot)}
		var label := Button.new()
		label.position = PLACES[slot]
		label.size = LABEL
		label.disabled = not _facts[slot].works
		label.focus_mode = Control.FOCUS_NONE if label.disabled else Control.FOCUS_ALL
		for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
			label.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		label.draw.connect(_draw_label.bind(label, slot))
		label.pressed.connect(func() -> void: chosen.emit(slot))
		if not label.disabled:
			label.mouse_entered.connect(label.grab_focus)
		label.focus_entered.connect(func() -> void:
			_lit = slot
			Audio.play("move")
			focused.emit(slot)
			queue_redraw())
		add_child(label)
		_labels[slot] = label
	_link()


## Arrow keys follow the drawing; broken parts are skipped.
func _link() -> void:
	var ways := {
		"head": {"right": ["torso", "arm_l"], "bottom": ["arm_r", "legs", "torso"]},
		"arm_r": {"top": ["head", "torso"], "bottom": ["legs"], "right": ["arm_l", "torso"]},
		"torso": {"left": ["head", "arm_r", "legs"], "bottom": ["arm_l", "legs"], "top": ["head"]},
		"arm_l": {"top": ["torso", "head"], "left": ["arm_r", "legs", "head"], "bottom": ["legs"]},
		"legs": {"top": ["arm_r", "head"], "right": ["arm_l", "torso"]},
	}
	for slot: String in ways:
		for side in ["left", "right", "top", "bottom"]:
			var goal: Button = _labels[slot]
			for option: String in ways[slot].get(side, []):
				if _facts[option].works:
					goal = _labels[option]
					break
			_labels[slot].set("focus_neighbor_" + side, _labels[slot].get_path_to(goal))


func focus_part(slot := "torso") -> void:
	(_labels[slot] as Button).grab_focus()


func _draw() -> void:
	draw_style_box(_paper, Rect2(Vector2.ZERO, SIZE))
	BattleInk.text(self, Vector2(24, 32), I18n.text("¿Dónde pega %s?") % _title, 21, UiTheme.TEXT, HORIZONTAL_ALIGNMENT_LEFT, UiTheme.heading_font(), 370)
	BattleInk.text(self, Vector2(SIZE.x - 24, 32), I18n.text(_target.fighter.label), 17, BattleInk.TEAM[_target.fighter.team], HORIZONTAL_ALIGNMENT_RIGHT, null, 140)
	draw_line(Vector2(20, 58), Vector2(SIZE.x - 20, 58), UiTheme.LINE, 1.0)
	# Projector rings under the hologram.
	var foot := DRAWING + Vector2(50, 139) * SCALE
	for ring: Array in [[84.0, 0.5], [60.0, 0.25]]:
		draw_set_transform(foot, 0.0, Vector2(1.0, 0.2))
		draw_arc(Vector2.ZERO, ring[0], 0, TAU, 40, Color(UiTheme.CYAN, ring[1]), 2.0, true)
	draw_set_transform(Vector2.ZERO)
	var ratios := {}
	for slot: String in _facts:
		ratios[slot] = float(_facts[slot].hp) / _facts[slot].max
	BattleInk.draw_figure(self, DRAWING, SCALE, ratios, _lit, _target.tint)
	for slot: String in PLACES:
		var tip: Vector2 = DRAWING + ANCHORS[slot] * SCALE
		var left: bool = PLACES[slot].x < 160
		var start: Vector2 = PLACES[slot] + Vector2(LABEL.x if left else 0.0, LABEL.y * 0.5)
		var elbow := Vector2(start.x + (12 if left else -12), start.y)
		var tone := UiTheme.AMBER if slot == _lit else Color(UiTheme.CYAN, 0.55)
		draw_polyline(PackedVector2Array([start, elbow, tip]), tone, 2.5 if slot == _lit else 1.2, true)
		draw_circle(tip, 5.0 if slot == _lit else 3.5, tone)
	draw_line(Vector2(20, SIZE.y - 52), Vector2(SIZE.x - 20, SIZE.y - 52), UiTheme.LINE, 1.0)
	var words := I18n.text("Precisión %d %%") % roundi(_chance * 100)
	if _factor > 1.0:
		words += "   ·   " + I18n.text("Elemento a favor ×1,35")
	elif _factor < 1.0:
		words += "   ·   " + I18n.text("Elemento en contra ×0,75")
	if _target.fighter.guard > 0.0:
		words += "   ·   " + I18n.text("Guardia −%d %%") % roundi(_target.fighter.guard * 100)
	BattleInk.text(self, Vector2(24, SIZE.y - 27), words, 17, UiTheme.GOOD if _factor > 1.0 else (UiTheme.DANGER if _factor < 1.0 else UiTheme.TEXT), HORIZONTAL_ALIGNMENT_LEFT, null, SIZE.x - 48)


func _draw_label(label: Button, slot: String) -> void:
	var fact: Dictionary = _facts[slot]
	var lit := label.has_focus()
	label.draw_style_box(UiNotch.make({"fill": UiTheme.RAISED.lerp(Color(UiTheme.AMBER, 0.9), 0.26 if lit else 0.0) if fact.works else Color(UiTheme.RAISED, 0.35),
		"line": UiTheme.AMBER if lit else UiTheme.LINE, "width": 2.5 if lit else 1.3}), Rect2(Vector2.ZERO, LABEL))
	BattleInk.text(label, Vector2(12, 16), I18n.text(UiTheme.SLOT_NAMES[slot]), 16)
	if not fact.works:
		BattleInk.text(label, Vector2(12, 46), I18n.text("Rota"), 19, UiTheme.DANGER, HORIZONTAL_ALIGNMENT_LEFT, UiTheme.heading_font())
		return
	BattleInk.text(label, Vector2(LABEL.x - 12, 16), "%d/%d" % [fact.hp, fact.max], 14, UiTheme.SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
	var bar := Rect2(12, 30, LABEL.x - 24, 10)
	var left: float = float(fact.hp) / fact.max
	var rest := maxf(left - float(fact.damage) * _hits / fact.max, 0.0)
	UiStatBar.paint(label, bar, rest, BattleInk.health(left))
	# White stretch: what this attack would take on average.
	UiStatBar.paint(label, bar, left, Color.WHITE, 10, rest, false)
	BattleInk.text(label, Vector2(12, 57), I18n.text("Daño ~%d") % fact.damage + (" ×%d" % _hits if _hits > 1 else ""), 14)
	if fact.breaks:
		BattleInk.text(label, Vector2(LABEL.x - 12, 57), I18n.text("ROMPE"), 13, UiTheme.DANGER, HORIZONTAL_ALIGNMENT_RIGHT, UiTheme.heading_font())
