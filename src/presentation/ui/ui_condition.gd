class_name UiCondition
extends Control
## Player and robot, each with a portrait, a level and one marked bar: experience above, armour below.

const FACE := Vector2(62, 58)
const ROW := 64.0
const BAR := 100.0 ## where both bars start, after their sign

var _player: UiShot
var _robot: UiShot
var _name := ""
var _level := 1
var _xp := 0.0
var _health := {"head": 1.0, "torso": 1.0, "arm_r": 1.0, "arm_l": 1.0, "legs": 1.0}
var _kokoro := ""
var _kokoro_level := 1
var _color := UiTheme.CYAN


func _init() -> void:
	_player = UiShot.person({})
	_robot = UiShot.robot({}, _color)
	for shot: UiShot in [_player, _robot]:
		shot.position = Vector2(5, 3 + (0 if shot == _player else 1) * (ROW + 6))
		shot.size = FACE
		shot.close = true
		add_child(shot)


func read(game: GameSession) -> void:
	var trainer: Dictionary = game.state.trainer
	_name = trainer.name
	_level = trainer.level
	_xp = 1.0 if _level >= Progression.CAPS.trainer else float(trainer.xp) / Progression.needed("trainer", _level)
	var families := {}
	var broken := []
	for slot in Catalog.SLOTS:
		var item := game.state.equipped_part(slot)
		families[slot] = game.catalog.parts[item.id].family
		_health[slot] = clampf(1.0 - float(item.damage) / game.part_max_hp(item), 0.0, 1.0)
		if _health[slot] <= 0.0:
			broken.append(slot)
	var data: Dictionary = game.catalog.kokoros[game.state.kokoro().id]
	_kokoro = UiTheme.t(data.name)
	_kokoro_level = game.state.kokoro().level
	_color = Color(data.color)
	_player.pose_person(game.state.look)
	_robot.pose_robot(families, _color, broken)
	queue_redraw()


func _draw() -> void:
	_row(0.0, _name, _level, UiTheme.TEXT)
	var length := size.x - BAR - 52.0
	_sign("level", "XP", 0.0, UiTheme.CYAN)
	UiStatBar.paint(self, Rect2(BAR, 43, length, 8), _xp, UiTheme.CYAN)
	var top := ROW + 6
	_row(top, _kokoro, _kokoro_level, _color.lightened(0.45))
	var armor := 0.0
	for slot: String in _health:
		armor += _health[slot] / _health.size()
	_sign("shield", "%d%%" % roundi(armor * 100.0), top, UiStatBar.health_color(armor))
	# One segment per part, so a broken arm shows at a glance.
	var wide := (length + 4) / 5.0
	var i := 0
	for slot: String in ["head", "torso", "arm_r", "arm_l", "legs"]:
		var at := Rect2(BAR + wide * i, top + 43, wide - 4, 8)
		UiStatBar.paint(self, at, _health[slot], UiStatBar.health_color(_health[slot]), 1)
		if _health[slot] <= 0.0:
			draw_line(at.position + Vector2(2, 7), at.position + Vector2(at.size.x - 2, 1), UiTheme.DANGER, 2.0, true)
		i += 1


## What a bar measures: its sign before it and its reading after it.
func _sign(icon: String, reading: String, top: float, ink: Color) -> void:
	UiIcon.paint(self, icon, Rect2(81, top + 40, 14, 14), ink)
	var font := UiTheme.heading_font()
	var wide := font.get_string_size(reading, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
	draw_string(font, Vector2(size.x - 12 - wide, top + 52), reading, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, UiTheme.SOFT)


func _row(top: float, title: String, level: int, ink: Color) -> void:
	draw_style_box(UiNotch.make({"notch": 10.0}), Rect2(0, top, size.x, ROW))
	draw_rect(Rect2(5, top + 3, FACE.x, FACE.y), Color(UiTheme.CYAN, 0.12))
	draw_line(Vector2(71, top + 8), Vector2(71, top + ROW - 8), Color(UiTheme.CYAN, 0.4), 1.0)
	var mark := UiTheme.t("Lv. %d") % level
	var font := UiTheme.heading_font()
	var wide := font.get_string_size(mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	draw_string(UiTheme.bold_font(), Vector2(82, top + 28), title, HORIZONTAL_ALIGNMENT_LEFT, size.x - 108 - wide, 18, ink)
	draw_string(font, Vector2(size.x - 14 - wide, top + 28), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UiTheme.SOFT)
