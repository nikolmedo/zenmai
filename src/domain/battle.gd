class_name Battle
extends RefCounted
## Turn order, action resolution and victory. Deterministic for a given seed.

const BEATS := {"strike": "shot", "shot": "slash", "slash": "strike"}
const WIND := {"id": "wind", "name": "Wind Up", "kind": "wind", "cost": 0, "desc": "Restores 3 winding."}
## Last resort of a robot without a working weapon, so no duel can get stuck.
const RAM := {"id": "ram", "name": "Headbutt", "kind": "strike", "cost": 0, "value": 11, "desc": "Slams with its whole body when no other weapon is left."}
## Points of accuracy each target slot adds or takes. The torso also hides behind every arm that still works.
const AIM := {"head": -6.0, "torso": 0.0, "arm_r": 5.0, "arm_l": 5.0, "legs": -4.0}
const COVER := 12.0
const SHIELD := 0.25 ## share of a kokoro strike at the torso that every working arm takes away
## Share of a turn a fighter loses when one of its parts breaks.
const STAGGER := 0.5
const NEEDS_TARGET := ["attack", "drain", "strike", "mark"]

var fighters: Array[Fighter] = []
var time := 0.0
var turns := {} ## fighter id -> actions taken so far
var broken := {} ## fighter id -> parts it lost in this duel, the torso aside
var _rng := RandomNumberGenerator.new()


func _init(catalog: Catalog, team_a: Array, team_b: Array, seed_value: int) -> void:
	_rng.seed = seed_value
	for team in 2:
		for loadout in [team_a, team_b][team]:
			var fighter := Fighter.new(catalog, loadout, team)
			fighter.id = fighters.size()
			fighter.next_time = 100.0 / fighter.speed() + _rng.randf() * 0.5
			fighters.append(fighter)


func is_over() -> bool:
	return living(0).is_empty() or living(1).is_empty()


## 0 or 1 once finished, -1 while fighting.
func winner() -> int:
	if not is_over():
		return -1
	return 1 if living(0).is_empty() else 0


func living(team: int) -> Array[Fighter]:
	return fighters.filter(func(f: Fighter): return f.team == team and f.alive())


## Fighters in upcoming order, simulating `count` turns ahead.
func forecast(count: int) -> Array[Fighter]:
	var order: Array[Fighter] = []
	var times := {}
	for f in fighters:
		if f.alive():
			times[f] = f.next_time
	while order.size() < count and not times.is_empty():
		var first: Fighter = null
		for f in times:
			if first == null or times[f] < times[first]:
				first = f
		order.append(first)
		times[first] += 100.0 / first.speed()
	return order


## Starts the next turn: advances time and clears the actor's guard.
func next_actor() -> Fighter:
	var actor: Fighter = forecast(1)[0]
	time = actor.next_time
	actor.guard = 0.0
	actor.winding = mini(actor.winding + 1, Fighter.MAX_WINDING)
	return actor


## Every action the actor knows, with `usable` resolved.
func actions(actor: Fighter) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for slot in ["arm_r", "arm_l", "head"]:
		var action: Dictionary = actor.parts[slot].data.action.duplicate()
		action.id = slot
		action.slot = slot
		action.usable = actor.works(slot) and actor.winding >= action.cost
		list.append(action)
	for i in actor.kokoro.skills.size():
		var skill: Dictionary = actor.kokoro.skills[i].duplicate()
		if actor.kokoro_level < skill.level:
			continue
		skill.id = "skill_%d" % i
		skill.kind = skill.effect
		skill.usable = actor.winding >= skill.cost
		list.append(skill)
	if not list.any(func(a): return a.has("slot") and a.kind in ["attack", "drain", "strike_all"] and actor.works(a.slot)):
		var ram := RAM.duplicate()
		ram.usable = true
		list.append(ram)
	var wind := WIND.duplicate()
	wind.usable = true
	list.append(wind)
	return list


func hit_chance(actor: Fighter, target: Fighter, action: Dictionary, slot := "torso") -> float:
	if action.kind == "strike":
		return 0.98
	var accuracy: float = action.accuracy + actor.focus - target.evasion() * 1.4
	accuracy += AIM[slot]
	if slot == "torso":
		for arm in ["arm_r", "arm_l"]:
			accuracy -= COVER if target.works(arm) else 0.0
	if not actor.works("head"):
		accuracy -= 15.0
	return clampf(accuracy / 100.0 + actor.modifier("accuracy"), 0.3, 0.98)


