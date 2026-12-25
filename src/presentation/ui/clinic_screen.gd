class_name ClinicScreen
extends UiBrowse
## Repairs, one part at a time or all at once.

var place := "" ## the shop it is opened at, when that is a branch with a name of its own
var _all: UiButton


func _tab_list() -> Array:
	return [["torso", "Equipped parts"], ["gear", "Spares"]]


func _build() -> void:
	super()
	set_title(Cast.SHOPS.get(place, "Winding Clinic"), Cast.MOTTOS.get(place, "Doctor Mori: \"Breathe. They're the ones I'm fixing.\""))
	set_hints([["ui_accept", "Repair"], ["ui_cancel", "Exit"]])
	_all = UiButton.make("", repair_all, true)
	_all.sound = ""
	stage_note.get_parent().add_child(_all)


func refresh() -> void:
	super()
	var cost := session().repair_all_cost()
	_all.disabled = cost == 0
	_all.focus_mode = Control.FOCUS_NONE if cost == 0 else Control.FOCUS_ALL
	_all.text = UiTheme.t("All in good shape") if cost == 0 else UiTheme.t("Repair all · %s ryo") % UiTheme.money(cost)
	stage_note.text = UiTheme.t("Nothing needs repair" if cost == 0 else ("Hisa patches up to half for free" if cost > session().state.ryo else "Covers all five equipped parts"))


func _first_focus() -> Control:
	return _all if _all and not _all.disabled else super()


func _empty_text() -> String:
	return "You have no spare parts stored."


func _items() -> Array:
	var game := session()
	var worn := tabs.current == 0
	var pool := Catalog.SLOTS.map(func(slot: String) -> Dictionary: return game.state.equipped_part(slot)) if worn \
		else game.state.parts.filter(func(p: Dictionary) -> bool: return p.uid not in game.state.equipped.values())
	var result := []
	for item in pool:
		var card := part_card(item)
		var cost := game.repair_cost(item)
		card.health = clampf(1.0 - float(item.damage) / game.part_max_hp(item), 0.0, 1.0)
		card.erase("level")
		if cost > 0:
			card.merge({"price": cost, "affordable": game.state.ryo >= cost, "lack": UiTheme.t("%s short") % UiTheme.money(cost - game.state.ryo)})
		else:
			card.tag = "Intact"
			card.tag_color = UiTheme.GOOD
		if card.health <= 0.0:
			card.note = "Broken"
		result.append({"key": item.uid, "item": item, "cost": cost, "card": card})
	return result


func _show_entry(entry: Dictionary) -> void:
	preview_karakuri(entry.item.id if tabs.current == 1 else "")
	var enough: bool = session().state.ryo >= entry.cost
	if entry.cost == 0:
		detail.show_part(session(), entry.item, {}, "", "It's as good as new.")
	else:
		detail.show_part(session(), entry.item, {}, "Repair", UiTheme.t("Fixing it costs %s ryo.") % UiTheme.money(entry.cost) if enough \
			else "You can't afford it. Grandma Hisa patches it up to half for free.", enough)


func _activate(entry: Dictionary) -> void:
	repair(entry.key)


func repair(uid: int) -> bool:
	return _after(session().repair(uid), session().state.part(uid).damage == 0)


func repair_all() -> bool:
	return _after(session().repair_all(), session().repair_all_cost() == 0)


func _after(done: bool, healthy: bool) -> bool:
	if not done:
		UiFx.play("cancel")
		say("No need: it's in good shape." if healthy else "You can't afford it. Hisa will lend a hand for free at the workshop.", healthy)
		return false
	UiFx.play("repair")
	var on_all := _all.is_inside_tree() and _all.has_focus()
	changed()
	if on_all and _all.disabled:
		focus_first()
	say("Good as new. Or almost, which is nicer.", true)
	UiFx.stamp(stage, "Repaired")
	stage.react("victory")
	return true
