class_name PartDiagram
extends Control
## Low strip to choose which part to hit: a card per slot with its odds, its damage and what breaking it does.
## It stays under the robots, which carry the aiming callipers, so it never hides a rival.

signal chosen(slot: String)
signal focused(slot: String)

const LABEL := Vector2(226, 134)
const FIGURE := 128.0 ## room for the damage map
const SIZE := Vector2(FIGURE + 5 * 234.0 + 24.0, 196)

var _target: Battler
var _facts := {} ## slot -> {hp, max, damage, breaks, works, chance, effect}
var _title := ""
var _hits := 1
var _factor := 1.0
var _lit := "torso"
var _labels := {}
var _paper := UiNotch.make({"brackets": true, "notch": 18.0, "fill": Color(UiTheme.GLASS, 0.9)})


func _init() -> void:
	custom_minimum_size = SIZE
	size = SIZE


func open(battle: Battle, actor: Fighter, target: Battler, action: Dictionary) -> void:
	_target = target
	_title = I18n.text(action.name)
	_hits = int(action.get("hits", 1))
	_factor = Battle.element_factor(action.get("element", ""), target.fighter.element())
	for i in Catalog.SLOTS.size():
		var slot: String = Catalog.SLOTS[i]
		var damage := battle.expected_hit(actor, target.fighter, action, slot)
		var part: Dictionary = target.fighter.parts[slot]
		_facts[slot] = {"hp": part.hp, "max": part.max_hp, "damage": roundi(damage), "breaks": damage * _hits >= part.hp, "works": target.fighter.works(slot),
			"chance": battle.hit_chance(actor, target.fighter, action, slot), "effect": I18n.text(battle.break_effect(target.fighter, slot))}
		var label := Button.new()
		label.position = Vector2(FIGURE + 8.0 + i * (LABEL.x + 8.0), 48)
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


## Left and right walk the working parts and wrap around. Up and down do the same, for players who expect a list.
func _link() -> void:
	var working := Catalog.SLOTS.filter(func(slot: String) -> bool: return _facts[slot].works)
	for i in working.size():
		var label: Button = _labels[working[i]]
		var before := label.get_path_to(_labels[working[posmod(i - 1, working.size())]])
		var after := label.get_path_to(_labels[working[(i + 1) % working.size()]])
		label.focus_neighbor_left = before
		label.focus_neighbor_top = before
		label.focus_neighbor_right = after
		label.focus_neighbor_bottom = after


func focus_part(slot := "torso") -> void:
	(_labels[slot] as Button).grab_focus()


func _draw() -> void:
	draw_style_box(_paper, Rect2(Vector2.ZERO, SIZE))
	BattleInk.text(self, Vector2(22, 26), I18n.text("Aim %s where?") % _title, 21, UiTheme.TEXT, HORIZONTAL_ALIGNMENT_LEFT, UiTheme.heading_font(), 520)
	var words := I18n.text(_target.fighter.label)
	if _factor > 1.0:
		words += "   ·   " + I18n.text("Element advantage ×1.35")
	elif _factor < 1.0:
		words += "   ·   " + I18n.text("Element disadvantage ×0.75")
	if _target.fighter.guard > 0.0:
		words += "   ·   " + I18n.text("Guard −%d%%") % roundi(_target.fighter.guard * 100)
	BattleInk.text(self, Vector2(SIZE.x - 34, 26), words, 17, UiTheme.GOOD if _factor > 1.0 else (UiTheme.DANGER if _factor < 1.0 else UiTheme.TEXT), HORIZONTAL_ALIGNMENT_RIGHT, null, 640)
	var ratios := {}
	for slot: String in _facts:
		ratios[slot] = float(_facts[slot].hp) / _facts[slot].max
	BattleInk.draw_figure(self, Vector2(22, 48), 0.95, ratios, _lit, _target.tint)


func _draw_label(label: Button, slot: String) -> void:
	var fact: Dictionary = _facts[slot]
	var lit := label.has_focus()
	label.draw_style_box(UiNotch.make({"fill": UiTheme.RAISED.lerp(Color(UiTheme.AMBER, 0.9), 0.26 if lit else 0.0) if fact.works else Color(UiTheme.RAISED, 0.35),
		"line": UiTheme.AMBER if lit else UiTheme.LINE, "width": 2.5 if lit else 1.3}), Rect2(Vector2.ZERO, LABEL))
	BattleInk.text(label, Vector2(12, 17), I18n.text(UiTheme.SLOT_NAMES[slot]), 17)
	if not fact.works:
		BattleInk.text(label, Vector2(12, 64), fact.effect, 18, UiTheme.DANGER, HORIZONTAL_ALIGNMENT_LEFT, UiTheme.heading_font(), LABEL.x - 24)
		return
	BattleInk.text(label, Vector2(LABEL.x - 14, 17), "%d/%d" % [fact.hp, fact.max], 14, UiTheme.SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
	var bar := Rect2(12, 31, LABEL.x - 26, 10)
	var left: float = float(fact.hp) / fact.max
	var rest := maxf(left - float(fact.damage) * _hits / fact.max, 0.0)
	UiStatBar.paint(label, bar, rest, BattleInk.health(left))
	# White stretch: what this attack would take on average.
	UiStatBar.paint(label, bar, left, Color.WHITE, 10, rest, false)
	var chance: float = fact.chance
	BattleInk.text(label, Vector2(12, 61), "%d %%" % roundi(chance * 100), 25, UiTheme.GOOD if chance >= 0.75 else (BattleInk.WORN if chance >= 0.55 else UiTheme.DANGER),
		HORIZONTAL_ALIGNMENT_LEFT, UiTheme.heading_font())
	BattleInk.text(label, Vector2(LABEL.x - 14, 61), I18n.text("Damage ~%d") % fact.damage + (" ×%d" % _hits if _hits > 1 else ""), 15, UiTheme.TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	label.draw_line(Vector2(12, 79), Vector2(LABEL.x - 14, 79), UiTheme.LINE, 1.0)
	BattleInk.text(label, Vector2(12, 90), I18n.text("BREAKS" if fact.breaks else "IF IT BREAKS"), 12, UiTheme.DANGER if fact.breaks else UiTheme.CYAN, HORIZONTAL_ALIGNMENT_LEFT, UiTheme.heading_font())
	label.draw_multiline_string(UiTheme.bold_font(), Vector2(12, 109), fact.effect, HORIZONTAL_ALIGNMENT_LEFT, LABEL.x - 24, 13, 2, UiTheme.TEXT)
