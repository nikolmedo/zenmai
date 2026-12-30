class_name TownLife
extends RefCounted
## What there is to do in the town besides its stories: fishing with the tide, the errands of the notice boards,
## the peddler's barter, the album, the riddles that come in bottles and the tide bell. `Tides` says what each tide
## brings; this keeps what the player made of it.
##
## Every action returns a report: {ryo, xp, stamps, levels, arrivals, parts, kokoros, clothes, gadgets}, plus what
## is its own.

const FIRST_CATCH_XP := 12
const BOTTLE_EVERY := 3 ## fish landed between one bottle and the next
const PHOTO_RYO := 15
const PHOTO_XP := 8
const FULL_CARD := 1 ## stamps on top for doing all three errands of a tide
const COINS := 60 ## ryo the peddler gives for a stamp when nothing else tempts
const SEALS := {"fisher": 8, "finder": 5, "eye": 12, "hand": 12}

## What the album has a page for. Saved by id, so the ids `duellist` and `pedlar` keep their old spelling.
const SUBJECTS: Array[Dictionary] = [
	{"id": "lighthouse", "kind": "sight", "name": "The Clock Tower Light", "desc": "Stopped at 11:11 and still the first thing every boat looks for."},
	{"id": "shrine", "kind": "sight", "name": "The Shrine on the Hill", "desc": "A long stair, a quiet yard, and the whole town laid out below."},
	{"id": "stadium", "kind": "sight", "name": "High Tide Stadium", "desc": "You can hear it from the canal on Cup days."},
	{"id": "cable_car", "kind": "sight", "name": "The Cable Car Station", "desc": "The sky road starts here. The cabins smell of oil and oranges."},
	{"id": "ring", "kind": "sight", "name": "The Plaza Ring", "desc": "Where every artisan of Shiokaze lost a first duel."},
	{"id": "bridge", "kind": "sight", "name": "The Stone Bridge", "desc": "Older than the canal walls. Carp keep house under it."},
	{"id": "pier", "kind": "sight", "name": "Pier 7", "desc": "Boards, rope and salt. There were never six others."},
	{"id": "park", "kind": "sight", "name": "The Park", "desc": "Grass, old trees and the best shade in town."},
	{"id": "pigeon", "kind": "life", "name": "A Pigeon", "desc": "It was not posing. It thinks you have bread."},
	{"id": "flock", "kind": "life", "name": "Pigeons on the Wing", "desc": "Three or more in the air at once, which takes luck or a sudden run."},
	{"id": "sweeper", "kind": "life", "name": "A Sweeper at Work", "desc": "It did not stop for the picture. It never stops."},
	{"id": "cyclist", "kind": "life", "name": "A Rider Passing", "desc": "A blur with a bell. You pressed just in time."},
	{"id": "karakuri", "kind": "life", "name": "Your Karakuri", "desc": "It held still as if it knew. Maybe it did."},
	{"id": "bout", "kind": "life", "name": "A Friendly Bout", "desc": "Two karakuri in a ring, and nobody keeping score."},
	{"id": "duellist", "kind": "life", "name": "A Street Duelist", "desc": "Waiting for somebody to say the word. Probably you."},
	{"id": "clock", "kind": "moment", "name": "A Clock That Runs", "desc": "One of the street clocks, wound again and telling the hour."},
	{"id": "pedlar", "kind": "moment", "name": "The Peddler's Cart", "desc": "Here this tide, somewhere else the next."},
	{"id": "bell", "kind": "moment", "name": "The Tide Bell", "desc": "Green with salt, under the clock tower. Four hollows are cut in its frame."},
]
const ALBUM_PRIZES := {6: {"clothes": ["top_color_d8b89a"]}, 12: {"clothes": ["accessory_camera"]}, 18: {"gadgets": ["pinhole_shutter"]}}
const FISHER_PRIZES := {4: {"clothes": ["accessory_creel"]}, 8: {"gadgets": ["eel_skin_grip"]}, 12: {"ryo": 600, "clothes": ["top_color_1d4f5c"]}}

