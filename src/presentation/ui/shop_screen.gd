class_name ShopScreen
extends UiBrowse
## A parts shop (parts, kokoros and gadgets, buy and sell) or a clothes shop (with live fitting). Each sells only what
## `data/shops.json` gives it; what is already in the closet can be put on at any of them.

const CLOTHES_TABS := [["top", "Tops"], ["hat", "Hats"], ["accessory", "Accessories"], ["top_color", "Dyes"], ["bottom_color", "Trousers"], ["shoes_color", "Sneakers"]]

var kind := "bazaar"
var place := "" ## the shop it is opened at; the one on the plaza when nobody says


## Call it before or after adding the screen to the tree.
func open(shop_kind: String) -> void:
	kind = shop_kind
	if place == "" or Cast.trade(place) != kind:
		place = kind
	if _built:
		tabs.queue_free()
		for child in body.get_children():
			body.remove_child(child)
			child.queue_free()
		_cards.clear()
		_build()
		refresh()
		focus_first()
	else:
		prepare()


func _tab_list() -> Array:
	if kind == "boutique":
		# What the house sells comes first, then the drawers of the closet it has nothing for.
		var clothes: Array = session().catalog.clothes.values()
		var sold := CLOTHES_TABS.filter(func(tab: Array) -> bool: return clothes.any(func(c: Dictionary) -> bool: return c.slot == tab[0] and _here(c)))
		return sold + CLOTHES_TABS.filter(func(tab: Array) -> bool:
			return tab not in sold and clothes.any(func(c: Dictionary) -> bool: return c.slot == tab[0] and c.id in session().state.clothes))
	var result := Catalog.SLOTS.map(func(slot: String) -> Array: return [slot, UiTheme.SLOT_NAMES[slot]])
	result = result.filter(func(tab: Array) -> bool:
		return session().catalog.parts_in_shops().any(func(p: Dictionary) -> bool: return p.slot == tab[0] and _here(p)))
	if session().catalog.kokoros_in_shops().any(_here):
		result.append(["kokoro", "Kokoros"])
	if session().catalog.gadgets_in_shops().any(_here):
		result.append(["gadget", "Gadgets"])
	result.append(["ryo", "Sell"])
	return result


## Whether this is the shop that sells it.
func _here(item: Dictionary) -> bool:
	return session().catalog.seller(item.id) == place


func _build() -> void:
	super()
	if kind == "boutique":
		set_title(Cast.SHOPS.get(place, "Thread & Steam"), Cast.MOTTOS.get(place, "Try things on. The mirror doesn't charge."))
		set_hints([["ui_accept", "Buy or wear"], ["ui_cancel", "Exit"]])
	else:
		var cut := roundi(session().discount() * 100.0)
		set_title(Cast.SHOPS.get(place, "Gearwork Bazaar"), UiTheme.t(Cast.MOTTOS.get(place, "All used, all checked.")) + (UiTheme.t(" Artisan discount: %d%%.") % cut if cut > 0 else ""))
		set_hints([["ui_accept", "Select"], ["ui_cancel", "Exit"]])


func _open_slot() -> String:
	return _tab_id() if _tab_id() in Catalog.SLOTS else ""


func _tab_id() -> String:
	return _tab_list()[tabs.current][0]


func _empty_text() -> String:
	return "You have no spare parts. Equipped ones can't be sold." if _tab_id() == "ryo" else "Nothing came in today."


func _lack(price: int) -> String:
	return UiTheme.t("%s short") % UiTheme.money(price - session().state.ryo)


## What the shop has now goes first, and after it what it is waiting for, in the order it will arrive.
func _stock(items: Array) -> Array:
	var level: int = session().state.trainer.level
	var later := items.filter(func(item: Dictionary) -> bool: return Catalog.sale_level(item) > level)
	later.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return Catalog.sale_level(a) < Catalog.sale_level(b) if Catalog.sale_level(a) != Catalog.sale_level(b) else items.find(a) < items.find(b))
	return items.filter(func(item: Dictionary) -> bool: return Catalog.sale_level(item) <= level) + later


