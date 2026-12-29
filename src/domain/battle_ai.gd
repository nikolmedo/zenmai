class_name BattleAI
extends RefCounted
## Picks an action for rivals and allies by scoring every legal option.


## Returns {action, target, slot}. `skill` from 0 (clumsy) to 1 (sharp).
static func choose(battle: Battle, actor: Fighter, rng: RandomNumberGenerator, skill := 0.7) -> Dictionary:
	var best := {"action": "wind", "target": null, "slot": "torso"}
	var need := _cheapest_blow(battle, actor)
	# A spring too slack for any blow comes first: guarding on it forever would stall the duel.
	var best_score := 20.0 if actor.winding < need else (9.0 if actor.winding < 3 else 3.0)
	for action in battle.actions(actor):
		if not action.usable or action.kind == "wind":
			continue
		if action.kind in Battle.NEEDS_TARGET:
			for foe in battle.living(1 - actor.team):
				for slot in Catalog.SLOTS:
					if not foe.works(slot):
						continue
					var score := _offence(battle, actor, foe, slot, action) + rng.randf() * 18.0 * (1.0 - skill)
					if score > best_score:
						best_score = score
						best = {"action": action.id, "target": foe, "slot": slot}
		else:
			var score := _support(battle, actor, action, need) + rng.randf() * 18.0 * (1.0 - skill)
			if score > best_score:
				best_score = score
				best = {"action": action.id, "target": null, "slot": "torso"}
	return best


## The order for a turn of the round, from how things stand now and with what earlier orders leave in the spring.
static func order(battle: Battle, turn: Dictionary, rng: RandomNumberGenerator, skill := 0.7) -> Dictionary:
	var actor: Fighter = turn.actor
	var full := actor.winding
	actor.winding = battle.spare(actor)
	var choice := choose(battle, actor, rng, skill)
	actor.winding = full
	return choice


## Winding the cheapest attack still available costs.
static func _cheapest_blow(battle: Battle, actor: Fighter) -> int:
	var need := 99
	for action in battle.actions(actor):
		var blow: bool = action.kind in ["attack", "strike", "strike_all"] or (action.kind == "drain" and action.has("slot"))
		if blow and (not action.has("slot") or actor.works(action.slot)):
			need = mini(need, int(action.cost))
	return need


static func _offence(battle: Battle, actor: Fighter, foe: Fighter, slot: String, action: Dictionary) -> float:
	if action.kind == "mark":
		return 14.0 if foe.mark == 0.0 else 0.0
	if action.kind == "drain" and not action.has("slot"):
		return 4.0 + mini(foe.winding, int(action.value)) * (4.0 + actor.thief)
	var damage: float = battle.expected_hit(actor, foe, action, slot) * action.get("hits", 1) * battle.hit_chance(actor, foe, action, slot)
	var hp: float = foe.parts[slot].hp
	var score := minf(damage, hp) * (1.15 if slot == "torso" else 0.8)
	if damage >= hp:
		score += 60.0 if slot == "torso" else 14.0
	# With the spring fully wound, waiting behind a guard any longer gains nothing.
	if action.kind == "drain":
		score += mini(foe.winding, 2) * actor.thief
	return score - action.cost * 3.0 + (12.0 if actor.winding >= 6 else 0.0)


static func _support(battle: Battle, actor: Fighter, action: Dictionary, need: int) -> float:
	var value: float = action.get("value", action.get("power", 0))
	var team := battle.living(actor.team)
	var foes := battle.living(1 - actor.team)
	match action.kind:
		"repair", "repair_self":
			return value * 0.8 if actor.total_ratio() < 0.6 else 0.0
		"repair_team":
			return value * 0.6 * team.filter(func(f): return f.total_ratio() < 0.75).size()
		"guard", "guard_self":
			# Worth it when hurt, as long as the next turn can still hit back.
			return 15.0 if actor.total_ratio() < 0.5 and actor.winding - int(action.cost) + 1 >= need else 2.0
		"guard_team":
			return 7.0 * team.size()
		"boost", "focus":
			return 15.0 if actor.get(action.kind) == 0.0 and actor.winding >= action.cost + 2 else 0.0
		"haste", "haste_team":
			return 8.0 * (team.size() if action.kind == "haste_team" else 1)
		"strike_all":
			return value * 0.9 * foes.size()
		"mark_all":
			return 8.0 * foes.size()
		"drain_all":
			return foes.reduce(func(sum: float, foe: Fighter) -> float: return sum + 8.0 + mini(foe.winding, int(value)) * actor.thief, 0.0)
		"wind_team":
			return 4.0 * team.filter(func(f): return f.winding <= 3).size()
	return 0.0
