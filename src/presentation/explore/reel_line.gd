class_name ReelLine
extends Control
## A hand line in the water: wait for the float to go under, strike, and bring the fish in. Holding the key takes
## line in; when the fish runs the line is let go, or it parts. What is on the hook is not known until it is landed.

signal closed(outcome: String) ## "landed", "snapped", "away", or "" when the line was taken in with nothing on it

enum Phase { WAIT, BITE, FIGHT, OVER }

const STRIKE := 0.9 ## seconds the float stays under
const TRACK := 520.0

var phase := Phase.WAIT
var reel: Reel
var dip := 0.0 ## how far under the float is, 0 to 1: the scene draws the same float in the water
var _pull := 0.5
var _seed := 0
var _wait := 2.0
var _bite := 0.0
var _time := 0.0
var _flash := 0.0
var _dice := RandomNumberGenerator.new()
var _words: Label


## `pull` is how hard the fish on its way fights; the seed makes every fight its own.
func setup(pull: float, seed_value: int) -> void:
	_pull = pull
	_seed = seed_value
	_dice.seed = seed_value
	_wait = _dice.randf_range(1.4, 3.6)


func _ready() -> void:
	theme = UiTheme.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var panel := UiTheme.panel({"pad": Vector2(26, 12), "fill": Color(UiTheme.GLASS, 0.9)})
	add_child(panel)
	var row := UiTheme.box(false, 12)
	panel.add_child(row)
	row.add_child(UiGlyph.make("interact"))
	_words = UiTheme.label("", 22, UiTheme.TEXT, "bold")
	row.add_child(_words)
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_top = -64
	panel.offset_bottom = -64
	_tell(tr("Wait for the float to go under, then strike"))


func _tell(text: String) -> void:
	_words.text = text


## True while the key that reels is down.
func holding() -> bool:
	return Input.is_action_pressed("interact") or Input.is_action_pressed("ui_accept") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)


func _process(delta: float) -> void:
	_time += delta
	_flash = maxf(_flash - delta * 2.5, 0.0)
	match phase:
		Phase.WAIT:
			dip = move_toward(dip, 0.0, delta * 4.0)
			_wait -= delta
			if _wait <= 0.0:
				phase = Phase.BITE
				_bite = STRIKE
				_flash = 1.0
				Audio.play("guard")
				_tell(tr("Strike!"))
		Phase.BITE:
			dip = move_toward(dip, 1.0, delta * 9.0)
			_bite -= delta
			if _bite <= 0.0:
				phase = Phase.WAIT
				_wait = _dice.randf_range(1.2, 3.0)
				_tell(tr("It let go. Wait for it to come back"))
		Phase.FIGHT:
			dip = 1.0
			var before := reel.mood
			reel.step(delta, holding())
			if reel.mood != before and reel.mood == Reel.Mood.RUN:
				Audio.play("spark")
			if reel.over():
				_close(reel.outcome)
	queue_redraw()


func _input(event: InputEvent) -> void:
	if phase == Phase.OVER or event.is_echo():
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close("away" if phase == Phase.FIGHT else "")
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		get_viewport().set_input_as_handled()
		strike()


## The key went down: a strike if the float is under, and a fright for the fish if it is not.
func strike() -> void:
	match phase:
		Phase.WAIT:
			_wait = _dice.randf_range(1.6, 3.4)
			_flash = 1.0
			Audio.play("miss")
			_tell(tr("Too soon: it shied away. Wait for the float to go under"))
		Phase.BITE:
			phase = Phase.FIGHT
			reel = Reel.new(_pull, _seed)
			Audio.play("equip")
			_tell(tr("Hold to reel in. Let go when it runs!"))


func _close(outcome: String) -> void:
	phase = Phase.OVER
	queue_redraw()
	closed.emit(outcome)


