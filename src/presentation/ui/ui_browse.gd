class_name UiBrowse
extends UiScreen
## Shared layout of the workshop and the shops: grid of items on the left, robot in the middle, detail on the right.

var tabs: UiTabs
var stage: UiStage
var detail: UiDetail
var list: GridContainer
var stage_note: Label
var _cards: Array[UiCard] = []
var _entries: Array = []
var _scroll: ScrollContainer
var _filters: HBoxContainer
var _filter_row: ScrollContainer
var _family := "" ## internal id of the family shown, or "" for all


func _snapshot() -> Dictionary:
	return {"tab": tabs.current}


func _restore(state: Dictionary) -> void:
	tabs.select(state.tab)


## [[icon, caption], ...]
func _tab_list() -> Array:
	return []


## [{key, card, ...}] for the current tab.
func _items() -> Array:
	return []


func _empty_text() -> String:
	return "Acá no hay nada por ahora."


func _show_entry(_entry: Dictionary) -> void:
	pass


func _activate(_entry: Dictionary) -> void:
	pass


## Key of the item to focus when a tab opens.
func _preferred_key() -> Variant:
	return null


func _build() -> void:
	_cards.clear()
	tabs = UiTabs.make(_tab_list())
	tabs.changed.connect(_on_tab_changed)
	body.get_parent().add_child(tabs)
	body.get_parent().move_child(tabs, body.get_index())
	var shelf := UiTheme.panel({"pad": Vector2(12, 14)})
	shelf.name = "shelf"
	shelf.custom_minimum_size.x = 572
	body.add_child(shelf)
	var shelf_column := UiTheme.box(true, 6)
	shelf.add_child(shelf_column)
	_filter_row = ScrollContainer.new()
	_filter_row.follow_focus = true
	_filter_row.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_filter_row.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_filter_row.custom_minimum_size.y = 50
	shelf_column.add_child(_filter_row)
	var filter_margin := MarginContainer.new()
	for side in ["left", "top", "bottom", "right"]:
		filter_margin.add_theme_constant_override("margin_" + side, 6)
	_filter_row.add_child(filter_margin)
	_filters = UiTheme.box(false, 8) as HBoxContainer
	filter_margin.add_child(_filters)
	_scroll = ScrollContainer.new()
	_scroll.follow_focus = true
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shelf_column.add_child(_scroll)
	# Room for the focus ring and the scroll bar.
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	margin.add_theme_constant_override("margin_right", 14)
	_scroll.add_child(margin)
	list = GridContainer.new()
	list.columns = 3
	list.add_theme_constant_override("h_separation", 12)
	list.add_theme_constant_override("v_separation", 12)
	margin.add_child(list)
	var middle := UiTheme.box(true, 10)
	middle.name = "middle"
	middle.custom_minimum_size.x = 400
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(middle)
	stage = UiStage.make(400)
	middle.add_child(stage)
	stage_note = UiTheme.label("", 18, UiTheme.TEXT, "bold")
	stage_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage_note.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stage_note.add_theme_stylebox_override("normal", UiNotch.make({"notch": 8.0, "pad": Vector2(18, 5)}))
	middle.add_child(stage_note)
	detail = UiDetail.make()
	body.add_child(detail)
	if _uses_stage():
		show_backdrop(stage)


func _uses_stage() -> bool:
	return true


func refresh() -> void:
	super()
	rebuild(_focused_key())


func _focused_key() -> Variant:
	for card in _cards:
		if card.is_inside_tree() and card.has_focus():
			return card.key
	return null


## Rebuilds the list and puts the focus on the same item, or on its neighbour if it is gone.
func rebuild(keep: Variant = null) -> void:
	var place := -1
	var had_focus := false
	for i in _cards.size():
		if keep != null and _cards[i].key == keep:
			place = i
		had_focus = had_focus or (_cards[i].is_inside_tree() and _cards[i].has_focus())
	var scrolled := _scroll.scroll_vertical
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	_cards.clear()
	_entries = _filtered(_items())
	var big := _entries.size() <= 6 # short lists get large pictures
	list.columns = 2 if big else 3
	for i in _entries.size():
		var entry: Dictionary = _entries[i]
		entry.card.big = big
		var card := UiCard.create(entry.key, entry.card, _activate.bind(entry))
		card.focus_entered.connect(_show_entry.bind(entry))
		card.focus_entered.connect(_reveal_ring.bind(_cards.size()), CONNECT_DEFERRED)
		list.add_child(card)
		_cards.append(card)
	if _entries.is_empty():
		var note := UiTheme.paragraph(_empty_text(), 21, UiTheme.SOFT)
		list.add_child(note)
		detail.show_note("Sin piezas", _empty_text())
		if had_focus and is_inside_tree():
			tabs.button(tabs.current).grab_focus()
		return
	var target := _index_of(keep)
	if target < 0:
		target = clampi(place, 0, _entries.size() - 1) if place >= 0 else maxi(_index_of(_preferred_key()), 0)
	_show_entry(_entries[target])
	if had_focus:
		_scroll.scroll_vertical = scrolled
		UiFx.quiet = true
		_cards[target].grab_focus()
		UiFx.quiet = false


## follow_focus stops at the card's edge, which would clip the ring around it.
func _reveal_ring(index: int) -> void:
	if index >= _cards.size() or not _cards[index].is_inside_tree(): # the list changed meanwhile
		return
	var card := _cards[index]
	var top := card.global_position.y - _scroll.global_position.y - 8.0
	var below := top + card.size.y + 16.0 - _scroll.size.y
	if top < 0.0:
		_scroll.scroll_vertical += floori(top)
	elif below > 0.0:
		_scroll.scroll_vertical += ceili(below)


