class_name Discoveries
## The pages of the notebook for what the town holds besides its stories: this tide's errands, the fish log, the
## album, the riddles, the tide bell and the 11:11 Register. What has not been found yet is a row of question marks,
## never its name.

const WATERS := {"sea": "Sea", "canal": "Canal"}
const KINDS := {"sight": "A sight", "life": "Something alive", "moment": "A moment"}
const SEAL_NAMES := {"fisher": "The fish: kinds landed", "finder": "The spade: riddles solved", "eye": "The eye: pages of the album", "hand": "The hand: errands stamped"}


## One card for each page: {key, card}.
static func entries(game: GameSession) -> Array:
	var state := game.state
	var life := game.life
	var list := []
	var seen_board := "board" in state.notes
	list.append(_entry("tide", "wave", UiTheme.CYAN, "This tide" if seen_board else "???",
		UiTheme.t(Tides.PHASE_NAMES[Tides.phase(life.tide())]) if seen_board else UiTheme.t("Something is pinned up around town")))
	list.append(_entry("fish", "fish", UiTheme.CYAN, "Fish log" if not state.fish.is_empty() else "???",
		UiTheme.t("%d of %d") % [state.fish.size(), Tides.FISH.size()] if not state.fish.is_empty() else UiTheme.t("Posts with a painted fish stand by the water")))
	list.append(_entry("album", "camera", UiTheme.CYAN, "Album", UiTheme.t("%d of %d") % [state.photos.size(), TownLife.SUBJECTS.size()]))
	var bottled: bool = state.riddle >= 0 or not state.caches.is_empty()
	list.append(_entry("riddles", "bottle", UiTheme.AMBER if state.riddle >= 0 else UiTheme.CYAN, "Riddles in bottles" if bottled else "???",
		UiTheme.t("%d of %d") % [state.caches.size(), TownLife.RIDDLES.size()] if bottled else UiTheme.t("The sea brings things up")))
	var seen_bell: bool = "bell" in state.notes or state.bell
	list.append(_entry("bell", "bell", UiTheme.AMBER if state.bell else UiTheme.CYAN, "The tide bell" if seen_bell else "???",
		UiTheme.t("It rang") if state.bell else UiTheme.t("Four hollows in its frame") if seen_bell else UiTheme.t("Something waits under the clock tower")))
	var chronicle := game.chronicle
	list.append(_entry("register", "book", UiTheme.CYAN, "The 11:11 Register" if chronicle.met() else "???",
		UiTheme.t("%d of %d") % [state.clocks.size(), Chronicle.ENTRIES.size()] if chronicle.met() else UiTheme.t("Somebody winds the street clocks at night")))
	return list


static func _entry(key: String, icon: String, tint: Color, title: String, note: String) -> Dictionary:
	return {"key": key, "card": {"icon": icon, "tint": tint, "title": title, "note": note, "story": true}}


## Writes the page of one of them in the column of the detail panel.
static func show(column: BoxContainer, game: GameSession, key: String) -> void:
	column.add_theme_constant_override("separation", 11)
	column.add_child(UiTheme.label("Discoveries", 19, UiTheme.CYAN, "bold"))
	match key:
		"tide":
			_tide(column, game)
		"fish":
			_fish(column, game)
		"album":
			_album(column, game)
		"riddles":
			_riddles(column, game)
		"bell":
			_bell(column, game)
		"register":
			_register(column, game)


static func _title(column: BoxContainer, text: String, lead: String) -> void:
	var title := UiTheme.paragraph(text, 34, UiTheme.TEXT)
	title.add_theme_font_override("font", UiTheme.heading_font())
	column.add_child(title)
	column.add_child(UiTheme.paragraph(lead, 20, UiTheme.SOFT))
	column.add_child(UiTheme.rule())


## A line with a mark before it: done, to do, or not known yet.
static func _row(column: BoxContainer, icon: String, tint: Color, text: String, size := 20, color := UiTheme.TEXT) -> void:
	var row := UiTheme.box(false, 12)
	row.add_child(UiIcon.make(icon, 22, tint))
	var words := UiTheme.paragraph(text, size, color)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	var clear := MarginContainer.new() # of the scroll bar
	clear.add_theme_constant_override("margin_right", 14)
	clear.add_child(row)
	column.add_child(clear)


## What an errand asks for, in words.
static func errand_text(errand: Dictionary) -> String:
	match errand.kind:
		"catch":
			return UiTheme.t("Land a %s") % UiTheme.t(Tides.fish(errand.fish).name)
		"size":
			return UiTheme.t("Land a fish of %d cm or more") % errand.cm
		"photo":
			return UiTheme.t("Bring a fresh picture: %s") % UiTheme.t(TownLife.subject(errand.subject).name)
		"duel":
			return UiTheme.t("Win a street duel")
		"round":
			return UiTheme.t("Walk a round: %s") % ", ".join(errand.places.map(func(place: String) -> String: return UiTheme.t(JournalScreen.PLACES[place])))
	return ""


