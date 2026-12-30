class_name Chronicle
extends RefCounted
## What Luna writes in the 11:11 Register: one entry for each street clock, what became of Knot, and the hints she has
## given. All of it is read off the state: the only things of its own it keeps are strings in `GameState.notes`.

const QUEST := "register"
const KNOT := "knot" ## the note of the choice about Knot: "knot:heart" or "knot:hand"

## In the order of `StreetClocks.SPOTS`: where it stands, what was going on there at 11:11, and what changed once it was
## wound.
const ENTRIES: Array[Dictionary] = [
	{"name": "North-west corner, by the tea house", "desc": "A kettle came off the boil and nobody had touched it.",
		"page": "Somebody has put a chair beside the post. It has been sat in."},
	{"name": "The park gate", "desc": "A dog was on its last walk of the day. It sat down and would not be told it was late.",
		"page": "The flower beds are watered at ten now, and not “when they look dry”."},
	{"name": "The west avenue", "desc": "Nine windows were lit. Nine people looked up, and no two of them at the same thing.",
		"page": "The shutters go up together again. Each used to wait for the one next door."},
	{"name": "The west end of the quay", "desc": "A net was half out of the water. They finished pulling it in by feel.",
		"page": "The crews have stopped asking the gulls what time it is."},
	{"name": "The road to the shrine", "desc": "Somebody was counting the shrine steps aloud, with a lantern, and lost the number.",
		"page": "A broom leans on the post. Nobody had swept this corner since it stopped."},
	{"name": "Before the stadium", "desc": "Two people were still arguing about a duel. Neither remembers who was winning.",
		"page": "People meet “under the clock”. They had been saying “by the trash cans”."},
	{"name": "Behind the stadium", "desc": "A late parcel was being signed for. The hour was left blank, and still is.",
		"page": "The night watchman eats dinner at dinner time. It shows."},
	{"name": "The quay below the plaza", "desc": "An accordion stopped in the middle of a waltz. The couples stayed standing in pairs.",
		"page": "Somebody finished the waltz. Badly, and to applause."},
]

## What Luna has noticed the player leave half done, the most pressing first. Kept by id once said, and never said again.
const HINTS: Array[Dictionary] = [
	{"id": "riddle", "say": "That riddle in your pocket names a place. Read it standing up: it was written by somebody walking."},
	{"id": "clocks", "say": "The clocks still stopped are the ones fewest people pass. Try the corners of the map."},
	{"id": "bell", "say": "The bell under the tower wants four things. Your notebook knows which one you're closest to."},
	{"id": "board", "say": "The board on the plaza changes with the tide. You've walked past it. Somebody pinned that paper for you."},
	{"id": "fish", "say": "Every post with a painted fish has a hand line on it. The tide is right. It's always right for something."},
	{"id": "album", "say": "You carry a camera and an empty album. Start with the stone bridge. It holds still."},
	{"id": "posters", "say": "You took one poster and left its neighbors. Ichiro printed them in order. Read the walls the same way."},
	{"id": "scraps", "say": "Good parts leave this town in bad crates. Look behind the buildings, not at them."},
	{"id": "gears", "say": "Half the loose gears landed on something. Look up before you look far."},
]

var catalog: Catalog
var state: GameState
var _session: WeakRef ## it owns this, so it is not held on to


func _init(session: GameSession) -> void:
	_session = weakref(session)
	catalog = session.catalog
	state = session.state


func _quests() -> QuestLog:
	return _session.get_ref().quests


## Luna has told the player what the Register is for.
func met() -> bool:
	return _quests().is_done(QUEST) or int(state.quests.get(QUEST, {}).get("step", 0)) > 0


## The entry of a clock, empty for as long as nobody has told the player there is a register.
func entry(clock: int) -> Dictionary:
	return ENTRIES[clock] if met() and clock >= 0 and clock < ENTRIES.size() else {}


## Luna has spoken of Knot.
func knows_knot() -> bool:
	return _quests().is_done(QUEST) or int(state.quests.get(QUEST, {}).get("step", 0)) > 1


## What was decided about Knot: "heart", "hand", or "" while it is still open.
func choice() -> String:
	return _session.get_ref().chosen(KNOT)


## Luna carries her lantern on some tides and not on others.
func lantern() -> bool:
	return Tides.dice(Tides.number(state.play_seconds), "lantern", 0).randf() < 0.4


# --- Hints ---

## The hint she would give now, {id, say}, or nothing: one a tide at most, and none twice.
func hint() -> Dictionary:
	if not met() or _page().get("hint", false):
		return {}
	for row in HINTS:
		if not heard(row.id) and pending(row.id):
			return row
	return {}


## Takes the hint of this tide.
func take_hint() -> Dictionary:
	var row := hint()
	if not row.is_empty():
		state.notes.append("hint:" + row.id)
		_page().hint = true
	return row


func heard(id: String) -> bool:
	return "hint:" + id in state.notes


## Whether the player could still do something about it.
func pending(id: String) -> bool:
	var life: TownLife = _session.get_ref().life
	match id:
		"riddle":
			return state.riddle >= 0
		"clocks":
			# While she waits for some of them, the tale asks for it already.
			return state.clocks.size() < ENTRIES.size() and not _quests().step(QUEST).has("clocks")
		"bell":
			return "bell" in state.notes and not state.bell and not life.sealed()
		"board":
			return "board" not in state.notes
		"fish":
			return state.fish.is_empty()
		"album":
			return state.photos.is_empty()
		"posters":
			return not state.posters.is_empty() and state.posters.size() < int(GameSession.POSTER_PRIZES.keys().max())
		"scraps":
			return state.scraps.is_empty()
		"gears":
			return state.gears.size() < int(GameSession.GEAR_PRIZES.keys().max())
	return false


func _page() -> Dictionary:
	return _session.get_ref().life.page()