## What the target loses when that part breaks, in words for the player.
func break_effect(target: Fighter, slot: String) -> String:
	if not target.works(slot):
		return "Already broken"
	return {"torso": "Wins the duel", "head": "Loses its technique and aim",
		"legs": "Half speed and no dodging"}.get(slot, "Loses this attack and exposes the torso")


## Parts a whole team has lost since the duel began.
func parts_lost(team: int) -> int:
	var total := 0
	for f in fighters:
		total += broken.get(f.id, 0) if f.team == team else 0
	return total


## Whether the first team won the way a duel challenge asks: {kind, value}.
## breaks: rival parts broken · intact: the lead karakuri lost none · turns: its actions · team: nobody fell.
func meets(challenge: Dictionary) -> bool:
	if winner() != 0:
		return false
	var lead: Fighter = fighters[0]
	match challenge.get("kind", ""):
		"breaks":
			return parts_lost(1) >= int(challenge.value)
		"gentle":
			return parts_lost(1) == 0
		"intact":
			return broken.get(lead.id, 0) == 0
		"turns":
			return turns.get(lead.id, 0) <= int(challenge.value)
		"team":
			return living(0).size() == fighters.filter(func(f: Fighter): return f.team == 0).size()
	return false


static func element_factor(attack: String, defence: String) -> float:
	if BEATS.get(attack, "") == defence:
		return 1.35
	return 0.75 if BEATS.get(defence, "") == attack else 1.0


## Average damage of one hit, used by the preview and the AI.
## How much of a blow reaches that part. A kokoro strike never misses, so the arms that would
## have made it miss the torso take part of it instead.
func exposure(target: Fighter, action: Dictionary, slot: String) -> float:
	if slot != "torso" or action.kind not in ["strike", "strike_all"]:
		return 1.0
	return 1.0 - SHIELD * ["arm_r", "arm_l"].filter(func(arm: String) -> bool: return target.works(arm)).size()


func expected_hit(actor: Fighter, target: Fighter, action: Dictionary, slot := "") -> float:
	var level: int = actor.parts[action.slot].level if action.has("slot") else actor.kokoro_level
	var power: float = action.power if action.has("power") else action.value
	return power * actor.vigor * Progression.part_factor(level) * (1.0 + actor.modifier("power")) \
		* (1.0 + actor.boost) * (1.0 + target.mark) * (1.0 - target.guard) \
		* element_factor(action.get("element", ""), target.element()) * exposure(target, action, slot)


## Resolves an action and returns the events the presentation should play, in order.
func perform(actor: Fighter, action_id: String, target: Fighter = null, slot := "torso") -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var action := {}
	for candidate in actions(actor):
		if candidate.id == action_id:
			action = candidate
	if action.is_empty() or not action.usable:
		return events
	if action.kind in NEEDS_TARGET and (target == null or not target.alive() or target.team == actor.team):
		return events
	actor.winding -= action.cost
	turns[actor.id] = turns.get(actor.id, 0) + 1
	events.append({"type": "action", "actor": actor.id, "action": action, "target": target.id if target else actor.id})
	var value: float = action.get("value", action.get("power", 0))
	var team := living(actor.team)
	var foes := living(1 - actor.team)
	var delay := 1.0
	match action.kind:
		"attack", "strike":
			_attack(actor, target, slot, action, events)
		"strike_all":
			for foe in foes:
				_attack(actor, foe, "torso", action, events)
		"drain":
			# A draining arm has to connect first; a kokoro reaches the spring without touching.
			if not action.has("slot"):
				_drain(actor, target, int(value), events)
			elif _attack(actor, target, slot, action, events):
				_drain(actor, target, 2, events)
		"drain_all":
			for foe in foes:
				_drain(actor, foe, int(value), events)
		"wind":
			_wind(actor, 3, events)
		"wind_team":
			for ally in team:
				_wind(ally, int(value), events)
		"guard", "guard_self":
			_status(actor, "guard", value / 100.0, events)
		"guard_team":
			for ally in team:
				_status(ally, "guard", value / 100.0, events)
		"focus":
			_status(actor, "focus", value, events)
		"boost":
			_status(actor, "boost", value / 100.0, events)
		"mark":
			_status(target, "mark", value / 100.0, events)
		"mark_all":
			for foe in foes:
				_status(foe, "mark", value / 100.0, events)
		"repair", "repair_self":
			_repair(actor, roundi(value), events)
		"repair_team":
			for ally in team:
				_repair(ally, roundi(value), events)
		"haste":
			delay = 1.0 - value / 100.0
			events.append({"type": "status", "target": actor.id, "status": "haste"})
		"haste_team":
			for ally in team:
				if ally != actor:
					ally.next_time = maxf(time, ally.next_time - 100.0 / ally.speed() * value / 100.0)
				events.append({"type": "status", "target": ally.id, "status": "haste"})
	if action.kind in ["attack", "strike", "strike_all"] or (action.kind == "drain" and action.has("slot")):
		actor.boost = 0.0
		actor.focus = 0.0
	actor.next_time = time + 100.0 / actor.speed() * delay
	if is_over():
		events.append({"type": "end", "winner": winner()})
	return events