static func _tide(column: BoxContainer, game: GameSession) -> void:
	var life := game.life
	if "board" not in game.state.notes:
		_title(column, "???", "Boards with paper pinned to them stand in the plaza, on the quay, by the park and before the stadium. Somebody keeps them up to date.")
		return
	var minutes := ceili(Tides.left(game.state.play_seconds) / 60.0)
	_title(column, Tides.PHASE_NAMES[Tides.phase(life.tide())], UiTheme.t("The tide turns in %d min. With it the fish change, the boards ask for something else, and the peddler moves on.") % minutes)
	if not life.page().read:
		column.add_child(UiTheme.paragraph("You have not read a board since the tide turned. What it asks for still counts, read or not.", 20, UiTheme.AMBER))
	else:
		for errand in life.errands():
			var count := life.errand_progress(errand)
			var text := errand_text(errand)
			if count[1] > 1 and not errand.done:
				text += "  (%d/%d)" % [count[0], count[1]]
			_row(column, "check" if errand.done else "flag", UiTheme.GOOD if errand.done else UiTheme.CYAN,
				"%s  ·  %s" % [text, UiTheme.t("%s ryo and a stamp") % UiTheme.money(errand.ryo)], 21, UiTheme.SOFT if errand.done else UiTheme.TEXT)
		column.add_child(UiTheme.paragraph("All three in one tide earn a stamp more.", 18, UiTheme.SOFT))
		column.add_child(UiTheme.rule())
		column.add_child(UiTheme.paragraph("A peddler's handcart was seen in town this tide. Nobody agrees where." if life.peddler_here() else "No word of the peddler this tide.", 20, UiTheme.TEXT))
	column.add_child(UiTheme.rule())
	column.add_child(UiTheme.label(UiTheme.t("Board stamps: %d") % game.state.stamps, 21, UiTheme.AMBER, "bold"))
	column.add_child(UiTheme.paragraph("The peddler takes stamps, not ryo.", 18, UiTheme.SOFT))


static func _fish(column: BoxContainer, game: GameSession) -> void:
	var state := game.state
	if state.fish.is_empty():
		_title(column, "???", "Here and there by the water stands a post with a painted fish on it and a hand line wound around it. Nobody minds if you borrow it.")
		return
	_title(column, UiTheme.t("Fish log: %d of %d") % [state.fish.size(), Tides.FISH.size()], "What bites depends on the water, the tide and the post. Every post gives three fish a tide.")
	for row in Tides.FISH:
		if state.fish.has(row.id):
			var mine: Dictionary = state.fish[row.id]
			_row(column, "check", UiTheme.GOOD, "%s  ·  %s" % [UiTheme.t(row.name), UiTheme.t("longest %d cm, %d landed") % [mine.best, mine.n]], 21)
			column.add_child(UiTheme.paragraph(row.desc, 17, UiTheme.SOFT))
		else:
			var when: Array = row.phases.map(func(phase: String) -> String: return UiTheme.t(Tides.PHASE_NAMES[phase]).to_lower())
			var hint := "%s, %s" % [UiTheme.t(WATERS[row.water]), UiTheme.t("any tide") if when.is_empty() else " / ".join(when)]
			if row.has("spot"):
				hint += UiTheme.t(", and only at one post")
			_row(column, "lock", UiTheme.SOFT, "???  ·  %s" % hint, 20, UiTheme.SOFT)
	_next_prize(column, TownLife.FISHER_PRIZES, state.fish.size(), "A prize at %d kinds")


static func _album(column: BoxContainer, game: GameSession) -> void:
	var state := game.state
	_title(column, UiTheme.t("Album: %d of %d") % [state.photos.size(), TownLife.SUBJECTS.size()], "Raise the camera, frame something worth keeping and press the shutter. Closer and better centered earns more stars; a page can always be taken again.")
	var hint := UiTheme.box(false, 10)
	hint.add_child(UiGlyph.make("camera"))
	hint.add_child(UiTheme.label("Raise or lower the camera", 19, UiTheme.TEXT, "bold"))
	column.add_child(hint)
	for row in TownLife.SUBJECTS:
		if state.photos.has(row.id):
			_row(column, "check", UiTheme.GOOD, "%s  %s" % [UiTheme.t(row.name), "★".repeat(int(state.photos[row.id])) + "☆".repeat(3 - int(state.photos[row.id]))], 21)
			column.add_child(UiTheme.paragraph(row.desc, 17, UiTheme.SOFT))
		else:
			_row(column, "lock", UiTheme.SOFT, "???  ·  %s" % UiTheme.t(KINDS[row.kind]), 20, UiTheme.SOFT)
	_next_prize(column, TownLife.ALBUM_PRIZES, state.photos.size(), "A prize at %d pages")


