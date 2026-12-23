class_name Battle
extends RefCounted
## Turn order, action resolution and victory. Deterministic for a given seed.

const BEATS := {"golpe": "disparo", "disparo": "corte", "corte": "golpe"}
const WIND := {"id": "wind", "name": "Dar cuerda", "kind": "wind", "cost": 0, "desc": "Recupera 3 de cuerda."}
const NEEDS_TARGET := ["attack", "drain", "strike", "mark"]

var fighters: Array[Fighter] = []
var time := 0.0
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
	actor.cuerda = mini(actor.cuerda + 1, Fighter.MAX_CUERDA)
	return actor


## Every action the actor knows, with `usable` resolved.
func actions(actor: Fighter) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for slot in ["arm_r", "arm_l", "head"]:
		var action: Dictionary = actor.parts[slot].data.action.duplicate()
		action.id = slot
		action.slot = slot
		action.usable = actor.works(slot) and actor.cuerda >= action.cost
		list.append(action)
	for i in actor.kokoro.skills.size():
		var skill: Dictionary = actor.kokoro.skills[i].duplicate()
		if actor.kokoro_level < skill.level:
			continue
		skill.id = "skill_%d" % i
		skill.kind = skill.effect
		skill.usable = actor.cuerda >= skill.cost
		list.append(skill)
	var wind := WIND.duplicate()
	wind.usable = true
	list.append(wind)
	return list


func hit_chance(actor: Fighter, target: Fighter, action: Dictionary) -> float:
	if action.kind == "strike":
		return 0.98
	var accuracy: float = action.accuracy + actor.focus - target.evasion() * 1.4
	if not actor.works("head"):
		accuracy -= 15.0
	return clampf(accuracy / 100.0 + actor.modifier("accuracy"), 0.3, 0.98)


static func element_factor(attack: String, defence: String) -> float:
	if BEATS.get(attack, "") == defence:
		return 1.35
	return 0.75 if BEATS.get(defence, "") == attack else 1.0


## Average damage of one hit, used by the preview and the AI.
func expected_hit(actor: Fighter, target: Fighter, action: Dictionary) -> float:
	var level: int = actor.parts[action.slot].level if action.has("slot") else actor.kokoro_level
	var power: float = action.power if action.has("power") else action.value
	return power * actor.vigor * Progression.part_factor(level) * (1.0 + actor.modifier("power")) \
		* (1.0 + actor.boost) * (1.0 + target.mark) * (1.0 - target.guard) \
		* element_factor(action.get("element", ""), target.element())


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
	actor.cuerda -= action.cost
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
			if action.has("slot"):
				_attack(actor, target, slot, action, events)
			_drain(actor, target, int(value) if action.has("effect") else 2, events)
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


func _attack(actor: Fighter, target: Fighter, slot: String, action: Dictionary, events: Array[Dictionary]) -> void:
	for i in int(action.get("hits", 1)):
		if not target.alive():
			return
		if _rng.randf() > (0.9 if action.kind == "strike_all" else hit_chance(actor, target, action)):
			events.append({"type": "miss", "target": target.id})
			continue
		var amount := maxi(1, roundi(expected_hit(actor, target, action) * _rng.randf_range(0.9, 1.1)))
		var aimed := slot if target.works(slot) else "torso"
		_damage(target, aimed, amount, element_factor(action.get("element", ""), target.element()), events)
	target.mark = 0.0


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
	elif amount - dealt > 1:
		_damage(target, "torso", (amount - dealt) / 2, factor, events)


func _drain(actor: Fighter, target: Fighter, amount: int, events: Array[Dictionary]) -> void:
	var taken := mini(amount, target.cuerda)
	target.cuerda -= taken
	actor.cuerda = mini(actor.cuerda + taken, Fighter.MAX_CUERDA)
	events.append({"type": "cuerda", "target": target.id, "amount": -taken})
	events.append({"type": "cuerda", "target": actor.id, "amount": taken})


func _wind(target: Fighter, amount: int, events: Array[Dictionary]) -> void:
	var before := target.cuerda
	target.cuerda = mini(before + amount, Fighter.MAX_CUERDA)
	events.append({"type": "cuerda", "target": target.id, "amount": target.cuerda - before})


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
