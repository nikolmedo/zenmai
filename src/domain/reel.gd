class_name Reel
extends RefCounted
## A fish on the line. Reeling brings it in while it rests; when it runs, the line must be let go or it parts.
## The fish tenses a moment before every run, which is the warning.

enum Mood { CALM, TENSE, RUN }

const WARNING := 0.32 ## seconds of tensing before a run
const SNAP := 1.0
const GONE := 1.25 ## line out at which the fish is away with it

var line := 0.7 ## how far out the fish is: landed at 0
var strain := 0.0 ## parts at SNAP
var mood := Mood.CALM
var outcome := "" ## "landed", "snapped" or "away" once it is over
var _pull := 0.5
var _until := 1.0
var _dice := RandomNumberGenerator.new()


func _init(pull: float, seed_value: int) -> void:
	_pull = clampf(pull, 0.0, 1.0)
	_dice.seed = seed_value
	line = 0.7 + 0.35 * _pull
	_until = _dice.randf_range(0.8, 1.6)


func over() -> bool:
	return outcome != ""


func step(delta: float, reeling: bool) -> void:
	if over():
		return
	_until -= delta
	if _until <= 0.0:
		match mood:
			Mood.CALM:
				mood = Mood.TENSE
				_until = WARNING
			Mood.TENSE:
				mood = Mood.RUN
				_until = _dice.randf_range(0.6, 1.1) * (0.7 + 0.6 * _pull)
			Mood.RUN:
				mood = Mood.CALM
				_until = _dice.randf_range(1.0, 2.3) * (1.25 - 0.55 * _pull)
	if reeling:
		if mood == Mood.RUN:
			strain += delta * (0.75 + 1.0 * _pull)
		else:
			line -= delta * (0.4 - 0.12 * _pull)
			strain += delta * 0.07
	else:
		strain = maxf(strain - delta * 0.6, 0.0)
		line += delta * ((0.06 + 0.1 * _pull) if mood == Mood.RUN else 0.015)
	if strain >= SNAP:
		outcome = "snapped"
	elif line <= 0.0:
		outcome = "landed"
	elif line >= GONE:
		outcome = "away"
