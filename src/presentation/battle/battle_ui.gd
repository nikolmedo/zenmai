class_name BattleUi
extends CanvasLayer
## Command flow and read-outs of a duel. It never changes the battle: `choose` returns what the player wants.

signal looked(target: Battler, slot: String) ## the player is considering this target (null: none)
signal _picked(value: Variant)

const BACK := "__back"
const EDGE := 22.0
const CHANGES := {"target": "Its target is down: on to the next", "part": "That part is gone: aims at another", "action": "Can't do what was ordered: improvises"}

var overlay := BattleOverlay.new()
var choosing := false
var compact_ribbon := false ## set before entering the tree, where an arena screen needs the centre
var _root := Control.new()
var _ribbon := TurnRibbon.new()
var _cards := {} ## fighter id -> StatusCard
var _sheet: Control
var _banner: Control
var _plan: PanelContainer ## orders the player's team has given for this round
var _plan_rows: BoxContainer
var _extra := false
var _spring := 0 ## winding the order being given can count on
var _hint: HBoxContainer


func _init() -> void:
	layer = 1
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiTheme.theme()
	add_child(_root)
	_root.add_child(overlay)
	_root.add_child(_ribbon)


func setup(battlers: Array[Battler], view: Camera3D) -> void:
	overlay.view = view
	_ribbon.fit(compact_ribbon)
	if compact_ribbon:
		_ribbon.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_KEEP_SIZE)
		_ribbon.position = Vector2(EDGE, EDGE - 4.0)
	else:
		_ribbon.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_KEEP_SIZE)
		_ribbon.position.y = EDGE - 4.0 # its line lands level with the first card
	for team in 2:
		var mine := battlers.filter(func(b: Battler) -> bool: return b.fighter.team == team)
		for i in mine.size():
			var card := StatusCard.make(mine[i])
			_root.add_child(card)
			_cards[mine[i].fighter.id] = card
			_ribbon.portraits[mine[i].fighter.id] = card.portrait
			card.portrait.draw.connect(_ribbon.queue_redraw) # it develops after the first draw
			# Rivals stack under the top right corner; the player's team lines up along the bottom, below the robots.
			card.set_anchors_preset(Control.PRESET_TOP_RIGHT if team == 1 else Control.PRESET_BOTTOM_RIGHT)
			var place := Vector2(0, EDGE + i * (StatusCard.SIZE.y + 6.0)) if team == 1 \
				else Vector2((mine.size() - 1 - i) * -(StatusCard.SIZE.x + 6.0), -EDGE - StatusCard.SIZE.y - 40.0)
			card.offset_left = place.x - EDGE - StatusCard.SIZE.x
			card.offset_right = place.x - EDGE
			card.offset_top = place.y
			card.offset_bottom = place.y + StatusCard.SIZE.y
	_hint = UiTheme.box(false, 8)
	_root.add_child(_hint)
	set_fast(false)
	show_hud(false)


func show_hud(on: bool) -> void:
	_ribbon.visible = on
	_hint.visible = on
	for id: int in _cards:
		_cards[id].visible = on


func set_fast(on: bool) -> void:
	for child in _hint.get_children():
		_hint.remove_child(child)
		child.queue_free()
	var plate := UiTheme.chip({"pad": Vector2(10, 2), "notch": 6.0})
	var row := UiTheme.box(false, 8)
	row.add_child(UiGlyph.make("tab_right"))
	row.add_child(UiTheme.label(I18n.text("Fast pace" if on else "Normal pace"), 15, UiTheme.AMBER if on else UiTheme.TEXT, "bold"))
	plate.add_child(row)
	_hint.add_child(plate)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, int(EDGE))


func show_order(order: Array[Fighter]) -> void:
	_ribbon.show_order(order)


func refresh(battler: Battler, hurt := false) -> void:
	_cards[battler.fighter.id].refresh(hurt)


# --- Banners ---