## Price of something for sale, or the level at which it arrives.
func _price_tag(data: Dictionary) -> Dictionary:
	var game := session()
	var price := game.price_of(data.price)
	var locked: bool = game.state.trainer.level < Catalog.sale_level(data)
	return {"price": price, "affordable": game.state.ryo >= price, "locked": locked,
		"lack": UiTheme.t("Level %d") % Catalog.sale_level(data) if locked else _lack(price)}


func _items() -> Array:
	var game := session()
	var tab := _tab_id()
	var result := []
	if kind == "boutique":
		# The goods of the house first, and after them the rest of the closet.
		var garments := game.catalog.clothes.values().filter(func(c: Dictionary) -> bool: return c.slot == tab)
		var closet := garments.filter(func(c: Dictionary) -> bool: return not _here(c) and c.id in game.state.clothes)
		for item in _stock(garments.filter(_here)) + closet:
			var owned: bool = item.id in game.state.clothes
			var price := game.price_of(item.price)
			var card := {"icon": item.slot, "garment": item, "look": game.state.look, "tile": true, "tint": Color(item.value) if tab.ends_with("_color") else UiTheme.CYAN, "title": item.name}
			if owned:
				card.note = "In your closet"
				if game.state.look.get(item.slot, "") == item.value:
					card.tag = "Worn"
			else:
				card.merge(_price_tag(item))
			result.append({"key": item.id, "item": item, "owned": owned, "price": price, "card": card})
	elif tab == "ryo":
		for item in game.state.parts:
			if item.uid not in game.state.equipped.values() and game.can_sell(item):
				var card := part_card(item)
				card.price = game.sell_value(item)
				result.append({"key": item.uid, "item": item, "price": card.price, "card": card})
	elif tab == "kokoro":
		for data in _stock(game.catalog.kokoros_in_shops().filter(_here)):
			var owned: bool = game.state.kokoros.any(func(k: Dictionary) -> bool: return k.id == data.id)
			var price := game.price_of(data.price)
			var card := {"icon": "kokoro", "kokoro": data.id, "tile": true, "tint": Color(data.color), "title": data.name, "note": data.temper}
			if owned:
				card.tag = "Yours"
				card.tag_color = UiTheme.CYAN
			else:
				card.merge(_price_tag(data))
			result.append({"key": data.id, "item": {"id": data.id, "level": 1, "xp": 0}, "owned": owned, "price": price, "card": card})
	elif tab == "gadget":
		for data in _stock(game.catalog.gadgets_in_shops().filter(_here)):
			var card := {"icon": data.id, "tile": true, "tint": UiDetail.gadget_tint(data), "title": data.name, "note": UiDetail.mods_text(data.mods)}
			var owned: bool = data.id in game.state.gadgets
			if owned:
				card.merge({"tag": "Yours", "tag_color": UiTheme.CYAN})
			else:
				card.merge(_price_tag(data))
			result.append({"key": data.id, "item": data, "owned": owned, "price": game.price_of(data.price), "card": card})
	else:
		for data in _stock(game.catalog.parts_in_shops().filter(func(p: Dictionary) -> bool: return p.slot == tab and _here(p))):
			var price := game.price_of(data.price)
			var item := {"id": data.id, "level": 1, "xp": 0, "damage": 0}
			var card := part_card(item)
			card.deltas = deltas_for(item)
			card.merge(_price_tag(data))
			var count := game.state.parts.filter(func(p: Dictionary) -> bool: return p.id == data.id).size()
			if count > 0:
				card.count = count
			result.append({"key": data.id, "item": item, "price": price, "card": card})
	return result


