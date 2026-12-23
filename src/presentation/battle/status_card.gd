class_name StatusCard
extends Control
## Compact read-out of one fighter: hologram with the state of each part, torso gauge and cuerda.

const SIZE := Vector2(250, 72)
const NOTES := {"guard": "Guardia", "boost": "Potencia", "focus": "Puntería", "mark": "Marcado"}

var who: Battler
var _paper := UiNotch.make({"notch": 10.0})
var _shown := 1.0
var _jolt := 0.0


static func make(battler: Battler) -> StatusCard:
	var node := StatusCard.new()
	node.who = battler
	node.custom_minimum_size = SIZE
	node.size = SIZE
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node._shown = node._torso()
	return node


func _torso() -> float:
	return float(who.hp.torso) / who.fighter.parts.torso.max_hp


func refresh(hurt := false) -> void:
	if hurt:
		_jolt = 1.0
	var from := _shown
	create_tween().tween_method(func(t: float) -> void:
		_shown = lerpf(from, _torso(), t)
		_jolt = minf(_jolt, 1.0 - t)
		queue_redraw(), 0.0, 1.0, 0.4)


func _draw() -> void:
	draw_set_transform(Vector2(sin(_jolt * 24.0) * 7.0 * _jolt, 0))
	draw_style_box(_paper, Rect2(Vector2.ZERO, SIZE))
	draw_rect(Rect2(0, 0, 4, SIZE.y - 10), BattleInk.TEAM[who.fighter.team])
	var ratios := {}
	for slot in Catalog.SLOTS:
		ratios[slot] = float(who.hp[slot]) / who.fighter.parts[slot].max_hp
	BattleInk.draw_figure(self, Vector2(9, 4), 0.455, ratios, "", who.tint)
	var x := 62.0
	var hp := "%d/%d" % [who.hp.torso, who.fighter.parts.torso.max_hp]
	BattleInk.text(self, Vector2(x, 16), BattleInk.short_name(who.fighter.label, 118, 17), 17, UiTheme.TEXT, HORIZONTAL_ALIGNMENT_LEFT, null, 118)
	BattleInk.text(self, Vector2(SIZE.x - 12, 16), hp, 14, UiTheme.SOFT, HORIZONTAL_ALIGNMENT_RIGHT, UiTheme.heading_font())
	var bar := Rect2(x, 30, SIZE.x - x - 12, 10)
	UiStatBar.paint(self, bar, _shown, UiTheme.TEXT)
	UiStatBar.paint(self, bar, minf(_shown, _torso()), BattleInk.health(_torso()), 10, 0.0, false)
	BattleInk.coils(self, Vector2(x + 6, 56), 15, who.cuerda, Fighter.MAX_CUERDA, 14)
	var at := SIZE.x - 12.0
	if who.fallen:
		BattleInk.text(self, Vector2(at, 56), I18n.text("FUERA"), 15, UiTheme.DANGER, HORIZONTAL_ALIGNMENT_RIGHT, UiTheme.heading_font())
	elif not who.marks.is_empty():
		var words: String = I18n.text(NOTES[who.marks[0]]) + ("" if who.marks.size() == 1 else " +%d" % (who.marks.size() - 1))
		BattleInk.text(self, Vector2(at, 56), words, 13, UiTheme.DANGER if who.marks[0] == "mark" else UiTheme.CYAN, HORIZONTAL_ALIGNMENT_RIGHT)
	else:
		BattleInk.text(self, Vector2(at, 56), I18n.text("Nv. %d") % who.fighter.kokoro_level, 13, UiTheme.SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
