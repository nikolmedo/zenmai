class_name StatusCard
extends Control
## Compact read-out of one fighter: live portrait, torso gauge, cuerda and one lamp per part.

const SIZE := Vector2(268, 80)
const FACE := Rect2(8, 5, 66, 70)
const NOTES := {"guard": "Guardia", "boost": "Potencia", "focus": "Puntería", "mark": "Marcado"}

var who: Battler
var portrait: UiShot ## also used by the turn order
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
	node.portrait = UiShot.robot(battler.fighter.families, battler.tint, node._broken())
	node.portrait.close = true
	node.portrait.position = FACE.position
	node.portrait.size = FACE.size
	node.portrait.show_behind_parent = false
	node.add_child(node.portrait)
	var top := Control.new() # drawn over the portrait
	top.size = SIZE
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.draw.connect(node._draw_state.bind(top))
	node.add_child(top)
	node.draw.connect(top.queue_redraw)
	return node


func _torso() -> float:
	return float(who.hp.torso) / who.fighter.parts.torso.max_hp


func _broken() -> Array:
	return Catalog.SLOTS.filter(func(slot: String) -> bool: return who.hp.get(slot, 1) <= 0)


func refresh(hurt := false) -> void:
	portrait.pose_robot(who.fighter.families, who.tint, _broken())
	portrait.modulate = Color(0.45, 0.47, 0.55) if who.fallen else Color.WHITE
	if hurt:
		_jolt = 1.0
	var from := _shown
	create_tween().tween_method(func(t: float) -> void:
		_shown = lerpf(from, _torso(), t)
		_jolt = minf(_jolt, 1.0 - t)
		portrait.position = FACE.position + Vector2(_sway(), 0)
		queue_redraw(), 0.0, 1.0, 0.4)


func _sway() -> float:
	return sin(_jolt * 24.0) * 7.0 * _jolt


func _draw() -> void:
	draw_set_transform(Vector2(_sway(), 0))
	draw_style_box(_paper, Rect2(Vector2.ZERO, SIZE))
	var family: Color = UiTheme.FAMILIES.get(who.fighter.families.torso, UiTheme.CYAN)
	draw_rect(FACE, Color(family, 0.3))
	draw_rect(Rect2(0, 0, 4, SIZE.y - 10), BattleInk.TEAM[who.fighter.team])
	var x := FACE.end.x + 9.0
	var hp := "%d/%d" % [who.hp.torso, who.fighter.parts.torso.max_hp]
	BattleInk.text(self, Vector2(x, 17), BattleInk.short_name(who.fighter.label, 112, 17), 17, UiTheme.TEXT, HORIZONTAL_ALIGNMENT_LEFT, null, 112)
	BattleInk.text(self, Vector2(SIZE.x - 12, 17), hp, 14, UiTheme.SOFT, HORIZONTAL_ALIGNMENT_RIGHT, UiTheme.heading_font())
	var bar := Rect2(x, 31, SIZE.x - x - 12, 10)
	UiStatBar.paint(self, bar, _shown, UiTheme.TEXT)
	UiStatBar.paint(self, bar, minf(_shown, _torso()), BattleInk.health(_torso()), 10, 0.0, false)
	BattleInk.coils(self, Vector2(x + 6, 60), 16, who.cuerda, Fighter.MAX_CUERDA, 13)
	# The torso already has the long gauge; the other four parts get a lamp each.
	var at := SIZE.x - 12.0 - 4 * 22.0
	for slot: String in ["head", "arm_r", "arm_l", "legs"]:
		var ratio: float = float(who.hp[slot]) / who.fighter.parts[slot].max_hp
		var tone := BattleInk.health(ratio) if ratio > 0.0 else UiTheme.DANGER
		var lamp := Rect2(at + 1.0, 49, 20, 22)
		draw_rect(lamp, Color(tone, 0.22 if ratio > 0.0 else 0.4))
		draw_rect(Rect2(lamp.position.x, lamp.end.y - 3.0, lamp.size.x * ratio, 3.0), tone)
		UiIcon.paint(self, slot, Rect2(lamp.position + Vector2(3, 2), Vector2(14, 14)), tone if ratio > 0.0 else Color(UiTheme.TEXT, 0.5))
		draw_set_transform(Vector2(_sway(), 0)) # icons leave the transform at zero
		if ratio <= 0.0:
			draw_line(lamp.position + Vector2(2, 2), lamp.end - Vector2(2, 2), UiTheme.DANGER, 2.5, true)
			draw_line(lamp.position + Vector2(18, 2), lamp.position + Vector2(2, 20), UiTheme.DANGER, 2.5, true)
		at += 22.0


## Tag over the foot of the portrait: out of the duel, active effect or level.
func _draw_state(on: Control) -> void:
	var words := I18n.text("Nv. %d") % who.fighter.kokoro_level
	var tone := UiTheme.SOFT
	if who.fallen:
		words = I18n.text("FUERA")
		tone = UiTheme.DANGER
	elif not who.marks.is_empty():
		words = I18n.text(NOTES[who.marks[0]]) + ("" if who.marks.size() == 1 else " +%d" % (who.marks.size() - 1))
		tone = UiTheme.DANGER if who.marks[0] == "mark" else UiTheme.CYAN
	var foot := Rect2(FACE.position.x + _sway(), FACE.end.y - 17, FACE.size.x, 17)
	on.draw_rect(foot, Color(UiTheme.DEEP, 0.84))
	BattleInk.text(on, foot.get_center(), words, 12, tone, HORIZONTAL_ALIGNMENT_CENTER, null, FACE.size.x)
