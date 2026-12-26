class_name QuestLog
extends RefCounted
## Moves quests forward. Steps are {kind: talk|battle|find|beat|deliver, ...} from data/quests.json.

## What a "find" step may ask for, by the name of its list in GameState.
const FINDS: PackedStringArray = ["gears", "posters", "scraps", "clocks"]

var _catalog: Catalog
var _state: GameState
var delivery := {} ## parcel on its way: {id, left} with the seconds that remain


func _init(catalog: Catalog, state: GameState) -> void:
	_catalog = catalog
	_state = state


func is_done(id: String) -> bool:
	return _state.quests.get(id, {}).get("done", false)


func is_active(id: String) -> bool:
	return _state.quests.has(id) and not is_done(id)


func is_available(id: String) -> bool:
	if _state.quests.has(id):
		return false
	return _catalog.quests[id].get("requires", []).all(func(other): return is_done(other))


## Starts quests whose requirements are met. Returns the ids started.
func refresh() -> Array[String]:
	var started: Array[String] = []
	for id in _catalog.quests:
		if is_available(id):
			_state.quests[id] = {"step": 0, "done": false}
			started.append(id)
			if _catalog.quests[id].main or _state.tracked == "":
				_state.tracked = id
	return started


func step(id: String) -> Dictionary:
	return _catalog.quests[id].steps[_state.quests[id].step] if is_active(id) else {}


func active() -> Array[String]:
	var list: Array[String] = []
	for id in _catalog.quests:
		if is_active(id):
			list.append(id)
	return list


## Active quests waiting at a world point, main story first. Whoever asked for duels waits there to hear about them.
func at_point(point: String) -> Array[String]:
	var list := active().filter(func(id): return place(id) == point or (step(id).kind == "beat" and step(id).point == point))
	list.sort_custom(func(a, b): return _catalog.quests[a].main and not _catalog.quests[b].main)
	return list


## Where the quest waits now. A parcel that is not on its way has to be picked up again,
## and a duel that is still owed waits where that rival stands.
func place(id: String) -> String:
	var now := step(id)
	if now.get("kind", "") == "deliver" and delivery.get("id", "") != id:
		return now.from
	if now.get("kind", "") == "beat" and not ready(id):
		for rival: String in now.rivals:
			if _state.wins.get(rival, 0) == 0:
				return spot_of(rival)
	return now.get("point", "")


## Street rival N stands at city point npc_N.
static func spot_of(rival: String) -> String:
	return "npc_" + rival.trim_prefix("street_")


func start_delivery(id: String) -> void:
	delivery = {"id": id, "left": float(step(id).seconds)}


## Runs the clock. Returns true the moment the parcel arrives too late.
func tick(delta: float) -> bool:
	if delivery.is_empty():
		return false
	delivery.left -= delta
	if delivery.left > 0.0:
		return false
	delivery = {}
	return true


## Whether the current step can be handed in: "find" asks for things of one kind (FINDS) and "beat" for street rivals.
func ready(id: String) -> bool:
	var count := progress(id)
	return count[0] >= count[1]


## [have, need] of what the current step asks for. Wins count from any time: word travels fast in Shiokaze.
func progress(id: String) -> Array[int]:
	var now := step(id)
	if now.get("kind", "") == "beat":
		var need := int(now.get("count", now.rivals.size()))
		var beaten: int = now.rivals.filter(func(rival: String) -> bool: return _state.wins.get(rival, 0) > 0).size()
		return [mini(beaten, need), need]
	for kind in FINDS:
		if now.has(kind):
			var asked := int(now[kind])
			return [mini((_state.get(kind) as Array).size(), asked), asked]
	return [0, 0]


## The lines of a scene. A line written as [speaker, text, quest] is only said once that story is finished.
func spoken(lines: Array) -> Array:
	var said := []
	for line: Array in lines:
		if line.size() < 3 or is_done(line[2]):
			said.append(line.slice(0, 2))
	return said


func level_met(id: String) -> bool:
	return _state.trainer.level >= int(step(id).get("min_level", 1))


## Completes the current step. Returns {finished, reward}.
func advance(id: String) -> Dictionary:
	if not is_active(id):
		return {"finished": false, "reward": {}}
	var quest: Dictionary = _catalog.quests[id]
	if delivery.get("id", "") == id:
		delivery = {}
	_state.quests[id].step += 1
	if _state.quests[id].step < quest.steps.size():
		return {"finished": false, "reward": {}}
	_state.quests[id].done = true
	refresh()
	if _state.tracked == id:
		var rest := active()
		rest.sort_custom(func(a, b): return _catalog.quests[a].main and not _catalog.quests[b].main)
		_state.tracked = rest[0] if not rest.is_empty() else ""
	return {"finished": true, "reward": quest.get("reward", {})}
