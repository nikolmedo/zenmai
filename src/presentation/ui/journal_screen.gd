class_name JournalScreen
extends UiBrowse
## Quests in progress and finished. Pressing one makes it the followed quest. A third tab keeps what was found
## around the town, see `Discoveries`.

const PLACES := {"workshop": "Three Chimes", "bazaar": "Gearwork Bazaar", "boutique": "Thread & Steam", "clinic": "Winding Clinic", "plaza": "The plaza",
	"stadium": "High Tide Stadium", "pier": "Pier 7", "shrine": "The shrine", "lighthouse": "The lighthouse", "cable_car": "The cable car", "ramen": "Ramen Hamada",
	"tinker": "Second Wind Spares", "tailor": "Needle & Tide", "drydock": "Slipway Fitters", "pit": "The Pit Stop",
	"teahouse": "The Stopped Kettle", "salvage": "Lost & Wound", "dyer": "Blue Vat",
	"printer": "The printer's corner", "warden": "The timekeeper's post", "captain": "Captain Umi's berth", "gardener": "The flower beds", "courtyard": "The yard by the canal", "stagehand": "Behind the stadium",
	"luna": "The canal steps", "mooring": "Nobu's mooring"}

const FOUND := 2 ## the tab of the discoveries

var opens_at := "" ## a page of the discoveries to open on, when a board or a bottle sent the player here


func _uses_stage() -> bool:
	return false


func _tab_list() -> Array:
	return [["flag", "Active"], ["check", "Finished"], ["pin", "Discoveries"]]


func _build() -> void:
	super()
	stage.get_parent().hide()
	detail.custom_minimum_size.x = 640
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.size_flags_stretch_ratio = 1.25
	set_title("Aya's notebook", "Your mom jotted down ideas and tea stains. You note what's left to do.")
	set_hints([["ui_accept", "Follow this story"], ["ui_cancel", "Close"]])
	if opens_at != "":
		tabs.select(FOUND)


func _on_tab_changed(index: int) -> void:
	super(index)
	set_hints([["ui_cancel", "Close"]] if index == FOUND else [["ui_accept", "Follow this story"], ["ui_cancel", "Close"]])


func _columns() -> int:
	return 1


func _empty_text() -> String:
	return "You haven't finished any stories yet." if tabs.current == 1 else "Nothing left to do. Enjoy the afternoon."


func _preferred_key() -> Variant:
	return opens_at if tabs.current == FOUND else session().state.tracked


func _items() -> Array:
	var game := session()
	if tabs.current == FOUND:
		return Discoveries.entries(game)
	var result := []
	for id in game.catalog.quests:
		if not (game.quests.is_done(id) if tabs.current == 1 else game.quests.is_active(id)):
			continue
		var quest: Dictionary = game.catalog.quests[id]
		var card := {"icon": "gear" if quest.main else "book", "tint": UiTheme.AMBER if quest.main else UiTheme.CYAN, "title": quest.name, "story": true,
			"note": "Done" if tabs.current == 1 else game.quests.step(id).objective}
		if id == game.state.tracked:
			card.tag = "Following"
		result.append({"key": id, "card": card})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return game.catalog.quests[a.key].main and not game.catalog.quests[b.key].main)
	return result


func _show_entry(entry: Dictionary) -> void:
	var game := session()
	if tabs.current == FOUND:
		Discoveries.show(detail.blank(), game, entry.key)
		return
	var quest: Dictionary = game.catalog.quests[entry.key]
	var done := game.quests.is_done(entry.key)
	var column := detail.blank()
	column.add_theme_constant_override("separation", 13)
	column.add_child(UiTheme.label("Main story" if quest.main else "Neighborhood story", 19, UiTheme.AMBER if quest.main else UiTheme.CYAN, "bold"))
	var title := UiTheme.paragraph(quest.name, 36, UiTheme.TEXT)
	title.add_theme_font_override("font", UiTheme.heading_font())
	column.add_child(title)
	column.add_child(UiTheme.paragraph(quest.desc, 21, UiTheme.SOFT))
	column.add_child(UiTheme.rule())
	var current: int = quest.steps.size() if done else int(game.state.quests[entry.key].step)
	for i in mini(current + 1, quest.steps.size()):
		var past := i < current
		var row := UiTheme.box(false, 14)
		row.add_child(UiIcon.make("check" if past else "flag", 26, UiTheme.GOOD if past else UiTheme.CYAN))
		var words := UiTheme.paragraph(quest.steps[i].objective, 21 if past else 24, UiTheme.SOFT if past else UiTheme.TEXT)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		column.add_child(row)
	if not done:
		var step := game.quests.step(entry.key)
		if step.has("point"):
			column.add_child(UiTheme.label(UiTheme.t("Place: %s") % UiTheme.t(PLACES.get(step.point, "Around the city")), 20, UiTheme.TEXT, "bold"))
		if step.kind in ["find", "beat"] and not game.quests.ready(entry.key):
			var count := game.quests.progress(entry.key)
			column.add_child(UiTheme.label(UiTheme.t("Progress: %d of %d") % [count[0], count[1]], 20, UiTheme.TEXT, "bold"))
		if step.has("challenge"):
			column.add_child(UiTheme.paragraph(UiTheme.t("Challenge: %s") % BattleUi.challenge_text(step.challenge), 20, UiTheme.AMBER))
		if not game.quests.level_met(entry.key):
			column.add_child(UiTheme.paragraph(UiTheme.t("Better reach artisan level %d first. A couple of street duels will do.") % step.min_level, 20, UiTheme.DANGER))
	elif quest.has("page"):
		column.add_child(UiTheme.rule())
		column.add_child(UiTheme.label("Aya's page", 19, UiTheme.AMBER, "bold"))
		column.add_child(UiTheme.paragraph("«%s»" % UiTheme.t(quest.page), 21, UiTheme.TEXT))
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(gap)
	column.add_child(UiTheme.rule())
	column.add_child(UiTheme.label("Reward", 19, UiTheme.SOFT, "bold"))
	var reward: Dictionary = quest.get("reward", {})
	var prizes := [UiTheme.t("%s ryo") % UiTheme.money(reward.get("ryo", 0)), UiTheme.t("%d xp") % reward.get("xp", 0)]
	column.add_child(UiTheme.paragraph("  ·  ".join(prizes), 23))
	for card in Prizes.cards(game, reward):
		var clear := MarginContainer.new() # of the scroll bar
		clear.add_theme_constant_override("margin_right", 14)
		clear.add_child(card)
		column.add_child(clear)


func _activate(entry: Dictionary) -> void:
	if tabs.current != FOUND:
		follow(entry.key)


func follow(id: String) -> bool:
	if not session().track_quest(id):
		say("That story is already over.")
		return false
	UiFx.play("accept")
	changed()
	say("Noted. I'll mark the way on your map.", true)
	return true
