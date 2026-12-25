class_name ShopScreen
extends UiBrowse
## Bazaar (parts and kokoros, buy and sell) and boutique (clothes with live fitting).

const CLOTHES_TABS := [["top", "Tops"], ["hat", "Hats"], ["accessory", "Accessories"], ["top_color", "Dyes"]]

var kind := "bazaar"
var place := "" ## the shop it is opened at, when that is a branch with a name of its own


## Call it before or after adding the screen to the tree.
func open(shop_kind: String) -> void:
	kind = shop_kind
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
		return CLOTHES_TABS
	var result := Catalog.SLOTS.map(func(slot: String) -> Array: return [slot, UiTheme.SLOT_NAMES[slot]])
	result.append_array([["kokoro", "Kokoros"], ["ryo", "Sell"]])
	return result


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
	return "You have no spare parts. Equipped ones can't be sold." if _tab_id() == "ryo" else "Nothing came in today. Come back at a higher level."


func _lack(price: int) -> String:
	return UiTheme.t("%s short") % UiTheme.money(price - session().state.ryo)


func _items() -> Array:
	var game := session()
	var tab := _tab_id()
	var result := []
	if kind == "boutique":
		for item in game.catalog.clothes.values():
			if item.slot != tab:
				continue
			var owned: bool = item.id in game.state.clothes
			var price := game.price_of(item.price)
			var card := {"icon": item.slot, "garment": item, "look": game.state.look, "tile": true, "tint": Color(item.value) if tab == "top_color" else UiTheme.CYAN, "title": item.name}
			if owned:
				card.note = "In your closet"
				if game.state.look.get(item.slot, "") == item.value:
					card.tag = "Worn"
			else:
				card.merge({"price": price, "affordable": game.state.ryo >= price, "locked": game.state.trainer.level < item.level})
				card.lack = UiTheme.t("Level %d") % item.level if card.locked else _lack(price)
			result.append({"key": item.id, "item": item, "owned": owned, "price": price, "card": card})
	elif tab == "ryo":
		for item in game.state.parts:
			if item.uid not in game.state.equipped.values():
				var card := part_card(item)
				card.price = game.sell_value(item)
				result.append({"key": item.uid, "item": item, "price": card.price, "card": card})
	elif tab == "kokoro":
		for data in game.catalog.kokoros_for_sale(game.state.trainer.level):
			var owned: bool = game.state.kokoros.any(func(k: Dictionary) -> bool: return k.id == data.id)
			var price := game.price_of(data.price)
			var card := {"icon": "kokoro", "kokoro": data.id, "tile": true, "tint": Color(data.color), "title": data.name, "note": data.temper}
			if owned:
				card.tag = "Yours"
				card.tag_color = UiTheme.CYAN
			else:
				card.merge({"price": price, "affordable": game.state.ryo >= price, "lack": _lack(price)})
			result.append({"key": data.id, "item": {"id": data.id, "level": 1, "xp": 0}, "owned": owned, "price": price, "card": card})
	else:
		for data in game.catalog.parts_for_sale(game.state.trainer.level):
			if data.slot != tab:
				continue
			var price := game.price_of(data.price)
			var item := {"id": data.id, "level": 1, "xp": 0, "damage": 0}
			var card := part_card(item)
			card.deltas = deltas_for(item)
			card.merge({"price": price, "affordable": game.state.ryo >= price, "lack": _lack(price)})
			var count := game.state.parts.filter(func(p: Dictionary) -> bool: return p.id == data.id).size()
			if count > 0:
				card.count = count
			result.append({"key": data.id, "item": item, "price": price, "card": card})
	return result


func _show_entry(entry: Dictionary) -> void:
	var game := session()
	var tab := _tab_id()
	var enough: bool = game.state.ryo >= entry.price
	if kind == "boutique":
		var look := game.state.look.duplicate()
		look[entry.item.slot] = entry.item.value
		stage.show_human(look)
		stage_note.text = game.state.trainer.name
		if entry.owned:
			var on: bool = game.state.look.get(entry.item.slot, "") == entry.item.value
			detail.show_clothes(entry.item, game.state.look, true, "" if on else "Wear it", "You're wearing it." if on else "")
		else:
			var high: bool = game.state.trainer.level >= entry.item.level
			detail.show_clothes(entry.item, game.state.look, false, "Buy", _cost_text(entry.price, enough) if high else "Level up to take it home.", enough and high)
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
			detail.show_kokoro(game, entry.item, "Buy", _cost_text(entry.price, enough), enough)
	else:
		preview_karakuri(entry.item.id)
		stage_note.text = UiTheme.t("How it would look")
		detail.show_part(game, entry.item, game.state.equipped_part(tab), "Buy", _cost_text(entry.price, enough), enough)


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


## Buys a part, kokoro or garment by catalogue id, according to the open shop.
func buy(id: String) -> bool:
	var game := session()
	var done := false
	if kind == "boutique":
		done = game.buy_clothes(id)
	elif game.catalog.kokoros.has(id):
		done = game.buy_kokoro(id)
	else:
		done = game.buy_part(id)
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
	if kind == "boutique" and game.state.trainer.level < game.catalog.clothes[id].level:
		return UiTheme.t("That's for level %d artisans.") % game.catalog.clothes[id].level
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