## A riddle comes in a bottle and names a place without marking it; whoever stands there with it in hand finds
## what was hidden. Saved by number: only ever add at the end.
const RIDDLES: Array[Dictionary] = [
	{"desc": "«Walk the western pier until the boards run out. Not the corner where the fishers stand: the other one.»",
		"page": "A tin box wedged under the last board of the pier, wrapped in oilcloth.", "reward": {"ryo": 120, "clothes": ["top_color_b9c4a8"]}},
	{"desc": "«Three iron giants watch over the quay. Stand between the feet of the middle one.»",
		"page": "A tin box wired under the rail that the crane runs on.", "reward": {"ryo": 150, "clothes": ["bottom_color_8c7b66"]}},
	{"desc": "«In the park the water plays with nobody to wind it. Stand on its sunset side, close enough to get wet.»",
		"page": "A tin box under a loose paving stone, by the fountain.", "reward": {"ryo": 180, "gadgets": ["buried_ratchet"]}},
	{"desc": "«Find where the canal is born, under a golden gear. On its eastern shoulder, between the bridge and the sluice wall, a black railing keeps you out of the water: lean on it.»",
		"page": "A tin box wired to the foot of the railing, a step from the water.", "reward": {"ryo": 200, "clothes": ["shoes_color_d9a23a"]}},
	{"desc": "«Every crowd faces the ring. Go around to where the stadium turns its back, and knock at the door for crates.»",
		"page": "A tin box pushed into a drain by the cargo door.", "reward": {"ryo": 240, "parts": ["komainu_legs"]}},
	{"desc": "«Climb to the shrine, then keep climbing with your eyes. Behind the hall, where no prayer is said.»",
		"page": "A tin box behind the shrine hall, under a flat stone.", "reward": {"ryo": 280, "clothes": ["top_color_5a2f52"]}},
	{"desc": "«The clock tower has a door for people and a door for whoever keeps its works: iron, with a wheel, facing the sunset. Stand below that one, where its steps meet the grass.»",
		"page": "The last tin box, at the foot of the steps of the iron door, salt all over it.", "reward": {"ryo": 400, "parts": ["namazu_arm_r"]}},
]

## What the peddler may have on the cart, for board stamps. None of it is in any shop.
const WARES: Array[Dictionary] = [
	{"id": "top_color_e8c15a", "group": "clothes", "stamps": 2}, {"id": "bottom_color_2e3d3a", "group": "clothes", "stamps": 2},
	{"id": "shoes_color_d94f6a", "group": "clothes", "stamps": 2}, {"id": "sea_glass_eye", "group": "gadgets", "stamps": 5},
	{"id": "barnacle_plate", "group": "gadgets", "stamps": 6},
]
const BELL := {"ryo": 500, "xp": 200, "gadgets": ["tide_bell"]}

var catalog: Catalog
var state: GameState
var _session: WeakRef ## it owns this, so it is not held on to
var _asked: Array[Dictionary] = [] ## the errands of the tide `_asked_in`: they are asked for many times a second
var _asked_in := -1


func _init(session: GameSession) -> void:
	_session = weakref(session)
	catalog = session.catalog
	state = session.state


func tide() -> int:
	return Tides.number(state.play_seconds)


## What was done since the tide last turned. A new tide starts a clean page.
func page() -> Dictionary:
	var now := tide()
	if int(state.tide_log.get("tide", -1)) != now:
		state.tide_log = {"tide": now, "bites": [], "done": [], "seen": [], "wins": 0, "shots": [], "catch": {}, "deals": [], "read": false}
	return state.tide_log


# --- Fishing ---

func bites_taken(spot: int) -> int:
	var bites: Array = page().bites
	return int(bites[spot]) if spot < bites.size() else 0


func bites_left(spot: int) -> int:
	return Tides.BITES - bites_taken(spot)


## The fish that takes the next cast there, {fish, cm}, or nothing when the spot is fished out for this tide.
func next_bite(spot: int) -> Dictionary:
	return Tides.bite(tide(), spot, bites_taken(spot)) if bites_left(spot) > 0 else {}


## The bite is spent, landed or not.
func _spend(spot: int) -> void:
	var bites: Array = page().bites
	while bites.size() <= spot:
		bites.append(0)
	bites[spot] = int(bites[spot]) + 1


## It got away: the line parted, or it ran off with all of it.
func lose(spot: int) -> void:
	if bites_left(spot) > 0:
		_spend(spot)


