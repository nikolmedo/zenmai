class_name BattleCamera
extends Camera3D
## Glides or cuts between framings, with a slight hand-held drift and impact shake.

var _from := Vector3(0, 3, 8)
var _look := Vector3.ZERO
var _goal_from := _from
var _goal_look := _look
var _goal_fov := 42.0
var _ease := 4.0
var _shake := 0.0
var _clock := 0.0
var _orbit := 0.0


func frame(from: Vector3, look: Vector3, lens := 42.0, cut := false, smooth := 4.0, orbit := 0.0) -> void:
	_goal_from = from
	_goal_look = look
	_goal_fov = lens
	_ease = smooth
	_orbit = orbit
	if cut:
		_from = from
		_look = look
		fov = lens


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func tick(delta: float) -> void:
	_clock += delta
	if _orbit != 0.0:
		_goal_from = _goal_look + (_goal_from - _goal_look).rotated(Vector3.UP, _orbit * delta)
	var weight := 1.0 - exp(-delta * _ease)
	_from = _from.lerp(_goal_from, weight)
	_look = _look.lerp(_goal_look, weight)
	fov = lerpf(fov, _goal_fov, weight)
	var drift := Vector3(sin(_clock * 0.7), sin(_clock * 0.9 + 1.0), 0) * 0.012
	var jolt := Vector3(sin(_clock * 71.0), sin(_clock * 57.0 + 2.0), 0) * _shake
	_shake *= exp(-delta * 9.0)
	look_at_from_position(_from + drift + jolt, _look + jolt * 0.5)