## Keeps the chosen family and refreshes the chips above the grid.
func _filtered(entries: Array) -> Array:
	var names := {}
	for entry in entries:
		if entry.card.has("family"):
			names[entry.card.family] = entry.card.family_name
	if not names.has(_family):
		_family = ""
	_filter_row.visible = names.size() > 1
	var ids := [""] + names.keys()
	if ids != _filters.get_children().map(func(chip: Node) -> String: return chip.get_meta("family")):
		for chip in _filters.get_children():
			_filters.remove_child(chip)
			chip.queue_free()
		for id: String in ids:
			var chip := UiButton.make("Todas" if id == "" else names[id], filter_by.bind(id))
			chip.sound = "move"
			chip.set_meta("family", id)
			chip.custom_minimum_size = Vector2(64, 36)
			chip.add_theme_font_size_override("font_size", 16)
			_filters.add_child(chip)
	for chip in _filters.get_children():
		var on: bool = chip.get_meta("family") == _family
		for state in ["normal", "hover", "pressed"]:
			chip.add_theme_stylebox_override(state, UiNotch.make({"fill": UiTheme.CYAN if on else Color(UiTheme.DEEP, 0.5), "notch": 7.0, "pad": Vector2(13, 4)}))
		for ink in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
			chip.add_theme_color_override(ink, UiTheme.DEEP if on else UiTheme.TEXT)
	return entries.filter(func(entry: Dictionary) -> bool: return _family == "" or entry.card.get("family", "") == _family)


func filter_by(family: String) -> void:
	_family = family
	_scroll.scroll_vertical = 0
	rebuild()


func _index_of(key: Variant) -> int:
	for i in _entries.size():
		if key != null and _entries[i].key == key:
			return i
	return -1


func _first_focus() -> Control:
	if _cards.is_empty():
		return tabs.button(tabs.current)
	return _cards[maxi(_index_of(_preferred_key()), 0)]


func _on_tab(direction: int) -> void:
	tabs.step(direction)


func _on_tab_changed(_index: int) -> void:
	say("")
	_scroll.scroll_vertical = 0
	var on_tabs := is_inside_tree() and get_viewport().gui_get_focus_owner() in tabs.get_children()
	rebuild()
	if not on_tabs:
		focus_first()


# --- Karakuri helpers ---

func families_with(part_id := "") -> Dictionary:
	var result := {}
	for slot in Catalog.SLOTS:
		result[slot] = session().catalog.parts[session().state.equipped_part(slot).id].family
	if part_id != "":
		var part: Dictionary = session().catalog.parts[part_id]
		result[part.slot] = part.family
	return result


## Shows the player's karakuri, optionally wearing another part or kokoro.
func preview_karakuri(part_id := "", kokoro_id := "") -> void:
	var game := session()
	var broken := []
	for slot in Catalog.SLOTS:
		var item := game.state.equipped_part(slot)
		if item.damage >= game.part_max_hp(item) and not (part_id != "" and game.catalog.parts[part_id].slot == slot):
			broken.append(slot)
	var kokoro: Dictionary = game.catalog.kokoros[kokoro_id if kokoro_id else game.state.kokoro().id]
	stage.show_karakuri(families_with(part_id), Color(kokoro.color), broken)
	var captions := {}
	for slot in Catalog.SLOTS:
		captions[slot] = UiTheme.t(game.catalog.parts[part_id if part_id != "" and game.catalog.parts[part_id].slot == slot else game.state.equipped_part(slot).id].name)
	stage.set_callouts(captions, _open_slot())


## Change in armor and in the main number of a part against the one in use, for the arrows of its card.
func deltas_for(item: Dictionary) -> Array:
	var game := session()
	var data: Dictionary = game.catalog.parts[item.id]
	var used := game.state.equipped_part(data.slot)
	if used.get("uid", -1) == item.get("uid", -2):
		return []
	var mine: Dictionary = game.catalog.parts[used.id]
	var out := [["shield", game.part_max_hp(item) - game.part_max_hp(used), false]]
	if data.has("speed"):
		out.append(["speed", data.speed - mine.speed, false])
	elif data.has("action") and data.action.kind == mine.action.kind:
		out.append([data.action.element if data.action.element else "key", UiDetail._power(data.action, item.level) - UiDetail._power(mine.action, used.level), false])
	return out.filter(func(delta: Array) -> bool: return delta[1] != 0)


## Slot highlighted on the robot.
func _open_slot() -> String:
	return ""


func part_card(item: Dictionary) -> Dictionary:
	var data: Dictionary = session().catalog.parts[item.id]
	var card := {"icon": data.slot, "slot": data.slot, "family": data.family, "family_name": data.family_name, "tile": true,
		"tint": UiTheme.ELEMENTS[data.element], "title": data.name,
		"note": "%s · %s" % [UiTheme.t(data.family_name), UiTheme.t(data.action.name if data.has("action") else UiTheme.ELEMENT_NAMES[data.element])]}
	if item.has("uid"):
		card.level = item.level
		if item.damage > 0:
			card.health = clampf(1.0 - float(item.damage) / session().part_max_hp(item), 0.0, 1.0)
	return card


func changed() -> void:
	Game.changed.emit()
	refresh()
