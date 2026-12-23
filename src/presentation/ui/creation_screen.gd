class_name CreationScreen
extends UiScreen
## Name and look, kokoro, and first karakuri, in three steps.

signal finished(player_name: String, look: Dictionary, kokoro_id: String, starter: String)

const NAMES := ["Haru", "Nilo", "Mika", "Teo", "Suri", "Kiri", "Lumi", "Bruno", "Nao", "Iru", "Emi", "Tomo", "Vera", "Rui", "Yuna", "Dante"]
const STARTER_NOTES := {"tsubame": "Liviano y filoso. Llega antes, corta primero y casi nunca está donde apuntás.",
	"kamado": "Puro blindaje y puños. Tarda en arrancar, pero no lo mueve nadie.",
	"hanabi": "Artillería de bengalas. Pelea de lejos y con mucho ruido."}
const PALETTES := {"skin": ["f7d7bb", "f0c8a0", "e8b48c", "c98d62", "9a6444", "6b432e"],
	"hair_color": ["2b2430", "3b2a24", "7a4a2c", "c9984a", "b8452f", "34508c", "8f9bb0"],
	"bottom_color": ["34405c", "5a4636", "2f6a66", "7a3b3b", "c9b48c"],
	"shoes_color": ["3a3a48", "f6ead2", "e2543b", "2f9fa8", "6fae58"]}
const HAIR := {"corto": "Corto", "melena": "Melena", "coleta": "Coleta", "rodete": "Rodete", "puntas": "Puntas", "rapado": "Rapado"}

var step := 0
var look := {"skin": "f0c8a0", "hair": "corto", "hair_color": "3b2a24", "top": "campera", "top_color": "e2543b",
	"bottom_color": "34405c", "shoes_color": "f6ead2", "hat": "ninguno", "accessory": "ninguno"}
var kokoro_id := "brasa"
var starter := "tsubame"
var name_edit: LineEdit
var _draft: GameSession ## throwaway session, only to describe parts
var _steps: UiTabs
var _stage: UiStage
var _content: BoxContainer
var _detail: UiDetail
var _next: UiButton
var _back: UiButton
var _choices: Array[UiCard] = []


func session() -> GameSession:
	return _draft


func _build() -> void:
	_draft = GameSession.start_new(Game.catalog, "", look, kokoro_id, starter)
	set_title("Una página en blanco", "", false)
	_steps = UiTabs.make([["top", "Quién sos"], ["kokoro", "Su corazón"], ["key", "Tu karakuri"]])
	_steps.select(step)
	_steps.changed.connect(go_to)
	body.get_parent().add_child(_steps)
	body.get_parent().move_child(_steps, body.get_index())
	_stage = UiStage.make(460)
	_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage.size_flags_stretch_ratio = 0.8
	body.add_child(_stage)
	show_backdrop(_stage)
	var right := UiTheme.box(true, 14)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 1.5
	body.add_child(right)
	_content = UiTheme.box(false, 24)
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_content)
	var row := UiTheme.box(false, 18)
	row.alignment = BoxContainer.ALIGNMENT_END
	right.add_child(row)
	_back = UiButton.make("Atrás", _cancel)
	_back.sound = ""
	row.add_child(_back)
	_next = UiButton.make("Siguiente", _advance, true)
	_next.custom_minimum_size.x = 260
	row.add_child(_next)
	if is_instance_valid(name_edit) and name_edit.get_parent() == null:
		name_edit.free()
	name_edit = LineEdit.new()
	name_edit.max_length = 14
	name_edit.placeholder_text = UiTheme.t("Escribí tu nombre")
	name_edit.custom_minimum_size.y = 58
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.text_submitted.connect(func(_text: String) -> void: name_edit.find_next_valid_focus().grab_focus())
	_show_step()


func _snapshot() -> Dictionary:
	return {"name": name_edit.text}


func _restore(state: Dictionary) -> void:
	name_edit.text = state.name


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(name_edit) and name_edit.get_parent() == null:
		name_edit.free()


func go_to(index: int) -> void:
	if index == step:
		return
	step = index
	_steps.select(index)
	_show_step()
	focus_first()


func _advance() -> void:
	if step < 2:
		go_to(step + 1)
	else:
		finish()


func finish() -> void:
	finished.emit(GameSession.clean_name(name_edit.text), look.duplicate(), kokoro_id, starter)


func _cancel() -> void:
	if step > 0:
		UiFx.play("cancel")
		go_to(step - 1)
	else:
		close()


func _on_tab(direction: int) -> void:
	go_to(clampi(step + direction, 0, 2))


