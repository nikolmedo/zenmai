class_name Prizes
## What a duel or a story hands over, told the same way in the journal, the results and the prizes of a story.

const GROUPS: Array[String] = ["kokoros", "parts", "gadgets", "clothes"]


## A card for each thing in the reward or report: a part, a heart, a gadget or something to wear.
static func cards(session: GameSession, gains: Dictionary) -> Array[UiCard]:
	var list: Array[UiCard] = []
	var catalog := session.catalog
	for id: String in gains.get("parts", []):
		var data: Dictionary = catalog.parts[id]
		list.append(_card({"icon": data.slot, "slot": data.slot, "family": data.family, "tint": UiTheme.ELEMENTS[data.element], "title": data.name,
			"note": UiTheme.t("%s · new part") % UiTheme.t(data.family_name), "level": 1 if id == gains.get("spoil", "") else session.tune_limit()}))
	for id: String in gains.get("kokoros", []):
		var data: Dictionary = catalog.kokoros[id]
		list.append(_card({"icon": "kokoro", "kokoro": id, "tint": Color(data.color), "title": UiTheme.t("%s kokoro") % UiTheme.t(data.name),
			"note": UiTheme.t("%s · new heart") % UiTheme.t(data.temper)}))
	for id: String in gains.get("gadgets", []):
		var data: Dictionary = catalog.gadgets[id]
		list.append(_card({"icon": id, "tint": UiDetail.gadget_tint(data), "title": data.name, "note": UiTheme.t("Gadget · %s") % UiDetail.mods_text(data.mods)}))
	for id: String in gains.get("clothes", []):
		var data: Dictionary = catalog.clothes[id]
		list.append(_card({"icon": data.slot, "garment": data, "look": session.state.look, "tint": UiTheme.CYAN, "title": data.name, "note": "For your closet"}))
	return list


static func names(catalog: Catalog, gains: Dictionary) -> Array[String]:
	var list: Array[String] = []
	var tables := {"kokoros": catalog.kokoros, "parts": catalog.parts, "gadgets": catalog.gadgets, "clothes": catalog.clothes}
	for group in GROUPS:
		for id: String in gains.get(group, []):
			var title := UiTheme.t(tables[group][id].name)
			list.append(UiTheme.t("%s kokoro") % title if group == "kokoros" else title)
	return list


## "New at <shop>: A and 3 more", a line of it for every shop with something new, or nothing. Gadgets go first and hearts
## after them: there are few of either.
static func arrivals_text(items: Array) -> String:
	if items.is_empty():
		return ""
	var hearts := items.filter(func(item: Dictionary) -> bool: return item.has("skills"))
	var gadgets := items.filter(func(item: Dictionary) -> bool: return item.has("mods") and not item.has("skills"))
	var rest := items.filter(func(item: Dictionary) -> bool: return not item.has("mods"))
	var by_shop := {}
	for item: Dictionary in gadgets + hearts + rest:
		by_shop.get_or_add(Game.catalog.seller(item.id), []).append(UiTheme.t("%s kokoro") % UiTheme.t(item.name) if item in hearts else UiTheme.t(item.name))
	var news := PackedStringArray()
	for shop: String in by_shop:
		var names: Array = by_shop[shop]
		news.append(UiTheme.t("New at %s: %s") % [UiTheme.t(Cast.SHOPS[shop]), names[0]] + (UiTheme.t(" and %d more") % (names.size() - 1) if names.size() > 1 else ""))
	return "\n".join(news)


## Ends a column of prizes: what is new in the shops, and at the foot the button that carries on.
static func close_column(column: Control, arrivals: Array, done: Callable) -> UiButton:
	var text := arrivals_text(arrivals)
	if text != "":
		var news := UiTheme.panel()
		news.add_child(UiTheme.paragraph(text, 20, UiTheme.AMBER))
		column.add_child(news)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(gap)
	var next := UiButton.make("Carry on", done, true)
	next.custom_minimum_size.y = 64
	next.sound = ""
	column.add_child(next)
	return next


static func _card(data: Dictionary) -> UiCard:
	var card := UiCard.create("", data, func() -> void: pass)
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return card