## Who does what to whom. `changes` tells why it is not what was ordered, see Battle.adapt.
func announce(who: Fighter, action: Dictionary, target: Fighter = null, slot := "torso", changes: Array = []) -> void:
	var plate := UiTheme.chip({"pad": Vector2(20, 7), "notch": 10.0})
	var row := UiTheme.box(false, 14)
	plate.add_child(row)
	var mark := Control.new()
	mark.custom_minimum_size = Vector2(44, 44)
	mark.draw.connect(func() -> void: BattleInk.element(mark, Vector2(22, 22), 21, action.get("element", "")))
	row.add_child(mark)
	var words := UiTheme.box(true, -4)
	words.add_child(UiTheme.label(I18n.text(who.label), 16, BattleInk.TEAM[who.team], "bold"))
	words.add_child(UiTheme.label(I18n.text(action.name), 27, UiTheme.TEXT, "heading"))
	row.add_child(words)
	if target:
		var way := Control.new()
		way.custom_minimum_size = Vector2(30, 44)
		way.draw.connect(func() -> void: way.draw_colored_polygon(PackedVector2Array([Vector2(4, 12), Vector2(26, 22), Vector2(4, 32)]), BattleInk.TEAM[who.team]))
		row.add_child(way)
		var aim := UiTheme.box(true, -4)
		aim.add_child(UiTheme.label(I18n.text(target.label), 16, BattleInk.TEAM[target.team], "bold"))
		aim.add_child(UiTheme.label(I18n.text(UiTheme.SLOT_NAMES[slot]) if aims_at_part(action) else I18n.text("Whole robot"), 27, UiTheme.TEXT, "heading"))
		row.add_child(aim)
	for change: String in changes:
		words.add_child(UiTheme.label(I18n.text(CHANGES[change]), 16, UiTheme.AMBER, "bold"))
	# The command menu is closed by now, and the centre belongs to the team cards.
	_show_banner(plate, Control.PRESET_BOTTOM_LEFT, int(EDGE))


# --- Rounds ---

func open_round(turns: Array[Dictionary]) -> void:
	close_round()
	_ribbon.whole = true
	var line: Array[Fighter] = []
	for turn in turns:
		line.append(turn.actor)
	show_order(line)
	_plan = UiTheme.panel({"pad": Vector2(16, 10), "fill": Color(UiTheme.GLASS, 0.88)})
	_plan_rows = UiTheme.box(true, 4)
	_plan.add_child(_plan_rows)
	_plan_rows.add_child(UiTheme.label(I18n.text("Your team this round"), 17, UiTheme.TEXT, "heading"))
	_plan_rows.add_child(UiTheme.rule())
	_root.add_child(_plan)
	_plan.position = Vector2(EDGE, EDGE)
	_plan.visible = false


## Adds an order of the player's team to the plan.
func note_order(turn: Dictionary, battle: Battle) -> void:
	var action: Dictionary = battle.actions(turn.actor).filter(func(a: Dictionary) -> bool: return a.id == turn.action)[0]
	var row := UiTheme.box(false, 9)
	var face := Control.new()
	face.custom_minimum_size = Vector2(38, 38)
	var portrait := (_cards[turn.actor.id] as StatusCard).portrait
	face.draw.connect(func() -> void:
		face.draw_rect(Rect2(0, 0, 38, 38), Color(UiTheme.FAMILIES.get(turn.actor.families.torso, UiTheme.CYAN), 0.45))
		portrait.paint(face, Rect2(1, 1, 36, 36)))
	row.add_child(face)
	var words := UiTheme.box(true, -5)
	words.add_child(UiTheme.label("%s · %s" % [BattleInk.short_name(turn.actor.label, 110, 15), I18n.text(action.name)], 15, UiTheme.TEXT, "bold"))
	var goal := _describe(action) if turn.target == null else I18n.text(turn.target.label)
	if turn.target and aims_at_part(action):
		goal += " · " + I18n.text(UiTheme.SLOT_NAMES[turn.slot])
	var aim := UiTheme.label(goal, 14, BattleInk.TEAM[1] if turn.target else UiTheme.SOFT)
	aim.custom_minimum_size.x = 292
	aim.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(aim)
	row.add_child(words)
	_plan_rows.add_child(row)
	_plan.visible = true


func close_round() -> void:
	if _plan:
		_plan.queue_free()
		_plan = null


## Marks and kokoro drains take the whole robot; everything else that needs a target strikes one part of it.
static func aims_at_part(action: Dictionary) -> bool:
	return action.kind in ["attack", "strike"] or (action.kind == "drain" and action.has("slot"))


func _show_banner(node: Control, preset: Control.LayoutPreset, margin := 34) -> void:
	drop_banner()
	_banner = node
	_root.add_child(node)
	node.grow_horizontal = Control.GROW_DIRECTION_END if preset == Control.PRESET_BOTTOM_LEFT else Control.GROW_DIRECTION_BOTH
	node.grow_vertical = Control.GROW_DIRECTION_BEGIN
	node.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, margin)
	node.modulate.a = 0.0
	node.create_tween().tween_property(node, "modulate:a", 1.0, 0.12)


func drop_banner() -> void:
	if _banner:
		_banner.queue_free()
		_banner = null


