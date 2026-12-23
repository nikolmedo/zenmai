class_name UiBrowse
extends UiScreen
## Shared layout of the workshop and the shops: 3D stage, item list by tabs, detail sheet.

var tabs: UiTabs
var stage: UiStage
var detail: UiDetail
var list: VBoxContainer
var stage_note: Label
var _cards: Array[UiCard] = []
var _entries: Array = []
var _scroll: ScrollContainer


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
	var left := UiTheme.box(true, 10)
	left.custom_minimum_size.x = 400
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 0.72
	body.add_child(left)
	stage = UiStage.make(400)
	left.add_child(stage)
	stage_note = UiTheme.label("", 20, UiTheme.INK, "bold")
	stage_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(stage_note)
	_scroll = ScrollContainer.new()
	_scroll.follow_focus = true
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(_scroll)
	# Room for the focus ring and the scroll bar.
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	margin.add_theme_constant_override("margin_right", 14)
	_scroll.add_child(margin)
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 12)
	margin.add_child(list)
	detail = UiDetail.make()
	body.add_child(detail)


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
	_entries = _items()
	for i in _entries.size():
		var entry: Dictionary = _entries[i]
		var card := UiCard.create(entry.key, entry.card, _activate.bind(entry))
		card.focus_entered.connect(_show_entry.bind(entry))
		card.focus_entered.connect(_reveal_ring.bind(card), CONNECT_DEFERRED)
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
func _reveal_ring(card: Control) -> void:
	if not is_instance_valid(card) or not card.is_inside_tree():
		return
	var top := card.global_position.y - _scroll.global_position.y - 8.0
	var below := top + card.size.y + 16.0 - _scroll.size.y
	if top < 0.0:
		_scroll.scroll_vertical += floori(top)
	elif below > 0.0:
		_scroll.scroll_vertical += ceili(below)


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


func part_card(item: Dictionary) -> Dictionary:
	var data: Dictionary = session().catalog.parts[item.id]
	var card := {"icon": data.slot, "tint": UiTheme.ELEMENTS[data.element], "title": data.name,
		"note": "%s · %s" % [UiTheme.t(data.family_name), UiTheme.t(data.action.name if data.has("action") else UiTheme.ELEMENT_NAMES[data.element])]}
	if item.has("uid"):
		card.level = item.level
		if item.damage > 0:
			card.health = clampf(1.0 - float(item.damage) / session().part_max_hp(item), 0.0, 1.0)
	return card


func changed() -> void:
	Game.changed.emit()
	refresh()
