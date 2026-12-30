class_name Tides
extends RefCounted
## What comes and goes with the tide: which fish bite where, what the notice boards ask for and whether the peddler
## is in town. Everything is drawn from the number of the tide, so the same tide is always the same one.

const SPAN := 720.0 ## seconds walked in the town from one turn of the tide to the next
const PHASES: Array[String] = ["low", "flood", "high", "ebb"]
const PHASE_NAMES := {"low": "Low tide", "flood": "Rising tide", "high": "High tide", "ebb": "Falling tide"}
const BITES := 3 ## fish a spot gives up before it wants the tide to turn

## The water at each place a line can be cast from, and what the log calls it. Saved by number: add at the end.
const SPOTS: Array[Dictionary] = [
	{"water": "sea", "name": "The west pier"}, {"water": "sea", "name": "Pier 7"},
	{"water": "sea", "name": "The quay wall"}, {"water": "sea", "name": "The rocks under the light"},
	{"water": "canal", "name": "The canal, north reach"}, {"water": "canal", "name": "The canal by the plaza"},
	{"water": "canal", "name": "The canal mouth"},
]

## `cm` is the shortest and the longest ever landed, `pull` how hard it fights (0 to 1), `weight` how often it is
## the one that bites. `phases` empty means any tide; `spot` ties a legend to one place.
const FISH: Array[Dictionary] = [
	{"id": "mackerel", "name": "Horse Mackerel", "water": "sea", "phases": [], "cm": [14, 30], "pull": 0.3, "weight": 10, "ryo": 8,
		"desc": "Comes in shoals with every tide. The ramen shop salts them by the crate."},
	{"id": "mullet", "name": "Striped Mullet", "water": "sea", "phases": ["flood", "high"], "cm": [24, 52], "pull": 0.5, "weight": 7, "ryo": 12,
		"desc": "Jumps for no reason anyone has found. Follows the rising water up to the quay wall."},
	{"id": "bream", "name": "Black Bream", "water": "sea", "phases": ["high"], "cm": [22, 48], "pull": 0.65, "weight": 5, "ryo": 22,
		"desc": "Nibbles the barnacles off the piles at high water, and steals bait like a pickpocket."},
	{"id": "flounder", "name": "Sand Flounder", "water": "sea", "phases": ["low", "ebb"], "cm": [20, 45], "pull": 0.45, "weight": 6, "ryo": 18,
		"desc": "Lies flat where the water has gone thin. Both eyes on one side, both on you."},
	{"id": "squid", "name": "Lamp Squid", "water": "sea", "phases": ["ebb", "low"], "cm": [15, 36], "pull": 0.4, "weight": 5, "ryo": 20,
		"desc": "Flickers like a bad bulb when it is angry, which is always once hooked."},
	{"id": "yellowtail", "name": "Yellowtail", "water": "sea", "phases": ["flood"], "cm": [50, 96], "pull": 0.85, "weight": 2, "ryo": 45,
		"desc": "Rides in on the rising tide and takes the line as if it were late for something."},
	{"id": "goby", "name": "Canal Goby", "water": "canal", "phases": [], "cm": [6, 14], "pull": 0.15, "weight": 10, "ryo": 5,
		"desc": "Small, brave and everywhere. Children catch them with a thread and a grain of rice."},
	{"id": "carp", "name": "Crucian Carp", "water": "canal", "phases": [], "cm": [12, 32], "pull": 0.4, "weight": 7, "ryo": 9,
		"desc": "Has lived under the same bridge longer than most shops have been open."},
	{"id": "eel", "name": "Glass Eel", "water": "canal", "phases": ["flood", "high"], "cm": [40, 82], "pull": 0.7, "weight": 4, "ryo": 26,
		"desc": "Climbs the canal with the tide and ties itself in knots to stay there."},
	{"id": "sweetfish", "name": "Sweetfish", "water": "canal", "phases": ["ebb", "low"], "cm": [12, 25], "pull": 0.45, "weight": 5, "ryo": 16,
		"desc": "Smells faintly of melon. Runs down to the mouth when the water falls."},
	{"id": "brass_koi", "name": "The Brass Koi", "water": "canal", "phases": ["high"], "spot": 4, "cm": [62, 90], "pull": 1.0, "weight": 2, "ryo": 80,
		"desc": "Scales like watch plates and a key on its back. Somebody wound it forty years ago and it has not stopped since."},
	{"id": "lantern_ray", "name": "The Lantern Ray", "water": "sea", "phases": ["low"], "spot": 3, "cm": [70, 120], "pull": 1.0, "weight": 2, "ryo": 90,
		"desc": "Glides under the rocks at dead low water, a slow kite with a light at the end of its tail."},
]