## Rival's card with the line they say before the duel, and the challenge they propose if there is one.
func introduce(rival: Dictionary, challenge := {}, greeting := "") -> void:
	var plate := UiTheme.panel({"pad": Vector2(38, 24)})
	var column := UiTheme.box(true, 6)
	plate.add_child(column)
	var row := UiTheme.box(false, 16)
	row.add_child(UiTheme.label(I18n.text(rival.name), 38, UiTheme.TEXT, "heading"))
	var role := UiTheme.label(I18n.text(rival.title), 20, UiTheme.CYAN, "bold")
	role.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(role)
	column.add_child(row)
	column.add_child(UiTheme.rule())
	var line := UiTheme.paragraph("«%s»" % I18n.text(greeting if greeting != "" else rival.intro), 25)
	line.custom_minimum_size = Vector2(780, 72)
	column.add_child(line)
	if not challenge.is_empty():
		var dare := UiTheme.box(false, 10)
		dare.add_child(UiIcon.make("flag", 24, UiTheme.AMBER))
		dare.add_child(UiTheme.label(I18n.text("Challenge: %s") % challenge_text(challenge), 20, UiTheme.AMBER, "bold"))
		column.add_child(dare)
	_show_banner(plate, Control.PRESET_CENTER_BOTTOM, 60)


## Big plate that lands on the scene.
func stamp(words: String, tone := UiTheme.AMBER) -> void:
	var seal := Control.new()
	var font := UiTheme.heading_font()
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 84).x + 90.0
	seal.custom_minimum_size = Vector2(wide, 150)
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal.draw.connect(func() -> void:
		var box := Rect2(0, 0, wide, 150)
		seal.draw_colored_polygon(UiNotch.outline(box, 14.0), Color(UiTheme.DEEP, 0.88))
		for line: Array in [[0.0, 4.0], [-10.0, 1.5]]:
			var edge := UiNotch.outline(box.grow(line[0]), 14.0)
			edge.append(edge[0])
			seal.draw_polyline(edge, tone, line[1], true)
		BattleInk.text(seal, box.get_center(), words, 84, tone, HORIZONTAL_ALIGNMENT_CENTER, font))
	_show_banner(seal, Control.PRESET_CENTER_BOTTOM, 90)
	seal.pivot_offset = Vector2(wide * 0.5, 75)
	seal.scale = Vector2.ONE * 1.7
	seal.create_tween().tween_property(seal, "scale", Vector2.ONE, 0.16).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)


# --- Choice ---

## Returns {action, target, slot}, or {surrender: true}. `extra` is an order for the turn a fighter gained on the rest.
func choose(battle: Battle, actor: Fighter, foes: Array[Battler], can_surrender: bool, extra := false) -> Dictionary:
	choosing = true
	_spring = battle.spare(actor)
	_extra = extra
	var result := {}
	var last := ""
	while result.is_empty():
		overlay.aim = Callable()
		looked.emit(null, "")
		_open_actions(battle, actor, can_surrender, last)
		var id: String = await _picked
		if id == BACK:
			continue
		last = id
		if id == "surrender":
			if await _confirm_surrender():
				result = {"surrender": true}
			continue
		var action: Dictionary = battle.actions(actor, _spring).filter(func(a: Dictionary) -> bool: return a.id == id)[0]
		if action.kind in Battle.NEEDS_TARGET:
			result = await _choose_target(battle, actor, foes, action)
		else:
			result = {"action": id, "target": null, "slot": "torso"}
	_close_sheet()
	overlay.aim = Callable()
	looked.emit(null, "")
	choosing = false
	return result


## Empty when the player goes back to the action list.
func _choose_target(battle: Battle, actor: Fighter, foes: Array[Battler], action: Dictionary) -> Dictionary:
	var needs_part := aims_at_part(action)
	var target := foes[0]
	while true:
		if foes.size() > 1:
			_open_targets(foes, action, target)
			var pick: Variant = await _picked
			if pick is String:
				return {}
			target = pick
		if not needs_part:
			return {"action": action.id, "target": target.fighter, "slot": "torso"}
		var diagram := PartDiagram.new()
		diagram.open(battle, actor, target, action)
		diagram.chosen.connect(func(part: String) -> void:
			Audio.play("accept")
			_picked.emit(part))
		diagram.focused.connect(_aim_at.bind(target))
		_set_sheet(diagram, true)
		diagram.focus_part()
		var slot: String = await _picked
		if slot != BACK:
			return {"action": action.id, "target": target.fighter, "slot": slot}
		if foes.size() == 1:
			return {}
	return {}


func _aim_at(slot: String, target: Battler) -> void:
	overlay.aim = target.spot.bind(slot)
	looked.emit(target, slot)


