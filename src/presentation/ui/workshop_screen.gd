class_name WorkshopScreen
extends UiBrowse
## Swap parts, kokoro and gadget, tune the parts in use, compare them and check their levels. The workshop key opens the technical sheet.

var blueprint: UiBlueprint


func _tab_list() -> Array:
	var result := Catalog.SLOTS.map(func(slot: String) -> Array: return [slot, UiTheme.SLOT_NAMES[slot]])
	result.append_array([["kokoro", "Kokoro"], ["gadget", "Gadgets"]])
	return result


func _build() -> void:
	super()
	set_title("Workbench", "Every part counts. Even the broken ones.")
	set_hints([["ui_accept", "Equip"], ["workshop", "Technical sheet", open_blueprint], ["ui_cancel", "Back"]])


func refresh() -> void:
	super()
	var game := session()
	var armor := 0
	for slot in Catalog.SLOTS:
		armor += game.part_max_hp(game.state.equipped_part(slot))
	var legs: Dictionary = game.catalog.parts[game.state.equipped_part("legs").id]
	stage_note.text = UiTheme.t("Armor %d   ·   Speed %d   ·   %s kokoro") % [armor, legs.speed, UiTheme.t(game.catalog.kokoros[game.state.kokoro().id].name)]


func _open_slot() -> String:
	return "" if tabs.current >= Catalog.SLOTS.size() else Catalog.SLOTS[tabs.current]


func _on_kokoros() -> bool:
	return tabs.current == Catalog.SLOTS.size()


func _on_gadgets() -> bool:
	return tabs.current > Catalog.SLOTS.size()


func _preferred_key() -> Variant:
	if _on_gadgets():
		return session().state.gadget
	return session().state.kokoro_uid if _on_kokoros() else session().state.equipped[Catalog.SLOTS[tabs.current]]


func _empty_text() -> String:
	return "You have no gadgets yet. Every parts shop sells its own, and some stories end with one." if _on_gadgets() else super()


func _items() -> Array:
	var game := session()
	var result := []
	if _on_gadgets():
		for id: String in game.state.gadgets:
			var data: Dictionary = game.catalog.gadgets[id]
			result.append({"key": id, "item": data, "card": {"icon": id, "tile": true, "tint": UiDetail.gadget_tint(data), "title": data.name,
				"note": UiDetail.mods_text(data.mods), "tag": "In use" if id == game.state.gadget else ""}})
		return result
	if _on_kokoros():
		for item in game.state.kokoros:
			var data: Dictionary = game.catalog.kokoros[item.id]
			result.append({"key": item.uid, "item": item, "card": {"icon": "kokoro", "kokoro": item.id, "tile": true, "tint": Color(data.color), "title": data.name,
				"note": data.temper, "level": item.level, "tag": "In use" if item.uid == game.state.kokoro_uid else ""}})
		return result
	var slot := Catalog.SLOTS[tabs.current]
	for item in game.state.parts:
		if game.catalog.parts[item.id].slot == slot:
			var card := part_card(item)
			card.deltas = deltas_for(item)
			card.tag = "In use" if game.state.equipped[slot] == item.uid else ""
			result.append({"key": item.uid, "item": item, "card": card})
	return result


func _show_entry(entry: Dictionary) -> void:
	var game := session()
	if _on_kokoros():
		var used: bool = entry.key == game.state.kokoro_uid
		preview_karakuri("", entry.item.id)
		detail.show_kokoro(game, entry.item, "" if used else "Give it this heart", "It beats in your karakuri." if used else "")
		return
	if _on_gadgets():
		var carried: bool = entry.key == game.state.gadget
		preview_karakuri()
		detail.show_gadget(entry.item, game.catalog.gadgets.get(game.state.gadget, {}), "Take it off" if carried else "Carry it", "Your karakuri carries it." if carried else "")
		return
	var current := game.state.equipped_part(Catalog.SLOTS[tabs.current])
	var in_use: bool = current.uid == entry.key
	preview_karakuri(entry.item.id if not in_use else "")
	if in_use:
		var ready: bool = entry.item.level < game.tune_limit()
		var able: bool = ready and game.state.ryo >= game.tune_cost(entry.item)
		detail.show_part(game, entry.item, {}, "Tune it up" if ready else "", _tune_text(entry.item), able or not ready)
	else:
		detail.show_part(game, entry.item, current, "Equip")


func _tune_text(item: Dictionary) -> String:
	var game := session()
	if item.level >= Progression.CAPS.part:
		return "It can't be tuned any further."
	if item.level >= game.tune_limit():
		return UiTheme.t("Tuned as far as you know how. At artisan level %d you'll manage one more.") % (item.level * 2)
	var cost := game.tune_cost(item)
	var text := UiTheme.t("Tune it to level %d: %s ryo.") % [item.level + 1, UiTheme.money(cost)]
	return text if game.state.ryo >= cost else text + " " + UiTheme.t("You're %s short.") % UiTheme.money(cost - game.state.ryo)


func _activate(entry: Dictionary) -> void:
	if _on_gadgets():
		carry(entry.key)
	elif not _on_kokoros() and entry.key in session().state.equipped.values() and entry.item.level < session().tune_limit():
		if session().state.ryo < session().tune_cost(entry.item):
			UiFx.play("cancel")
			say("You can't afford it. Win a street duel and come back.")
			return
		confirm(UiTheme.t("Tune %s to level %d for %s ryo?") % [UiTheme.t(session().catalog.parts[entry.item.id].name), entry.item.level + 1, UiTheme.money(session().tune_cost(entry.item))],
			"Tune it up", tune.bind(entry.key))
	else:
		equip(entry.key)


## Raises a part one level for ryo.
func tune(uid: int) -> bool:
	if not session().tune_part(uid):
		return false
	UiFx.play("buy")
	changed()
	say("Finer than before. You can hear the difference.", true)
	stage.react("wind")
	return true


## Hangs a gadget on the karakuri, or takes it off if it was already there.
func carry(id: String) -> bool:
	var off := id == session().state.gadget
	if not session().carry("" if off else id):
		return false
	UiFx.play("equip")
	changed()
	say("Back in the drawer." if off else "Done. A perfect fit.", true)
	if not off:
		stage.react("wind")
	return true


## Equips the part or kokoro with this uid.
func equip(uid: int) -> bool:
	var game := session()
	var is_kokoro := game.state.kokoros.any(func(k: Dictionary) -> bool: return k.uid == uid)
	if uid == game.state.kokoro_uid or uid in game.state.equipped.values():
		say("That's already equipped.", true)
		return false
	if not (game.equip_kokoro(uid) if is_kokoro else game.equip(uid)):
		return false
	UiFx.play("equip")
	changed()
	say("Done. A perfect fit.", true)
	UiFx.stamp(stage, "In use")
	stage.react("wind")
	return true


# --- Technical sheet ---

func open_blueprint() -> void:
	if blueprint or _confirm:
		return
	UiFx.play("accept")
	var before := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	_page.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	_page.visible = false
	blueprint = UiBlueprint.make(session())
	add_child(blueprint)
	blueprint.focus_part(_open_slot() if _open_slot() else "torso")
	blueprint.closed.connect(func() -> void:
		blueprint.queue_free()
		blueprint = null
		_page.visible = true
		_page.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED
		if is_instance_valid(before) and before.is_inside_tree():
			before.grab_focus())


func _unhandled_input(event: InputEvent) -> void:
	if blueprint or not is_visible_in_tree():
		return
	if event.is_action_pressed("workshop") and not _confirm:
		get_viewport().set_input_as_handled()
		open_blueprint()
		return
	super(event)