func _show_entry(entry: Dictionary) -> void:
	var game := session()
	var tab := _tab_id()
	var locked: bool = entry.card.get("locked", false)
	var enough: bool = game.state.ryo >= entry.price and not locked
	var cost := UiTheme.t("It arrives when you reach artisan level %d.") % _sale_level(entry.key) if locked else _cost_text(entry.price, enough)
	if kind == "boutique":
		var look := game.state.look.duplicate()
		look[entry.item.slot] = entry.item.value
		stage.show_human(look)
		stage_note.text = game.state.trainer.name
		if entry.owned:
			var on: bool = game.state.look.get(entry.item.slot, "") == entry.item.value
			detail.show_clothes(entry.item, game.state.look, true, "" if on else "Wear it", "You're wearing it." if on else "")
		else:
			detail.show_clothes(entry.item, game.state.look, false, "Buy", cost, enough)
	elif tab == "ryo":
		preview_karakuri(entry.item.id)
		stage_note.text = UiTheme.t("How it would look")
		detail.show_part(game, entry.item, game.state.equipped_part(game.catalog.parts[entry.item.id].slot), "Sell", UiTheme.t("They'll pay you %s ryo.") % UiTheme.money(entry.price))
	elif tab == "kokoro":
		preview_karakuri("", entry.item.id)
		stage_note.text = UiTheme.t("A heart with character")
		if entry.owned:
			detail.show_kokoro(game, game.state.kokoros.filter(func(k: Dictionary) -> bool: return k.id == entry.item.id)[0], "", "Already yours. Swap it at the workbench.")
		else:
			detail.show_kokoro(game, entry.item, "Buy", cost, enough)
	elif tab == "gadget":
		preview_karakuri()
		stage_note.text = UiTheme.t("Small things that go a long way")
		var used: Dictionary = game.catalog.gadgets.get(game.state.gadget, {})
		detail.show_gadget(entry.item, used, "" if entry.owned else "Buy", "Already yours. Choose it at the workbench." if entry.owned else cost, entry.owned or enough)
	else:
		preview_karakuri(entry.item.id)
		stage_note.text = UiTheme.t("How it would look")
		detail.show_part(game, entry.item, game.state.equipped_part(tab), "Buy", cost, enough)


func _sale_level(id: String) -> int:
	var catalog := session().catalog
	for table: Dictionary in [catalog.parts, catalog.kokoros, catalog.gadgets, catalog.clothes]:
		if table.has(id):
			return Catalog.sale_level(table[id])
	return 1


func _cost_text(price: int, enough: bool) -> String:
	if enough:
		return UiTheme.t("Costs %s ryo. You'd have %s left.") % [UiTheme.money(price), UiTheme.money(session().state.ryo - price)]
	return UiTheme.t("Costs %s ryo. You're %s short.") % [UiTheme.money(price), UiTheme.money(price - session().state.ryo)]


func _activate(entry: Dictionary) -> void:
	if kind == "boutique" and entry.owned:
		wear(entry.key)
	elif kind != "boutique" and _tab_id() == "ryo":
		confirm(UiTheme.t("Sell %s for %s ryo? You won't get it back.") % [UiTheme.t(session().catalog.parts[entry.item.id].name), UiTheme.money(entry.price)],
			"Sell", sell.bind(entry.key))
	else:
		buy(entry.key)


## Buys a part, kokoro, gadget or garment by catalogue id, according to the open shop.
func buy(id: String) -> bool:
	var game := session()
	var done := false
	if kind == "boutique":
		done = game.buy_clothes(id, place)
	elif game.catalog.kokoros.has(id):
		done = game.buy_kokoro(id, place)
	elif game.catalog.gadgets.has(id):
		done = game.buy_gadget(id, place)
	else:
		done = game.buy_part(id, place)
	if not done:
		UiFx.play("cancel")
		say(_refusal(id))
		return false
	UiFx.play("buy")
	changed()
	say("Bought! Press again to wear it." if kind == "boutique" else "Bought! It's waiting at your workbench.", true)
	UiFx.stamp(stage, "Sold")
	return true


func _refusal(id: String) -> String:
	var game := session()
	if game.catalog.seller(id) != place:
		return "They don't sell that here."
	if game.state.trainer.level < _sale_level(id):
		return UiTheme.t("That's for level %d artisans.") % _sale_level(id)
	if id in game.state.gadgets:
		return "You already have one. One is all it carries."
	if game.catalog.kokoros.has(id) and game.state.kokoros.any(func(k: Dictionary) -> bool: return k.id == id):
		return "That heart already beats with you."
	return "You can't afford it. Win a street duel and come back."


func sell(uid: int) -> bool:
	if not session().sell_part(uid):
		return false
	UiFx.play("buy")
	changed()
	say("Sold. Someone will love it.", true)
	return true


func wear(id: String) -> bool:
	var item: Dictionary = session().catalog.clothes[id]
	if session().state.look.get(item.slot, "") == item.value:
		say("You're already wearing it.", true)
		return false
	if not session().wear(id):
		return false
	UiFx.play("equip")
	changed()
	say("It suits you. Really.", true)
	stage.react("cheer")
	return true