func _open_actions(battle: Battle, actor: Fighter, can_surrender: bool, last: String) -> void:
	var plate := UiTheme.panel({"pad": Vector2(18, 14), "fill": Color(UiTheme.GLASS, 0.88)})
	var column := UiTheme.box(true, 0)
	plate.add_child(column)
	var head := UiTheme.box(false, 12)
	var title := UiTheme.label(I18n.text("Extra order: you gained a turn" if _extra else "Work order"), 17 if _extra else 22, UiTheme.TEXT, "heading")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var stock := Control.new()
	stock.custom_minimum_size = Vector2(120, 36)
	stock.draw.connect(func() -> void: BattleInk.coils(stock, Vector2(10, 16), 22, _spring, Fighter.MAX_WINDING, 20))
	head.add_child(stock)
	column.add_child(head)
	column.add_child(UiTheme.rule())
	var detail := UiTheme.paragraph("", 15, UiTheme.SOFT)
	detail.custom_minimum_size = Vector2(372, 56)
	detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var rows: Array[ActionRow] = []
	for action in battle.actions(actor, _spring):
		rows.append(ActionRow.make(action, _origin(actor, action), func() -> void:
			Audio.play("accept")
			_picked.emit(action.id)))
	if can_surrender:
		rows.append(ActionRow.make({"id": "surrender", "name": "Surrender", "usable": true, "desc": "Give up the duel. It counts as a defeat and leaves your torso broken."},
			I18n.text("Street duels only"), func() -> void: _picked.emit("surrender")))
	var focus: ActionRow
	for row in rows:
		row.focus_entered.connect(func() -> void: detail.text = _describe(row.action))
		column.add_child(row)
		if row.action.usable and (focus == null or row.action.id == last):
			focus = row
	column.add_child(detail)
	_set_sheet(plate)
	for i in rows.size():
		rows[i].focus_neighbor_top = rows[i].get_path_to(rows[i - 1])
		rows[i].focus_neighbor_bottom = rows[i].get_path_to(rows[(i + 1) % rows.size()])
		rows[i].focus_neighbor_left = NodePath(".")
		rows[i].focus_neighbor_right = NodePath(".")
	focus.grab_focus()


func _open_targets(foes: Array[Battler], action: Dictionary, last: Battler) -> void:
	var plate := UiTheme.panel({"pad": Vector2(18, 14), "fill": Color(UiTheme.GLASS, 0.88)})
	var column := UiTheme.box(true, 8)
	plate.add_child(column)
	column.add_child(UiTheme.label(I18n.text("Target: %s") % I18n.text(action.name), 21, UiTheme.TEXT, "heading"))
	var line := UiTheme.box(false, 10)
	column.add_child(line)
	var rows: Array[Button] = []
	var focus: Button
	for foe in foes:
		var row := UiButton.make(I18n.text(foe.fighter.label), func() -> void: _picked.emit(foe))
		row.custom_minimum_size = Vector2(330, 76)
		row.text = "" # drawn next to the portrait
		row.focus_entered.connect(_aim_at.bind("torso", foe))
		row.draw.connect(func() -> void:
			var ratio: float = float(foe.hp.torso) / foe.fighter.parts.torso.max_hp
			var face := Rect2(10, 6, 64, 64)
			row.draw_rect(face, Color(UiTheme.FAMILIES.get(foe.fighter.families.torso, UiTheme.CYAN), 0.35))
			(_cards[foe.fighter.id] as StatusCard).portrait.paint(row, face)
			BattleInk.text(row, Vector2(88, 27), I18n.text(foe.fighter.label), 19, UiTheme.TEXT, HORIZONTAL_ALIGNMENT_LEFT, null, 150)
			BattleInk.text(row, Vector2(row.size.x - 16, 27), "%d/%d" % [foe.hp.torso, foe.fighter.parts.torso.max_hp], 15, UiTheme.SOFT, HORIZONTAL_ALIGNMENT_RIGHT)
			UiStatBar.paint(row, Rect2(88, 46, row.size.x - 104, 10), ratio, BattleInk.health(ratio))
			if row.has_focus(): # amber marks the current choice, as in the workshop
				var edge := UiNotch.outline(Rect2(Vector2.ZERO, row.size), 10.0)
				edge.append(edge[0])
				row.draw_polyline(edge, UiTheme.AMBER, 2.5, true))
		line.add_child(row)
		rows.append(row)
		if focus == null or foe == last:
			focus = row
	_set_sheet(plate, true)
	for i in rows.size(): # both axes walk the row
		var before := rows[i].get_path_to(rows[i - 1])
		var after := rows[i].get_path_to(rows[(i + 1) % rows.size()])
		rows[i].focus_neighbor_left = before
		rows[i].focus_neighbor_top = before
		rows[i].focus_neighbor_right = after
		rows[i].focus_neighbor_bottom = after
	focus.grab_focus()


