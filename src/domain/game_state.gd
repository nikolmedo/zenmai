class_name GameState
extends RefCounted
## Everything a save file holds. Plain data only.

const VERSION := 1

## Whether the game saves by itself after each duel. The player decides once per game.
enum Autosave { ASK, ON, OFF }

var trainer := {"name": "", "level": 1, "xp": 0}
var look := {}
var ryo := 300
var parts: Array = [] ## {uid, id, level, xp, damage}
var kokoros: Array = [] ## {uid, id, level, xp}
var equipped := {} ## slot -> part uid
var kokoro_uid := 0
var next_uid := 1
var clothes: Array = [] ## owned clothing ids
var gadgets: Array = [] ## owned gadget ids
var gadget := "" ## the one the karakuri carries, empty for none
var quests := {} ## quest id -> {step, done}
var tracked := ""
var goal := "" ## world point chosen on the map; empty follows the tracked quest
var autosave := Autosave.ASK
var wins := {} ## rival id -> times beaten
var gears: Array = [] ## numbers of the loose gears already found
var posters: Array = [] ## of the old posters taken off the walls
var scraps: Array = [] ## of the scrap crates opened
var clocks: Array = [] ## of the street clocks wound
var stops: Array = [] ## rickshaw stops already visited
var fish := {} ## species id -> {n, best}: how many were landed and the longest of them, in cm
var photos := {} ## album subject id -> stars of the best picture
var caches: Array = [] ## numbers of the riddles solved and dug up
var riddle := -1 ## the riddle in hand, or -1
var stamps := 0 ## board stamps in the purse
var stamped := 0 ## and all those ever earned
var tide_log := {} ## what was done since the tide last turned, see TownLife.page()
var bell := false ## the tide bell has rung
var notes: Array = [] ## small things that happen once: the first look at a board, at the bell
var position := [0.0, 0.0, 0.0]
var has_position := false
var play_seconds := 0.0


func add_part(id: String, level := 1) -> Dictionary:
	var item := {"uid": next_uid, "id": id, "level": level, "xp": 0, "damage": 0}
	next_uid += 1
	parts.append(item)
	return item


func add_kokoro(id: String) -> Dictionary:
	var item := {"uid": next_uid, "id": id, "level": 1, "xp": 0}
	next_uid += 1
	kokoros.append(item)
	return item


func part(uid: int) -> Dictionary:
	for item in parts:
		if item.uid == uid:
			return item
	return {}


func kokoro() -> Dictionary:
	for item in kokoros:
		if item.uid == kokoro_uid:
			return item
	return {}


func equipped_part(slot: String) -> Dictionary:
	return part(equipped.get(slot, 0))


func to_dict() -> Dictionary:
	return {"version": VERSION, "trainer": trainer, "look": look, "ryo": ryo, "parts": parts, "kokoros": kokoros,
		"equipped": equipped, "kokoro_uid": kokoro_uid, "next_uid": next_uid, "clothes": clothes, "gadgets": gadgets, "gadget": gadget, "quests": quests,
		"tracked": tracked, "goal": goal, "autosave": autosave, "wins": wins, "gears": gears, "posters": posters, "scraps": scraps, "clocks": clocks,
		"stops": stops, "fish": fish, "photos": photos, "caches": caches, "riddle": riddle, "stamps": stamps, "stamped": stamped,
		"tide_log": tide_log, "bell": bell, "notes": notes, "position": position, "has_position": has_position,
		"play_seconds": play_seconds}.duplicate(true)


## Returns null when the data is not a usable save.
static func from_dict(raw: Dictionary) -> GameState:
	if int(raw.get("version", 0)) < 1 or int(raw.get("version", 0)) > VERSION:
		return null
	for key in ["trainer", "look", "parts", "kokoros", "equipped", "kokoro_uid"]:
		if not raw.has(key):
			return null
	var state := GameState.new()
	var data: Dictionary = _integers(raw.duplicate(true))
	for key in data:
		if key != "version" and key in state:
			state.set(key, data[key])
	state.position = Array(raw.get("position", [0, 0, 0])).map(func(v): return float(v))
	for slot in Catalog.SLOTS:
		if state.equipped_part(slot).is_empty():
			return null
	return null if state.kokoro().is_empty() else state


## JSON turns every number into a float: restores whole numbers.
static func _integers(value: Variant) -> Variant:
	if value is Dictionary:
		for key in value:
			value[key] = _integers(value[key])
	elif value is Array:
		for i in value.size():
			value[i] = _integers(value[i])
	elif value is float and is_equal_approx(value, roundf(value)):
		return int(value)
	return value