func _draw() -> void:
	var middle := Vector2(size.x * 0.5, size.y - 190.0)
	var left := middle - Vector2(TRACK * 0.5, 0)
	var right := middle + Vector2(TRACK * 0.5, 0)
	draw_rect(Rect2(left - Vector2(34, 66), Vector2(TRACK + 68, 132)), Color(UiTheme.DEEP, 0.72))
	draw_rect(Rect2(left - Vector2(34, 66), Vector2(TRACK + 68, 132)), UiTheme.LINE, false, 2.0)
	# The water: a line that rolls, and the float riding it.
	var wave := PackedVector2Array()
	for i in 41:
		var x := left.x + TRACK * i / 40.0
		wave.append(Vector2(x, middle.y - 14.0 + sin(_time * 2.2 + i * 0.55) * 3.0))
	draw_polyline(wave, Color(UiTheme.CYAN, 0.55), 2.5, true)
	if phase != Phase.FIGHT or reel == null:
		var at := Vector2(middle.x, middle.y - 16.0 + sin(_time * 2.2 + 11.0) * 3.0 + dip * 22.0)
		draw_line(Vector2(left.x, middle.y - 52.0), at, Color(UiTheme.TEXT, 0.5), 1.5, true)
		draw_circle(at, 11.0, Color("fff6dc"))
		draw_arc(at, 11.0, PI, TAU, 12, Color("e2543b"), 7.0, true)
		if phase == Phase.BITE:
			draw_arc(at, 22.0 + 26.0 * (1.0 - _bite / STRIKE), 0, TAU, 32, Color(UiTheme.AMBER, _bite / STRIKE), 4.0, true)
		if _flash > 0.0 and phase == Phase.WAIT:
			draw_arc(at, 20.0, 0, TAU, 24, Color(UiTheme.DANGER, _flash), 3.0, true)
		return
	# The fight: the fish somewhere along the line, the hand at its near end.
	var out := clampf(reel.line / Reel.GONE, 0.0, 1.0)
	var fish := Vector2(lerpf(left.x + 30.0, right.x, out), middle.y + 10.0)
	var running := reel.mood == Reel.Mood.RUN
	var tense := reel.mood == Reel.Mood.TENSE
	var tint := UiTheme.DANGER if running else UiTheme.AMBER if tense else UiTheme.CYAN
	if tense or running:
		fish += Vector2(sin(_time * 46.0), cos(_time * 39.0)) * (5.0 if running else 2.5)
	draw_line(right + Vector2(0, -30), right + Vector2(0, 34), Color(UiTheme.DANGER, 0.7), 3.0)
	draw_line(Vector2(left.x, middle.y - 52.0), fish, Color(UiTheme.TEXT, 0.35).lerp(UiTheme.DANGER, reel.strain), 1.5 + 2.0 * reel.strain, true)
	draw_circle(Vector2(left.x, middle.y - 52.0), 7.0, UiTheme.TEXT)
	var long := 20.0 + 22.0 * _pull
	var body := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		body.append(fish + Vector2(cos(a) * long, sin(a) * long * 0.42))
	draw_colored_polygon(body, tint)
	draw_colored_polygon(PackedVector2Array([fish + Vector2(long * 0.8, 0), fish + Vector2(long * 1.5, -long * 0.42), fish + Vector2(long * 1.5, long * 0.42)]), tint)
	draw_circle(fish + Vector2(-long * 0.55, -long * 0.1), 3.0, UiTheme.DEEP)
	if running:
		for i in 3:
			draw_arc(fish, long * (1.3 + 0.35 * i) + fmod(_time * 40.0, 12.0), -0.9 + i * 0.2, 0.9 - i * 0.2, 10, Color(UiTheme.TEXT, 0.6 - 0.18 * i), 2.5, true)
	elif tense:
		draw_string(UiTheme.bold_font(), fish + Vector2(-6, -long * 0.42 - 10), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, UiTheme.AMBER)
	# The strain on the line.
	var gauge := Rect2(left + Vector2(0, 40), Vector2(TRACK, 14))
	draw_rect(gauge, UiTheme.TRACK)
	var held := Rect2(gauge.position, Vector2(TRACK * clampf(reel.strain, 0.0, 1.0), gauge.size.y))
	draw_rect(held, UiTheme.GOOD.lerp(UiTheme.AMBER, smoothstep(0.3, 0.6, reel.strain)).lerp(UiTheme.DANGER, smoothstep(0.6, 0.9, reel.strain)))
	draw_rect(gauge, UiTheme.LINE, false, 2.0)