func _confirm_surrender() -> bool:
	var plate := UiTheme.panel({"pad": Vector2(28, 22)})
	var column := UiTheme.box(true, 12)
	plate.add_child(column)
	column.add_child(UiTheme.label(I18n.text("Surrender?"), 28, UiTheme.TEXT, "heading"))
	var words := UiTheme.paragraph(I18n.text("The duel ends in defeat and your robot comes back with a broken torso."), 19)
	words.custom_minimum_size = Vector2(420, 60)
	column.add_child(words)
	var stay := UiButton.make(I18n.text("Keep fighting"), func() -> void: _picked.emit(BACK), true)
	column.add_child(stay)
	column.add_child(UiButton.make(I18n.text("Surrender"), func() -> void: _picked.emit("yes")))
	_set_sheet(plate)
	stay.grab_focus()
	return await _picked == "yes"


## `strip` sheets lie along the bottom, where they replace the cards of the player's team.
func _set_sheet(node: Control, strip := false) -> void:
	_close_sheet()
	_own_cards(not strip)
	_sheet = node
	_root.add_child(node)
	node.grow_vertical = Control.GROW_DIRECTION_BEGIN
	node.grow_horizontal = Control.GROW_DIRECTION_BOTH if strip else Control.GROW_DIRECTION_END
	node.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM if strip else Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, int(EDGE))
	node.modulate.a = 0.0
	node.create_tween().tween_property(node, "modulate:a", 1.0, 0.1)


func _own_cards(on: bool) -> void:
	_hint.visible = on and _ribbon.visible
	for id: int in _cards:
		if _cards[id].who.fighter.team == 0:
			_cards[id].visible = on and _ribbon.visible


func _close_sheet() -> void:
	if _sheet:
		_own_cards(true)
		_root.remove_child(_sheet)
		_sheet.queue_free()
		_sheet = null


func _unhandled_input(event: InputEvent) -> void:
	if choosing and event.is_action_pressed("ui_cancel"):
		Audio.play("cancel")
		get_viewport().set_input_as_handled()
		_picked.emit(BACK)


# --- Words ---

## A duel challenge as the end of the sentence "Challenge: ...". See Battle.meets.
static func challenge_text(challenge: Dictionary) -> String:
	match challenge.get("kind", ""):
		"breaks":
			if int(challenge.value) == 1:
				return I18n.text("break a rival part before the torso")
			return I18n.text("break %d rival parts before the torso") % challenge.value
		"gentle":
			return I18n.text("win breaking nothing but the torso")
		"intact":
			return I18n.text("win without losing a part")
		"turns":
			return I18n.text("win within %d of your turns") % challenge.value
		"team":
			return I18n.text("win with all three karakuri standing")
	return ""


static func _origin(actor: Fighter, action: Dictionary) -> String:
	if action.id == "wind":
		return I18n.text("Always available")
	if action.id == "ram":
		return I18n.text("Whole body")
	var words := ""
	if action.has("slot"):
		words = I18n.text(UiTheme.SLOT_NAMES[action.slot]) + " · "
		if not actor.works(action.slot):
			return words + I18n.text("part broken")
		words += I18n.text(UiTheme.ELEMENT_NAMES.get(action.get("element", ""), "Support"))
	else:
		words = I18n.text("%s kokoro") % I18n.text(actor.kokoro.name)
	return words if action.usable else words + " · " + I18n.text("not enough winding")


static func _describe(action: Dictionary) -> String:
	if action.has("desc"):
		return I18n.text(action.desc)
	match action.kind:
		"attack", "drain":
			var hits: int = action.get("hits", 1)
			var words := I18n.text("Power %d, accuracy %d.") % [action.power, action.accuracy]
			if hits > 1:
				words = I18n.text("Power %d over %d hits, accuracy %d.") % [action.power, hits, action.accuracy]
			var beaten: String = Battle.BEATS.get(action.element, "")
			if beaten != "":
				words += " " + I18n.text("Strong against %s.") % I18n.text(UiTheme.ELEMENT_NAMES[beaten])
			if action.kind == "drain":
				words += " " + I18n.text("Also steals 2 winding.")
			return words
		"guard":
			return I18n.text("Cuts damage taken by %d%% until your next turn.") % action.power
		"focus":
			return I18n.text("Adds %d accuracy to your next attack.") % action.power
		"repair":
			return I18n.text("Repairs %d points on your most damaged part.") % action.power
	return ""
