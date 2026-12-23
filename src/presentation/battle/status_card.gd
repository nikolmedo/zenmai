class_name StatusCard
extends Control
## Inspection label of one fighter: elevation with the state of each part, torso gauge and cuerda.

const SIZE := Vector2(316, 98)
const NOTES := {"guard": "Guardia", "boost": "Potencia", "focus": "Puntería", "mark": "Marcado"}

var who: Battler
var _paper := UiNotch.make({"fill": UiTheme.SHEET, "notch": 6.0, "drop": Vector2(3, 4)})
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
	draw_rect(Rect2(3, 9, 6, SIZE.y - 18), BattleInk.TEAM[who.fighter.team])
	var ratios := {}
	for slot in Catalog.SLOTS:
		ratios[slot] = float(who.hp[slot]) / who.fighter.parts[slot].max_hp
	BattleInk.draw_figure(self, Vector2(17, 7), 0.6, ratios, "", who.tint)
	var x := 90.0
	BattleInk.text(self, Vector2(x, 20), I18n.text(who.fighter.label), 20, UiTheme.INK, HORIZONTAL_ALIGNMENT_LEFT, null, 146)
	BattleInk.text(self, Vector2(SIZE.x - 14, 20), I18n.text("Nv. %d") % who.fighter.kokoro_level, 16, UiTheme.SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
	var bar := Rect2(x, 36, SIZE.x - x - 14, 17)
	draw_rect(bar, UiTheme.AGED)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * _shown, bar.size.y)), UiTheme.SEAL)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * minf(_shown, _torso()), bar.size.y)), BattleInk.health(_torso()))
	draw_rect(bar, UiTheme.INK, false, 2.0)
	BattleInk.text(self, bar.get_center(), I18n.text("Pecho %d/%d") % [who.hp.torso, who.fighter.parts.torso.max_hp], 14, UiTheme.INK, HORIZONTAL_ALIGNMENT_CENTER)
	BattleInk.coils(self, Vector2(x + 9, 75), 22, who.cuerda, Fighter.MAX_CUERDA, 21)
	var at := SIZE.x - 14.0
	if who.fallen:
		BattleInk.text(self, Vector2(at, 75), I18n.text("FUERA"), 18, UiTheme.SEAL_TEXT, HORIZONTAL_ALIGNMENT_RIGHT, UiTheme.heading_font())
	elif not who.marks.is_empty():
		var words: String = I18n.text(NOTES[who.marks[0]]) + ("" if who.marks.size() == 1 else " +%d" % (who.marks.size() - 1))
		BattleInk.text(self, Vector2(at, 75), words, 15, UiTheme.SEAL_TEXT if who.marks[0] == "mark" else UiTheme.INDIGO, HORIZONTAL_ALIGNMENT_RIGHT)