## Returns whether any blow landed. A mark waits on its target until one does.
func _attack(actor: Fighter, target: Fighter, slot: String, action: Dictionary, events: Array[Dictionary]) -> bool:
	var landed := false
	for i in int(action.get("hits", 1)):
		if not target.alive():
			break
		if _rng.randf() > (0.9 if action.kind == "strike_all" else hit_chance(actor, target, action, slot)):
			events.append({"type": "miss", "target": target.id})
			continue
		landed = true
		var aimed := slot if target.works(slot) else "torso"
		var amount := maxi(1, roundi(expected_hit(actor, target, action, aimed) * _rng.randf_range(0.9, 1.1)))
		var before := events.size()
		_damage(target, aimed, amount, element_factor(action.get("element", ""), target.element()), events)
		if target.alive() and events.slice(before).any(func(e): return e.type == "break"):
			_wind(actor, 2, events)
			target.next_time += 100.0 / target.speed() * STAGGER
	if landed:
		target.mark = 0.0
	return landed


func _damage(target: Fighter, slot: String, amount: int, factor: float, events: Array[Dictionary]) -> void:
	var part: Dictionary = target.parts[slot]
	var dealt := mini(amount, part.hp)
	part.hp -= dealt
	events.append({"type": "damage", "target": target.id, "slot": slot, "amount": dealt, "factor": factor})
	if part.hp > 0:
		return
	events.append({"type": "break", "target": target.id, "slot": slot})
	if slot == "torso":
		events.append({"type": "defeat", "target": target.id})
		return
	broken[target.id] = broken.get(target.id, 0) + 1
	if amount - dealt > 1:
		_damage(target, "torso", (amount - dealt) / 2, factor, events)


func _drain(actor: Fighter, target: Fighter, amount: int, events: Array[Dictionary]) -> void:
	var taken := mini(amount, target.winding)
	target.winding -= taken
	actor.winding = mini(actor.winding + taken, Fighter.MAX_WINDING)
	events.append({"type": "winding", "target": target.id, "amount": -taken})
	events.append({"type": "winding", "target": actor.id, "amount": taken})


func _wind(target: Fighter, amount: int, events: Array[Dictionary]) -> void:
	var before := target.winding
	target.winding = mini(before + amount, Fighter.MAX_WINDING)
	events.append({"type": "winding", "target": target.id, "amount": target.winding - before})


func _status(target: Fighter, status: String, value: float, events: Array[Dictionary]) -> void:
	target.set(status, minf(maxf(target.get(status), value), 0.75 if status == "guard" else 100.0))
	events.append({"type": "status", "target": target.id, "status": status})


func _repair(target: Fighter, amount: int, events: Array[Dictionary]) -> void:
	var slot := target.most_damaged_slot()
	if slot == "":
		return
	var part: Dictionary = target.parts[slot]
	var healed := mini(amount, part.max_hp - part.hp)
	part.hp += healed
	events.append({"type": "repair", "target": target.id, "slot": slot, "amount": healed})