const ERRANDS: Array[String] = ["catch", "size", "photo", "duel", "round"]
const ERRAND_RYO := {"catch": 45, "size": 50, "photo": 40, "duel": 60, "round": 50}
## Places a round of the town may ask to pass by, and pictures the board may ask for: those that never fail to be there.
const ROUND: Array[String] = ["plaza", "stadium", "pier", "shrine", "lighthouse", "cable_car", "printer", "warden", "captain", "gardener", "courtyard", "stagehand"]
const SNAPS: Array[String] = ["lighthouse", "shrine", "stadium", "cable_car", "ring", "bridge", "pier", "park", "pigeon", "sweeper", "karakuri"]
const PEDDLER_DAYS := 0.6 ## share of the tides that bring the peddler
const PEDDLER_PLACES := 5 ## corners of the town where the cart may stand


static func number(play_seconds: float) -> int:
	return int(play_seconds / SPAN)


static func phase(tide: int) -> String:
	return PHASES[posmod(tide, PHASES.size())]


## Seconds until it turns.
static func left(play_seconds: float) -> float:
	return SPAN - fmod(play_seconds, SPAN)


static func fish(id: String) -> Dictionary:
	for row in FISH:
		if row.id == id:
			return row
	return {}


## Whether that fish is about at that spot in that tide.
static func swims(row: Dictionary, tide: int, spot: int) -> bool:
	return row.water == SPOTS[spot].water and (row.phases.is_empty() or phase(tide) in row.phases) and int(row.get("spot", spot)) == spot


## The fish that takes the `turn`-th cast at a spot in a tide: {fish, cm}.
static func bite(tide: int, spot: int, turn: int) -> Dictionary:
	var dice := dice(tide, "bite", spot * 16 + turn)
	var about := FISH.filter(func(row: Dictionary) -> bool: return swims(row, tide, spot))
	var total := 0
	for row: Dictionary in about:
		total += int(row.weight)
	var pick := dice.randi() % total
	var chosen: Dictionary = about[0]
	for row: Dictionary in about:
		pick -= int(row.weight)
		if pick < 0:
			chosen = row
			break
	# Most are small: the long ones are what records are for.
	var cm := int(round(lerpf(chosen.cm[0], chosen.cm[1], pow(dice.randf(), 1.7))))
	return {"fish": chosen.id, "cm": cm}


## What the fish stall pays for one of that length.
static func worth(id: String, cm: int) -> int:
	var row := fish(id)
	return int(round(row.ryo * (0.7 + 0.6 * inverse_lerp(row.cm[0], row.cm[1], cm))))


## Everything that will bite in a tide, spot by spot, in the order of the casts.
static func table(tide: int) -> Array:
	var all := []
	for spot in SPOTS.size():
		for turn in BITES:
			all.append(bite(tide, spot, turn))
	return all


## The three errands the boards put up in a tide. Each is {kind, ryo} and what it asks for: `fish`, `cm`, `subject`
## or `places`. Whatever is asked of the water does bite somewhere in that tide.
static func errands(tide: int) -> Array[Dictionary]:
	var dice := dice(tide, "errands", 0)
	var kinds := ERRANDS.duplicate()
	shuffle(kinds, dice)
	var biting := table(tide)
	var list: Array[Dictionary] = []
	for kind: String in kinds.slice(0, 3):
		var errand := {"kind": kind, "ryo": ERRAND_RYO[kind]}
		match kind:
			"catch":
				# Never a legend: the board asks for what a patient hour brings.
				var common := biting.filter(func(one: Dictionary) -> bool: return not fish(one.fish).has("spot"))
				errand.fish = common[dice.randi() % common.size()].fish
			"size":
				var lengths := biting.map(func(one: Dictionary) -> int: return one.cm)
				lengths.sort()
				errand.cm = lengths[lengths.size() * 2 / 3] # a third of this tide's fish are as long
			"photo":
				errand.subject = SNAPS[dice.randi() % SNAPS.size()]
			"round":
				var places := ROUND.duplicate()
				shuffle(places, dice)
				errand.places = places.slice(0, 3)
		list.append(errand)
	return list


## Where the peddler's cart stands in a tide, out of `places` of them, or -1 when he is elsewhere. The first tide of a
## game never has him, and he does not come back to the place he has just left.
static func peddler(tide: int, places := PEDDLER_PLACES) -> int:
	if tide < 1 or dice(tide, "pedlar", 0).randf() >= PEDDLER_DAYS:
		return -1
	var order := range(places)
	shuffle(order, dice(tide / places, "rounds", 0))
	return order[tide % places]


## Dice of their own for each thing in each tide: asking twice gives the same.
static func dice(tide: int, what: String, extra: int) -> RandomNumberGenerator:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(what) + tide * 7919 + extra * 104729
	dice.randi()
	return dice


static func shuffle(list: Array, dice: RandomNumberGenerator) -> void:
	for i in range(list.size() - 1, 0, -1):
		var j := dice.randi() % (i + 1)
		var kept: Variant = list[i]
		list[i] = list[j]
		list[j] = kept
