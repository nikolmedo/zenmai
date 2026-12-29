class_name Fighter
extends RefCounted
## One karakuri inside a battle. Holds only battle state; persistent data lives in GameState.

const MAX_WINDING := 6

var id := 0
var team := 0
var label := ""
var families := {}
var kokoro := {}
var kokoro_level := 1
var gadget := {} ## empty when it carries none
var parts := {} ## slot -> {data, level, hp, max_hp}
var winding := 4
var next_time := 0.0
var guard := 0.0
var boost := 0.0
var focus := 0.0
var mark := 0.0
var wound := false ## has wound itself up in this duel: only the first time is helped by `first_wind`
var vigor := 1.0 ## difficulty knob: scales armor and power
var thief := 0.0 ## what BattleAI gives, over the blow itself, for each turn of winding it can take from a rival


## loadout: {label, parts: {slot: {id, level, damage}}, kokoro: {id, level}, gadget?, vigor?, thief?}
func _init(catalog: Catalog, loadout: Dictionary, team_index: int) -> void:
	team = team_index
	label = loadout.label
	kokoro = catalog.kokoros[loadout.kokoro.id]
	kokoro_level = loadout.kokoro.level
	gadget = catalog.gadgets.get(loadout.get("gadget", ""), {})
	winding = mini(winding + int(modifier("winding")), MAX_WINDING)
	vigor = loadout.get("vigor", 1.0)
	thief = loadout.get("thief", 0.0)
	for slot in Catalog.SLOTS:
		var item: Dictionary = loadout.parts[slot]
		var data: Dictionary = catalog.parts[item.id]
		var full := roundi(max_hp(catalog, item, loadout.kokoro, loadout.get("gadget", "")) * vigor)
		parts[slot] = {"data": data, "level": item.level, "max_hp": full,
			"hp": clampi(full - int(item.get("damage", 0)), 0, full)}
		families[slot] = data.family


static func max_hp(catalog: Catalog, item: Dictionary, kokoro_item: Dictionary, gadget_id := "") -> int:
	var extra: float = catalog.kokoros[kokoro_item.id].mods.get("armor", 0.0) + catalog.gadgets.get(gadget_id, {}).get("mods", {}).get("armor", 0.0)
	return roundi(catalog.parts[item.id].armor * Catalog.factor(catalog.parts[item.id], item.level) * (1.0 + extra))


func alive() -> bool:
	return parts.torso.hp > 0


func works(slot: String) -> bool:
	return parts[slot].hp > 0


func modifier(key: String) -> float:
	return kokoro.mods.get(key, 0.0) + gadget.get("mods", {}).get(key, 0.0)


func speed() -> float:
	var base: float = parts.legs.data.speed * (1.0 + modifier("speed"))
	return base if works("legs") else base * 0.5


func evasion() -> float:
	return parts.legs.data.evasion + modifier("evasion") if works("legs") else 0.0


func element() -> String:
	return parts.torso.data.element


func most_damaged_slot() -> String:
	var worst := ""
	var ratio := 1.0
	for slot in Catalog.SLOTS:
		var current: float = float(parts[slot].hp) / parts[slot].max_hp
		if current < ratio:
			ratio = current
			worst = slot
	return worst


func total_ratio() -> float:
	var hp := 0.0
	var full := 0.0
	for slot in Catalog.SLOTS:
		hp += parts[slot].hp
		full += parts[slot].max_hp
	return hp / full
