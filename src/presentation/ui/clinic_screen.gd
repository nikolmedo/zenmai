class_name ClinicScreen
extends UiBrowse
## Repairs, one part at a time or all at once.

var _all: UiButton


func _tab_list() -> Array:
	return [["torso", "Piezas puestas"], ["gear", "Repuestos"]]


func _build() -> void:
	super()
	set_title("Clínica de Cuerda", "Doctora Mori: «Respirá. Los que reparo son ellos».")
	set_hints([["ui_accept", "Reparar"], ["ui_cancel", "Salir"]])
	_all = UiButton.make("", repair_all, true)
	_all.sound = ""
	stage_note.get_parent().add_child(_all)


func refresh() -> void:
	super()
	var cost := session().repair_all_cost()
	_all.disabled = cost == 0
	_all.focus_mode = Control.FOCUS_NONE if cost == 0 else Control.FOCUS_ALL
	_all.text = UiTheme.t("Todo en condiciones") if cost == 0 else UiTheme.t("Reparar todo · %s ryo") % UiTheme.money(cost)
	stage_note.text = UiTheme.t("No hace falta reparar nada" if cost == 0 else ("Hisa remienda gratis hasta la mitad" if cost > session().state.ryo else "Incluye las cinco piezas puestas"))


func _first_focus() -> Control:
	return _all if _all and not _all.disabled else super()


func _empty_text() -> String:
	return "No tenés repuestos guardados."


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
			card.merge({"price": cost, "affordable": game.state.ryo >= cost, "lack": UiTheme.t("Te faltan %s") % UiTheme.money(cost - game.state.ryo)})
		else:
			card.tag = "Sana"
			card.tag_color = UiTheme.GOOD
		if card.health <= 0.0:
			card.note = "Rota"
		result.append({"key": item.uid, "item": item, "cost": cost, "card": card})
	return result


func _show_entry(entry: Dictionary) -> void:
	preview_karakuri(entry.item.id if tabs.current == 1 else "")
	var enough: bool = session().state.ryo >= entry.cost
	if entry.cost == 0:
		detail.show_part(session(), entry.item, {}, "", "Está como nueva.")
	else:
		detail.show_part(session(), entry.item, {}, "Reparar", UiTheme.t("Arreglarla cuesta %s ryo.") % UiTheme.money(entry.cost) if enough \
			else "No te alcanza. La abuela Hisa la remienda gratis hasta la mitad.", enough)


func _activate(entry: Dictionary) -> void:
	repair(entry.key)


func repair(uid: int) -> bool:
	return _after(session().repair(uid), session().state.part(uid).damage == 0)


func repair_all() -> bool:
	return _after(session().repair_all(), session().repair_all_cost() == 0)


func _after(done: bool, healthy: bool) -> bool:
	if not done:
		UiFx.play("cancel")
		say("No hace falta: está sana." if healthy else "No te alcanza. Hisa te da una mano gratis en el taller.", healthy)
		return false
	UiFx.play("repair")
	var on_all := _all.is_inside_tree() and _all.has_focus()
	changed()
	if on_all and _all.disabled:
		focus_first()
	say("Como nueva. O casi, que es más lindo.", true)
	UiFx.stamp(stage, "Reparado")
	stage.react("victory")
	return true
