class_name PartDiagram
extends Control
## Exploded sheet of the target. Every part is a focusable label tied to the drawing by a leader line.

signal chosen(slot: String)
signal focused(slot: String)

const SIZE := Vector2(724, 640)
const LABEL := Vector2(196, 92)
const PLACES := {"head": Vector2(32, 100), "arm_r": Vector2(32, 262), "torso": Vector2(496, 168), "arm_l": Vector2(496, 334), "legs": Vector2(32, 446)}
const ANCHORS := {"head": Vector2(36, 16), "arm_r": Vector2(9, 84), "torso": Vector2(66, 54), "arm_l": Vector2(91, 86), "legs": Vector2(33, 126)}
const DRAWING := Vector2(232, 124)
const SCALE := 2.6

var _target: Battler
var _facts := {} ## slot -> {hp, max, damage, breaks, works}
var _title := ""
var _chance := 0.0
var _hits := 1
var _factor := 1.0
var _lit := "torso"
var _labels := {}
var _paper := UiNotch.make({"fill": Color("f1f5f7"), "bolts": true, "notch": 16.0, "drop": Vector2(5, 6)})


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
	BattleInk.graph(self, Rect2(20, 78, SIZE.x - 40, SIZE.y - 158))
	BattleInk.text(self, Vector2(34, 44), I18n.text("¿Dónde pega %s?") % _title, 25, UiTheme.INK, HORIZONTAL_ALIGNMENT_LEFT, UiTheme.heading_font(), 410)
	BattleInk.text(self, Vector2(SIZE.x - 34, 44), I18n.text(_target.fighter.label), 20, BattleInk.TEAM[_target.fighter.team], HORIZONTAL_ALIGNMENT_RIGHT, null, 170)
	draw_line(Vector2(20, 76), Vector2(SIZE.x - 20, 76), UiTheme.INK, 2.0)
	var axis := Color(UiTheme.SEAL, 0.55)
	draw_dashed_line(DRAWING + Vector2(50, -6) * SCALE, DRAWING + Vector2(50, 146) * SCALE, axis, 1.3, 12.0)
	BattleInk.dimension(self, DRAWING + Vector2(26, 148) * SCALE, DRAWING + Vector2(74, 148) * SCALE, Color(UiTheme.INK, 0.55), 5.0)
	var ratios := {}
	for slot: String in _facts:
		ratios[slot] = float(_facts[slot].hp) / _facts[slot].max
	BattleInk.draw_figure(self, DRAWING, SCALE, ratios, _lit, _target.tint)
	for slot: String in PLACES:
		var tip: Vector2 = DRAWING + ANCHORS[slot] * SCALE
		var left: bool = PLACES[slot].x < 200
		var start: Vector2 = PLACES[slot] + Vector2(LABEL.x if left else 0.0, LABEL.y * 0.5)
		var elbow := Vector2(start.x + (12 if left else -12), start.y)
		var tone := UiTheme.SEAL if slot == _lit else Color(UiTheme.INK, 0.6)
		draw_polyline(PackedVector2Array([start, elbow, tip]), tone, 3.0 if slot == _lit else 1.5, true)
		draw_circle(tip, 5.0 if slot == _lit else 3.5, tone)
	draw_line(Vector2(20, SIZE.y - 72), Vector2(SIZE.x - 20, SIZE.y - 72), UiTheme.INK, 2.0)
	var words := I18n.text("Precisión %d %%") % roundi(_chance * 100)
	if _factor > 1.0:
		words += "   ·   " + I18n.text("Elemento a favor ×1,35")
	elif _factor < 1.0:
		words += "   ·   " + I18n.text("Elemento en contra ×0,75")
	if _target.fighter.guard > 0.0:
		words += "   ·   " + I18n.text("Guardia −%d %%") % roundi(_target.fighter.guard * 100)
	BattleInk.text(self, Vector2(34, SIZE.y - 43), words, 20, UiTheme.GOOD if _factor > 1.0 else (UiTheme.SEAL_TEXT if _factor < 1.0 else UiTheme.INK), HORIZONTAL_ALIGNMENT_LEFT, null, SIZE.x - 68)


func _draw_label(label: Button, slot: String) -> void:
	var fact: Dictionary = _facts[slot]
	var lit := label.has_focus()
	var shape := PackedVector2Array([Vector2.ZERO, Vector2(LABEL.x - 14, 0), Vector2(LABEL.x, 14), LABEL, Vector2(14, LABEL.y), Vector2(0, LABEL.y - 14)])
	label.draw_colored_polygon(shape, BattleInk.LIT if lit else (Color.WHITE if fact.works else Color("d5d6de")))
	shape.append(shape[0])
	label.draw_polyline(shape, UiTheme.SEAL if lit else UiTheme.INK, 3.5 if lit else 1.8, true)
	BattleInk.text(label, Vector2(14, 20), I18n.text(UiTheme.SLOT_NAMES[slot]), 19)
	if not fact.works:
		BattleInk.text(label, Vector2(14, 54), I18n.text("Rota"), 22, UiTheme.SEAL_TEXT, HORIZONTAL_ALIGNMENT_LEFT, UiTheme.heading_font())
		return
	BattleInk.text(label, Vector2(LABEL.x - 14, 20), "%d/%d" % [fact.hp, fact.max], 16, UiTheme.SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
	var bar := Rect2(14, 35, LABEL.x - 28, 12)
	var left: float = bar.size.x * fact.hp / fact.max
	var loss := minf(left, bar.size.x * fact.damage * _hits / fact.max)
	label.draw_rect(bar, UiTheme.AGED.darkened(0.08))
	label.draw_rect(Rect2(bar.position, Vector2(left, bar.size.y)), BattleInk.health(float(fact.hp) / fact.max))
	# Hatched stretch: what this attack would take on average.
	var x := left - loss
	label.draw_rect(Rect2(bar.position + Vector2(x, 0), Vector2(loss, bar.size.y)), UiTheme.SHEET)
	while x < left - 1.0:
		label.draw_line(bar.position + Vector2(x, bar.size.y), bar.position + Vector2(minf(x + 7, left), 0), UiTheme.SEAL, 2.0)
		x += 6.0
	label.draw_rect(bar, UiTheme.INK, false, 1.6)
	BattleInk.text(label, Vector2(14, 69), I18n.text("Daño ~%d") % fact.damage + (" ×%d" % _hits if _hits > 1 else ""), 16)
	if fact.breaks:
		BattleInk.text(label, Vector2(LABEL.x - 14, 69), I18n.text("ROMPE"), 14, UiTheme.SEAL_TEXT, HORIZONTAL_ALIGNMENT_RIGHT, UiTheme.heading_font())
