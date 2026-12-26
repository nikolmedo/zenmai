class_name MapScreen
extends UiScreen
## City map with every story in progress. Choosing a row or a sign makes it the destination;
## places whose rickshaw stop is known can also be reached at once.

signal travel(stop: String)

const PLACE_KINDS := {"workshop": "workshop", "bazaar": "bazaar", "boutique": "boutique", "clinic": "clinic",
	"tinker": "bazaar", "tailor": "boutique", "drydock": "clinic", "pit": "workshop",
	"teahouse": "clinic", "salvage": "bazaar", "dyer": "boutique"}

var map: UiCityMap
var guide: StreetGuide
var points := {} ## point id -> Vector3
var stops := {} ## point id of each rickshaw stop -> Vector3
var shapes: Array = []
var player := Vector2.ZERO
var yaw := 0.0
var _list: VBoxContainer
var _entries: Array[Dictionary] = []
var _rows := {} ## key -> UiButton
var _chosen := ""
var _about: Label
var _about_text: Label


func _build() -> void:
	set_title("Map of Shiokaze", "Choose where to go: the way stays marked in the city.", false)
	var column := UiTheme.box(true, 12)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_stretch_ratio = 2.1
	body.add_child(column)
	map = UiCityMap.new()
	map.shapes = shapes
	map.player = player
	map.yaw = yaw
	map.picked.connect(choose)
	column.add_child(map)
	map.focus_on(player, true)
	var side := UiTheme.panel({"pad": Vector2(22, 18)})
	side.custom_minimum_size.x = 430
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(side)
	var words := UiTheme.box(true, 10)
	side.add_child(words)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	words.add_child(scroll)
	_list = UiTheme.box(true, 8) as VBoxContainer
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	words.add_child(UiTheme.rule())
	_about = UiTheme.label("", 21, UiTheme.AMBER, "heading")
	words.add_child(_about)
	_about_text = UiTheme.paragraph("", 18)
	_about_text.custom_minimum_size.y = 76
	words.add_child(_about_text)
	_fill()


func _snapshot() -> Dictionary:
	return {"chosen": _chosen}


func _restore(state: Dictionary) -> void:
	look_at_place(state.chosen)


## Stories first, then the places of the city.
func _fill() -> void:
	for child in _list.get_children():
		child.free()
	_entries.clear()
	_rows.clear()
	var game := session()
	var together := {}
	_section("Stories")
	for id in game.quests.active():
		var quest: Dictionary = game.catalog.quests[id]
		var point: String = game.quests.place(id)
		together[point] = together.get(point, 0) + 1
		var step := game.quests.step(id)
		var text: String = UiTheme.t(step.objective)
		if not game.quests.level_met(id):
			text = UiTheme.t("Reach artisan level %d: look for street duels") % step.min_level
		_entry({"key": "quest:" + id, "name": UiTheme.t(quest.name), "text": text, "kind": "main" if quest.main else "side",
			"point": point, "title": false, "shift": Vector2(34.0 * (together[point] - 1), -36)})
	_section("Places")
	for id: String in JournalScreen.PLACES:
		if points.has(id):
			var text := "It has a rickshaw stop." if _can_ride(id) else ("There is a rickshaw stop here you have not used yet." if stops.has(id) else "")
			if game.catalog.shops.has(id):
				text = UiTheme.t(game.catalog.shops[id].sells) + (". " + UiTheme.t(text) if text != "" else "")
			_entry({"key": "place:" + id, "name": UiTheme.t(JournalScreen.PLACES[id]), "text": UiTheme.t(text), "kind": PLACE_KINDS.get(id, "place"), "point": id})
	map.places = _entries.duplicate()
	map.places.reverse()
	_mark_goal()
	look_at_place(_chosen if _rows.has(_chosen) else goal_key())


func _section(title: String) -> void:
	_list.add_child(UiTheme.label(title, 19, UiTheme.CYAN, "heading"))


func _entry(entry: Dictionary) -> void:
	if not points.has(entry.point):
		return
	var spot: Vector3 = points[entry.point]
	entry.at = Vector2(spot.x, spot.z)
	_entries.append(entry)
	var row := UiButton.make("%s   %d m" % [entry.name, roundi(player.distance_to(entry.at))], choose.bind(entry.key))
	row.alignment = HORIZONTAL_ALIGNMENT_LEFT
	row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.custom_minimum_size.y = 50
	row.add_theme_stylebox_override("normal", _face(entry.kind, false))
	row.focus_entered.connect(look_at_place.bind(entry.key))
	_list.add_child(row)
	_rows[entry.key] = row


func _face(kind: String, active: bool) -> UiNotch:
	var tint: Color = UiMiniMap.MARKS[kind][1]
	return UiNotch.make({"fill": Color(UiTheme.AMBER, 0.3) if active else UiTheme.RAISED, "line": UiTheme.AMBER if active else UiTheme.LINE, "accent": tint, "pad": Vector2(22, 9)})


func _find(key: String) -> Dictionary:
	for entry in _entries:
		if entry.key == key:
			return entry
	return {}


## The row of the current destination: a place chosen by hand, else the followed story.
func goal_key() -> String:
	var state: GameState = session().state
	return "place:" + state.goal if state.goal != "" else "quest:" + state.tracked


func _can_ride(point: String) -> bool:
	return stops.has(point) and point in session().state.stops


func look_at_place(key: String) -> void:
	var entry := _find(key)
	if entry.is_empty():
		return
	_chosen = key
	map.chosen = key
	map.focus_on(entry.at)
	_about.text = entry.name
	_about_text.text = entry.text
	var hints := [["ui_accept", "Go here"], ["tab_left", "Zoom in or out", map.toggle_zoom]]
	if _can_ride(entry.point):
		hints.append(["tab_right", "Travel by rickshaw", ride])
	hints.append(["ui_cancel", "Close"])
	set_hints(hints)


## Makes it the destination. Choosing the current place again forgets it.
func choose(key: String) -> void:
	var entry := _find(key)
	if entry.is_empty():
		return
	var game := session()
	if key.begins_with("quest:"):
		game.track_quest(key.trim_prefix("quest:"))
		say("Destination set", true)
	elif goal_key() == key:
		game.head_for("")
		say("Destination cleared", true)
	else:
		game.head_for(entry.point)
		say("Destination set", true)
	Game.changed.emit()
	_mark_goal()
	look_at_place(key)


func _mark_goal() -> void:
	var entry := _find(goal_key())
	map.goal = goal_key()
	map.route = guide.path(player, entry.at) if guide and not entry.is_empty() else PackedVector2Array()
	for key in _rows:
		_rows[key].add_theme_stylebox_override("normal", _face(_find(key).kind, key == goal_key()))


func ride() -> void:
	var entry := _find(_chosen)
	if entry.is_empty() or not _can_ride(entry.point):
		return
	if not session().quests.delivery.is_empty():
		say("You cannot take the rickshaw while carrying a parcel.")
		return
	travel.emit(entry.point)
	close()


func _on_tab(direction: int) -> void:
	if direction < 0:
		map.toggle_zoom()
	else:
		ride()


func _first_focus() -> Control:
	return _rows.get(_chosen if _rows.has(_chosen) else goal_key(), _rows.values()[0] if not _rows.is_empty() else null)
