extends TestCase
## Plays the story on paper: does everything on offer once, in level order, and measures how much
## experience still has to come from repeating street duels before each story gate.


var _level := 1
var _left := []
var _arrived := {} ## story duel -> "level the player has / level it asks for"


## Experience that repeats have to fill in before each gate: {quest id: missing xp}.
func shortfalls(with_sides: bool) -> Dictionary:
	var trainer := {"level": 1, "xp": 0}
	var done := {} ## quest id -> steps finished
	var beaten := {}
	var missing := {}
	var guard := 0
	while guard < 500:
		guard += 1
		var moved := false
		for id: String in catalog.rivals:
			var rival: Dictionary = catalog.rivals[id]
			if rival.street and not beaten.has(id) and int(rival.bots[0].level) <= trainer.level:
				beaten[id] = true
				Progression.gain(trainer, "trainer", roundi(rival.reward.xp * (1.0 + GameSession.FIRST_WIN_BONUS)))
				moved = true
		var wall := ""
		for id: String in catalog.quests:
			var quest: Dictionary = catalog.quests[id]
			var at: int = done.get(id, 0)
			if at >= quest.steps.size() or not (quest.main or with_sides):
				continue
			if not quest.requires.all(func(other: String) -> bool: return done.get(other, 0) >= catalog.quests[other].steps.size()):
				continue
			var step: Dictionary = quest.steps[at]
			if step.kind == "beat" and step.rivals.filter(func(rival: String) -> bool: return beaten.has(rival)).size() < int(step.get("count", step.rivals.size())):
				continue
			if int(step.get("min_level", 1)) > trainer.level:
				if quest.main:
					wall = id
				continue
			if step.kind == "battle":
				if quest.main:
					_arrived[step.rival] = "%d/%d" % [trainer.level, int(step.get("min_level", 1))]
				Progression.gain(trainer, "trainer", int(catalog.rivals[step.rival].reward.xp))
			done[id] = at + 1
			if at + 1 == quest.steps.size():
				Progression.gain(trainer, "trainer", int(quest.reward.get("xp", 0)))
			moved = true
		if moved:
			continue
		if wall == "":
			break
		var step: Dictionary = catalog.quests[wall].steps[done.get(wall, 0)]
		var gap := 0
		while trainer.level < int(step.min_level):
			gap += Progression.needed("trainer", trainer.level) - trainer.xp
			Progression.gain(trainer, "trainer", Progression.needed("trainer", trainer.level) - trainer.xp)
		missing[wall] = gap
	check(guard < 500, "the story never ends")
	_level = trainer.level
	_left = catalog.quests.keys().filter(func(id: String) -> bool: return done.get(id, 0) < catalog.quests[id].steps.size())
	for id: String in catalog.quests:
		check(not catalog.quests[id].main or done.get(id, 0) == catalog.quests[id].steps.size(), "%s cannot be finished" % id)
	return missing


func test_side_stories_carry_the_player_to_every_gate() -> void:
	var alone := shortfalls(false)
	var helped := shortfalls(true)
	print("  main story alone, xp to repeat before each gate: %s" % alone)
	print("  with every side story done once: %s, reaching each story duel at %s" % [helped, _arrived])
	print("  left for after the credits at level %d: %s" % [_level, _left])
	var total := 0
	for id: String in helped:
		total += helped[id]
		check(helped[id] <= 600, "%s: %d xp to grind even after every side story" % [id, helped[id]])
	check(total <= 1200, "%d xp of repeats in a whole playthrough" % total)