func _show_step() -> void:
	if name_edit.get_parent():
		name_edit.get_parent().remove_child(name_edit)
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()
	_choices.clear()
	_subtitle.text = UiTheme.t(["¿Cómo te dicen en el barrio?", "El kokoro le da carácter. Vas a convivir con él: elegí bien.", "Los tres esperan en el banco de Hisa. Uno se va con vos."][step])
	_next.text = UiTheme.t("Darle cuerda" if step == 2 else "Siguiente")
	_back.text = UiTheme.t("Volver" if step == 0 else "Atrás")
	set_hints([["ui_accept", "Elegir"], ["ui_cancel", _back.text]])
	if step == 0:
		_person_step()
	else:
		_choice_step()


func _person_step() -> void:
	var sheet := UiTheme.panel({"pad": Vector2(30, 24)})
	sheet.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(sheet)
	var column := UiTheme.box(true, 11)
	sheet.add_child(column)
	var row := UiTheme.box(false, 14)
	row.add_child(name_edit)
	row.add_child(UiButton.make("Nombre al azar", random_name))
	column.add_child(row)
	column.add_child(_picker("skin", "Piel", _swatches("skin")))
	column.add_child(_picker("hair", "Peinado", HAIR.keys().map(func(id: String) -> Dictionary: return {"value": id, "label": HAIR[id]})))
	column.add_child(_picker("hair_color", "Color de pelo", _swatches("hair_color")))
	column.add_child(_picker("bottom_color", "Pantalón", _swatches("bottom_color")))
	column.add_child(_picker("shoes_color", "Zapatillas", _swatches("shoes_color")))
	# Only garments every new player owns; the rest wait in the boutique.
	var free := Game.catalog.clothes.values().filter(func(c: Dictionary) -> bool: return c.slot == "accessory" and c.price == 0)
	column.add_child(_picker("accessory", "Accesorio", free.map(func(c: Dictionary) -> Dictionary: return {"value": c.value, "label": c.name})))
	column.add_child(UiTheme.paragraph("En la boutique del centro hay más ropa. Hoy salís con la campera de siempre.", 19, UiTheme.SOFT))
	_stage.show_human(look)


func _swatches(key: String) -> Array:
	return PALETTES[key].map(func(hex: String) -> Dictionary: return {"value": hex, "swatch": Color(hex)})


func _picker(key: String, caption: String, choices: Array) -> UiCycler:
	return UiCycler.make(caption, choices, look[key], func(value: Variant) -> void:
		look[key] = value
		_stage.show_human(look))


func random_name() -> void:
	var options := NAMES.filter(func(n: String) -> bool: return n != name_edit.text)
	name_edit.text = options.pick_random()


func _choice_step() -> void:
	var column := UiTheme.box(true, 14)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(column)
	for id in Catalog.STARTER_KOKOROS if step == 1 else Catalog.STARTERS:
		var data := {}
		if step == 1:
			var kokoro: Dictionary = Game.catalog.kokoros[id]
			data = {"icon": "kokoro", "kokoro": id, "tint": Color(kokoro.color), "title": kokoro.name, "note": kokoro.temper, "tag": "Elegido" if id == kokoro_id else ""}
		else:
			var torso: Dictionary = Game.catalog.parts[id + "_torso"]
			data = {"icon": torso.element, "robot": id, "tint": UiTheme.ELEMENTS[torso.element], "title": torso.family_name,
				"note": UiTheme.ELEMENT_NAMES[torso.element], "tag": "Elegido" if id == starter else ""}
		var card := UiCard.create(id, data, choose.bind(id))
		card.custom_minimum_size.y = 104
		card.focus_entered.connect(_describe.bind(id))
		column.add_child(card)
		_choices.append(card)
	_detail = UiDetail.make(450)
	_content.add_child(_detail)
	_describe(kokoro_id if step == 1 else starter)


func _describe(id: String) -> void:
	if step == 1:
		_detail.show_kokoro(_draft, {"id": id, "level": 1, "xp": 0})
	else:
		_detail.show_starter(_draft, id, STARTER_NOTES[id])
	var families := {}
	for slot in Catalog.SLOTS:
		families[slot] = id if step == 2 else starter
	_stage.show_karakuri(families, Color(Game.catalog.kokoros[id if step == 1 else kokoro_id].color))


## Picks the kokoro or karakuri of the current step and leaves the focus on the next button.
func choose(id: String) -> void:
	if step == 1:
		kokoro_id = id
	else:
		starter = id
	UiFx.play("equip")
	_show_step()
	_stage.react("wind")
	if is_inside_tree():
		_next.grab_focus()


func _first_focus() -> Control:
	if step == 0:
		return name_edit
	var picked := kokoro_id if step == 1 else starter
	for card in _choices:
		if card.key == picked:
			return card
	return _next