## Lands the fish on the line: the report also has {fish, cm, first, record, bottle, prizes}. `bottle` is the number of
## the riddle that came up tangled in the line, or -1.
func land(spot: int) -> Dictionary:
	var bite := next_bite(spot)
	if bite.is_empty():
		return {}
	_spend(spot)
	var entry: Dictionary = state.fish.get(bite.fish, {"n": 0, "best": 0})
	var first := int(entry.n) == 0
	var record: bool = bite.cm > int(entry.best)
	entry.n = int(entry.n) + 1
	entry.best = maxi(int(entry.best), bite.cm)
	state.fish[bite.fish] = entry
	var caught: Dictionary = page().catch
	caught[bite.fish] = maxi(int(caught.get(bite.fish, 0)), bite.cm)
	var report := _pay({"ryo": Tides.worth(bite.fish, bite.cm), "xp": FIRST_CATCH_XP if first else 0})
	report.merge({"fish": bite.fish, "cm": bite.cm, "first": first, "record": record and not first, "bottle": -1, "prizes": []})
	if first and FISHER_PRIZES.has(state.fish.size()):
		_prize(FISHER_PRIZES[state.fish.size()], report)
	if state.riddle < 0 and next_riddle() >= 0 and (landed() == 1 or landed() % BOTTLE_EVERY == 0):
		state.riddle = next_riddle()
		report.bottle = state.riddle
	return report


## Fish landed in all.
func landed() -> int:
	var total := 0
	for entry: Dictionary in state.fish.values():
		total += int(entry.n)
	return total


# --- Riddles and what they hide ---

## The first riddle not yet solved, or -1.
func next_riddle() -> int:
	for number in RIDDLES.size():
		if number not in state.caches:
			return number
	return -1


## Takes what the riddle in hand hid. Only that one: the others are still just ground. The report has {cache}.
func dig(number: int) -> Dictionary:
	if number != state.riddle or number in state.caches or number < 0 or number >= RIDDLES.size():
		return {}
	state.caches.append(number)
	state.riddle = -1
	var report := _pay(RIDDLES[number].reward)
	report.cache = number
	return report


# --- The album ---

static func subject(id: String) -> Dictionary:
	for row in SUBJECTS:
		if row.id == id:
			return row
	return {}


## Keeps a picture: stars from 1 to 3. The report has {subject, stars, first, better, prizes}; a picture no better
## than the one in the album changes nothing but still counts for an errand.
func photograph(id: String, stars: int) -> Dictionary:
	if subject(id).is_empty():
		return {}
	stars = clampi(stars, 1, 3)
	var before := int(state.photos.get(id, 0))
	var shots: Array = page().shots
	if id not in shots:
		shots.append(id)
	var report := _pay({"ryo": PHOTO_RYO, "xp": PHOTO_XP} if before == 0 else {})
	report.merge({"subject": id, "stars": stars, "first": before == 0, "better": before > 0 and stars > before, "prizes": []})
	if stars > before:
		state.photos[id] = stars
	if before == 0 and ALBUM_PRIZES.has(state.photos.size()):
		_prize(ALBUM_PRIZES[state.photos.size()], report)
	return report


# --- Errands ---

## This tide's errands as the board has them, each with `done`.
func errands() -> Array[Dictionary]:
	if _asked_in != tide():
		_asked_in = tide()
		_asked = Tides.errands(_asked_in)
	var list: Array[Dictionary] = []
	var done: Array = page().done
	for i in _asked.size():
		list.append(_asked[i].merged({"done": i in done}))
	return list


func read_board() -> void:
	page().read = true


## Somewhere a round of the town may ask for was passed by.
func pass_by(place: String) -> void:
	var seen: Array = page().seen
	if place not in seen:
		seen.append(place)


func note_win(rival_id: String) -> void:
	if catalog.rivals.has(rival_id) and catalog.rivals[rival_id].street:
		page().wins = int(page().wins) + 1


## What an errand still lacks, as [done, asked], for those that count.
func errand_progress(errand: Dictionary) -> Array:
	if errand.kind == "round":
		return [errand.places.filter(func(place: String) -> bool: return place in page().seen).size(), errand.places.size()]
	return [1 if _met(errand) else 0, 1]


