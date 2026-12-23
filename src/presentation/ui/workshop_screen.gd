class_name WorkshopScreen
extends UiBrowse
## Swap parts and kokoro, compare them and check their levels. The workshop key opens the technical sheet.

var blueprint: UiBlueprint


func _tab_list() -> Array:
	var result := Catalog.SLOTS.map(func(slot: String) -> Array: return [slot, UiTheme.SLOT_NAMES[slot]])
	result.append(["kokoro", "Kokoro"])
	return result


func _build() -> void:
	super()
	set_title("Mesa de trabajo", "Cada pieza cuenta. Las rotas, también.")
	set_hints([["ui_accept", "Colocar"], ["workshop", "Ficha técnica", open_blueprint], ["ui_cancel", "Volver"]])


func refresh() -> void:
	super()
	var game := session()
	var armor := 0
	for slot in Catalog.SLOTS:
		armor += game.part_max_hp(game.state.equipped_part(slot))
	var legs: Dictionary = game.catalog.parts[game.state.equipped_part("legs").id]
	stage_note.text = UiTheme.t("Armadura %d   ·   Velocidad %d   ·   Kokoro %s") % [armor, legs.speed, UiTheme.t(game.catalog.kokoros[game.state.kokoro().id].name)]


func _open_slot() -> String:
	return "" if _on_kokoros() else Catalog.SLOTS[tabs.current]


func _on_kokoros() -> bool:
	return tabs.current == Catalog.SLOTS.size()


func _preferred_key() -> Variant:
	return session().state.kokoro_uid if _on_kokoros() else session().state.equipped[Catalog.SLOTS[tabs.current]]


func _items() -> Array:
	var game := session()
	var result := []
	if _on_kokoros():
		for item in game.state.kokoros:
			var data: Dictionary = game.catalog.kokoros[item.id]
			result.append({"key": item.uid, "item": item, "card": {"icon": "kokoro", "kokoro": item.id, "tile": true, "tint": Color(data.color), "title": data.name,
				"note": data.temper, "level": item.level, "tag": "En uso" if item.uid == game.state.kokoro_uid else ""}})
		return result
	var slot := Catalog.SLOTS[tabs.current]
	for item in game.state.parts:
		if game.catalog.parts[item.id].slot == slot:
			var card := part_card(item)
			card.deltas = deltas_for(item)
			card.tag = "En uso" if game.state.equipped[slot] == item.uid else ""
			result.append({"key": item.uid, "item": item, "card": card})
	return result


func _show_entry(entry: Dictionary) -> void:
	var game := session()
	if _on_kokoros():
		var used: bool = entry.key == game.state.kokoro_uid
		preview_karakuri("", entry.item.id)
		detail.show_kokoro(game, entry.item, "" if used else "Darle este corazón", "Late en tu karakuri." if used else "")
		return
	var current := game.state.equipped_part(Catalog.SLOTS[tabs.current])
	var in_use: bool = current.uid == entry.key
	preview_karakuri(entry.item.id if not in_use else "")
	detail.show_part(game, entry.item, {} if in_use else current, "" if in_use else "Colocar", "Está puesta." if in_use else "")


func _activate(entry: Dictionary) -> void:
	equip(entry.key)


## Equips the part or kokoro with this uid.
func equip(uid: int) -> bool:
	var game := session()
	var is_kokoro := game.state.kokoros.any(func(k: Dictionary) -> bool: return k.uid == uid)
	if uid == game.state.kokoro_uid or uid in game.state.equipped.values():
		say("Eso ya está puesto.", true)
		return false
	if not (game.equip_kokoro(uid) if is_kokoro else game.equip(uid)):
		return false
	UiFx.play("equip")
	changed()
	say("Listo. Encaja perfecto.", true)
	UiFx.stamp(stage, "En uso")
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
