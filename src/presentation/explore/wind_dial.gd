class_name WindDial
extends Control
## Winding a street clock by hand: the hand goes round, and the key is turned as it crosses the mark. Three turns
## and it runs. A turn at the wrong moment slips one back.

signal closed(wound: bool)
signal turned(good: bool)

const TURNS := 3
const RADIUS := 132.0
const MARK := 0.36 ## half the width of the mark, in radians
const PACE: Array[float] = [2.7, 3.3, 3.9] ## radians a second, turn by turn

var turns := 0
var hand := 0.0
var mark := 2.2
var _flash := 0.0
var _good := true
var _over := false


func _ready() -> void:
	theme = UiTheme.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var panel := UiTheme.panel({"pad": Vector2(26, 12), "fill": Color(UiTheme.GLASS, 0.9)})
	add_child(panel)
	var row := UiTheme.box(false, 12)
	panel.add_child(row)
	row.add_child(UiGlyph.make("interact"))
	row.add_child(UiTheme.label("Turn the key as the hand crosses the mark", 22, UiTheme.TEXT, "bold"))
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.offset_top = RADIUS + 52
	panel.offset_bottom = RADIUS + 52


## True while a turn of the key would catch.
func on_mark() -> bool:
	return absf(angle_difference(hand, mark)) < MARK


func _process(delta: float) -> void:
	if _over:
		return
	_flash = maxf(_flash - delta * 3.0, 0.0)
	hand = wrapf(hand + PACE[turns] * delta, 0.0, TAU)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if _over or event.is_echo():
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close(false)
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		get_viewport().set_input_as_handled()
		turn()


func turn() -> void:
	_good = on_mark()
	_flash = 1.0
	turned.emit(_good)
	if _good:
		turns += 1
		Audio.play("wind")
		if turns == TURNS:
			_close(true)
			return
		mark = wrapf(mark + 2.4 + turns * 0.7, 0.0, TAU)
	else:
		turns = maxi(turns - 1, 0)
		Audio.play("miss")


func _close(wound: bool) -> void:
	_over = true
	queue_redraw()
	closed.emit(wound)


func _draw() -> void:
	var middle := size * 0.5
	var tint := UiTheme.GOOD if _good else UiTheme.DANGER
	draw_rect(Rect2(Vector2.ZERO, size), Color(UiTheme.DEEP, 0.35))
	draw_circle(middle, RADIUS + 26, Color(UiTheme.DEEP, 0.9))
	draw_circle(middle, RADIUS, Color("fff6dc"))
	draw_arc(middle, RADIUS + 13, 0, TAU, 96, UiTheme.LINE.lerp(tint, _flash), 5.0 + 5.0 * _flash, true)
	# Angles run clockwise from the top, as on a clock.
	var from := mark - PI / 2
	draw_arc(middle, RADIUS - 17, from - MARK, from + MARK, 24, UiTheme.AMBER, 30.0, true)
	for i in 12:
		var way := Vector2.from_angle(TAU * i / 12.0)
		draw_line(middle + way * (RADIUS - 6), middle + way * (RADIUS - (22 if i % 3 == 0 else 14)), Color("22304a"), 5.0 if i % 3 == 0 else 2.5, true)
	var way := Vector2.from_angle(hand - PI / 2)
	draw_line(middle - way * 22, middle + way * (RADIUS - 22), Color("22304a"), 8.0, true)
	draw_circle(middle, 12, Color("e2543b"))
	for i in TURNS:
		var at := middle + Vector2((i - 1) * 46, RADIUS * 0.45)
		draw_circle(at, 13, Color("22304a"))
		draw_circle(at, 9, UiTheme.AMBER if i < turns else Color("8d95a0"))