func _met(errand: Dictionary) -> bool:
	var now := page()
	match errand.kind:
		"catch":
			return now.catch.has(errand.fish)
		"size":
			return now.catch.values().any(func(cm: int) -> bool: return cm >= errand.cm)
		"photo":
			return errand.subject in now.shots
		"duel":
			return int(now.wins) >= 1
		"round":
			return errand.places.all(func(place: String) -> bool: return place in now.seen)
	return false


## Stamps and pays the errands that have just been met. One report for each, with {errand, full}: `full` on the one
## that completed the card.
func settle() -> Array[Dictionary]:
	var paid: Array[Dictionary] = []
	var list := errands()
	var done: Array = page().done
	for i in list.size():
		if i in done or not _met(list[i]):
			continue
		done.append(i)
		var full := done.size() == list.size()
		var report := _pay({"ryo": list[i].ryo, "stamps": 1 + (FULL_CARD if full else 0)})
		report.merge({"errand": list[i], "full": full})
		paid.append(report)
	return paid


# --- The peddler ---

## Which of the corners his cart stands at this tide, or -1.
func peddler_place() -> int:
	return Tides.peddler(tide())


func peddler_here() -> bool:
	return peddler_place() >= 0


## What is on the cart this tide: [{id, group, stamps, sold}]. `group` is "clothes", "gadgets", "bottle" (a riddle,
## when none is in hand) or "coins". The same all tide long, whatever is bought.
func offers() -> Array[Dictionary]:
	var deals: Array = page().deals
	var list: Array[Dictionary] = []
	var fresh := WARES.filter(func(ware: Dictionary) -> bool: return ware.id in deals or not _owned(ware))
	Tides.shuffle(fresh, Tides.dice(tide(), "wares", 0))
	for ware: Dictionary in fresh.slice(0, 2):
		list.append(ware.duplicate())
	if "bottle" in deals or (state.riddle < 0 and next_riddle() >= 0):
		list.append({"id": "bottle", "group": "bottle", "stamps": 1})
	list.append({"id": "coins", "group": "coins", "stamps": 1})
	for ware in list:
		ware.sold = ware.id in deals and ware.group != "coins"
	return list


func _owned(ware: Dictionary) -> bool:
	return ware.id in state.get(ware.group)


## Barters stamps for the `index`-th thing on the cart. The report has {ware}; empty when it cannot be had.
func trade(index: int) -> Dictionary:
	var list := offers()
	if not peddler_here() or index < 0 or index >= list.size() or list[index].sold or state.stamps < int(list[index].stamps):
		return {}
	var ware := list[index]
	state.stamps -= int(ware.stamps)
	page().deals.append(ware.id)
	var reward := {}
	match ware.group:
		"coins":
			reward = {"ryo": COINS}
		"bottle":
			state.riddle = next_riddle()
		_:
			reward = {ware.group: [ware.id]}
	var report := _pay(reward)
	report.ware = ware
	return report


# --- The tide bell ---

## How far each of the four seals is: name -> [have, needed].
func seals() -> Dictionary:
	return {"fisher": [state.fish.size(), SEALS.fisher], "finder": [state.caches.size(), SEALS.finder],
		"eye": [state.photos.size(), SEALS.eye], "hand": [int(state.stamped), SEALS.hand]}


func sealed() -> bool:
	return seals().values().all(func(pair: Array) -> bool: return pair[0] >= pair[1])


## Rings it for the first time. Empty until the four seals are earned, and after.
func ring_bell() -> Dictionary:
	if state.bell or not sealed():
		return {}
	state.bell = true
	return _pay(BELL)


func _prize(reward: Dictionary, report: Dictionary) -> void:
	var extra := _pay(reward)
	report.prizes.append(extra)
	report.levels += extra.levels
	report.arrivals.append_array(extra.arrivals)


func _pay(reward: Dictionary) -> Dictionary:
	var report := {"ryo": int(reward.get("ryo", 0)), "xp": int(reward.get("xp", 0)), "stamps": int(reward.get("stamps", 0)),
		"parts": [], "kokoros": [], "clothes": [], "gadgets": []}
	var level: int = state.trainer.level
	_session.get_ref()._grant(reward, report)
	state.stamps += report.stamps
	state.stamped += report.stamps
	report.levels = Progression.gain(state.trainer, "trainer", report.xp)
	report.arrivals = catalog.arrivals(level, state.trainer.level)
	return report