static func _riddles(column: BoxContainer, game: GameSession) -> void:
	var state := game.state
	if state.riddle < 0 and state.caches.is_empty():
		_title(column, "???", "Not everything the sea brings up is a fish.")
		return
	_title(column, UiTheme.t("Riddles in bottles: %d of %d") % [state.caches.size(), TownLife.RIDDLES.size()], "Each names a place and marks nothing. Stand where it says, with the riddle in hand, and look down.")
	if state.riddle >= 0:
		column.add_child(UiTheme.label("In hand", 19, UiTheme.AMBER, "bold"))
		column.add_child(UiTheme.paragraph(TownLife.RIDDLES[state.riddle].desc, 23, UiTheme.TEXT))
	elif game.life.next_riddle() >= 0:
		column.add_child(UiTheme.paragraph("No riddle in hand. Another bottle will come up with the line, sooner or later.", 20, UiTheme.SOFT))
	else:
		column.add_child(UiTheme.paragraph("Every bottle has been answered. Whoever wrote them would be pleased.", 20, UiTheme.SOFT))
	for number: int in state.caches:
		column.add_child(UiTheme.rule())
		_row(column, "check", UiTheme.GOOD, TownLife.RIDDLES[number].desc, 18, UiTheme.SOFT)
		column.add_child(UiTheme.paragraph(TownLife.RIDDLES[number].page, 18, UiTheme.TEXT))


static func _bell(column: BoxContainer, game: GameSession) -> void:
	var state := game.state
	if "bell" not in state.notes and not state.bell:
		_title(column, "???", "Old boatmen say something hangs under the clock tower, on the side the town never looks at.")
		return
	_title(column, "The tide bell", "It rang for you, and it rings again whenever you ask." if state.bell else "Green with salt and seized solid. Four hollows are cut in its frame, each the shape of something.")
	var seals := game.life.seals()
	for id: String in seals:
		var pair: Array = seals[id]
		var full: bool = pair[0] >= pair[1]
		_row(column, "check" if full else "flag", UiTheme.GOOD if full else UiTheme.CYAN, "%s  ·  %d/%d" % [UiTheme.t(SEAL_NAMES[id]), mini(pair[0], pair[1]), pair[1]], 21)
	if game.life.sealed() and not state.bell:
		column.add_child(UiTheme.paragraph("The four hollows are filled. Go back to the bell.", 21, UiTheme.AMBER))


## Luna's own page, the street clocks as the Register has them, and Knot.
static func _register(column: BoxContainer, game: GameSession) -> void:
	var chronicle := game.chronicle
	if not chronicle.met():
		_title(column, "???", "The clocks on the street corners show 11:11 every morning. Some nights, people in the west swear they hear them tick.")
		return
	_title(column, "The 11:11 Register", "What every street was doing when time stopped, and what changed around its clock once it ran again.")
	column.add_child(UiTheme.label("Luna, by the canal steps", 21, UiTheme.AMBER, "bold"))
	column.add_child(UiTheme.paragraph("Winds the street clocks at night and remembers sounds for those who lost theirs. Where the Register asks who keeps it, there is a drawing of a moon.", 18, UiTheme.SOFT))
	for clock in Chronicle.ENTRIES.size():
		column.add_child(UiTheme.rule())
		var entry := chronicle.entry(clock)
		var wound := clock in game.state.clocks
		_row(column, "check" if wound else "lock", UiTheme.GOOD if wound else UiTheme.SOFT, entry.name, 21, UiTheme.TEXT if wound else UiTheme.SOFT)
		column.add_child(UiTheme.paragraph(UiTheme.t("At 11:11: %s") % UiTheme.t(entry.desc), 17, UiTheme.SOFT))
		if wound:
			column.add_child(UiTheme.paragraph(UiTheme.t("Since: %s") % UiTheme.t(entry.page), 18, UiTheme.TEXT))
	if chronicle.knows_knot():
		column.add_child(UiTheme.rule())
		column.add_child(UiTheme.label("Knot, on the quay", 21, UiTheme.AMBER, "bold"))
		column.add_child(UiTheme.paragraph({
			"hand": "Wound by hand after the first boat, eleven turns. Nobu is late sometimes. Knot waits.",
			"heart": "Runs on a Perpetua heart. Has not missed a boat. The column for the hum is still open.",
		}.get(chronicle.choice(), "Came back from the harbor without a voice. Nobody has written down yet what it was busy doing."), 18, UiTheme.TEXT))
	var told := Chronicle.HINTS.filter(func(row: Dictionary) -> bool: return chronicle.heard(row.id) and chronicle.pending(row.id))
	if not told.is_empty():
		column.add_child(UiTheme.rule())
		column.add_child(UiTheme.label("Luna noticed", 21, UiTheme.AMBER, "bold"))
		for row: Dictionary in told:
			column.add_child(UiTheme.paragraph(row.say, 18, UiTheme.TEXT))


static func _next_prize(column: BoxContainer, prizes: Dictionary, have: int, text: String) -> void:
	for count: int in prizes:
		if count > have:
			column.add_child(UiTheme.rule())
			column.add_child(UiTheme.label(UiTheme.t(text) % count, 19, UiTheme.AMBER, "bold"))
			return
