class_name Catalog
extends RefCounted
## Read-only game content, indexed by id. Built from plain data so tests can inject their own.

const SLOTS: Array[String] = ["head", "torso", "arm_r", "arm_l", "legs"]
const STARTERS: Array[String] = ["tsubame", "kamado", "hanabi"]
## Trainer level at which the shops bring in each tier.
const SHOP_LEVELS: Array[int] = [1, 4, 8]
## Tier of what was made to be handed on, never sold.
const LEGEND := 5
const STARTER_KOKOROS: Array[String] = ["ember", "dew", "gale"]

var parts := {}
var kokoros := {}
var clothes := {}
var gadgets := {} ## what a karakuri carries besides its five parts
var rivals := {}
var allies := {}
var quests := {}
var shops := {} ## what each shop has of its own: families of parts, kokoros, gadgets and clothes
var _sellers := {} ## id of anything on sale -> the one shop that has it


func _init(raw: Dictionary) -> void:
	for entry in raw.parts:
		parts[entry.id] = entry
	for entry in raw.kokoros:
		kokoros[entry.id] = entry
	for entry in raw.clothes:
		clothes[entry.id] = entry
	for entry in raw.get("gadgets", []):
		gadgets[entry.id] = entry
	for entry in raw.get("quests", []):
		quests[entry.id] = entry
	rivals = raw.rivals
	for rival in rivals.values():
		if rival.has("look_of"):
			rival.look = rivals[rival.look_of].look
	allies = raw.allies
	shops = raw.get("shops", {})
	for shop: String in shops:
		for part in parts_in_shops():
			if part.family in shops[shop].get("families", []):
				_sellers[part.id] = shop
		for goods: String in ["kokoros", "gadgets", "clothes"]:
			for id: String in shops[shop].get(goods, []):
				_sellers[id] = shop


## The shop that sells something, or "" when nobody does. No two shops have the same thing.
func seller(id: String) -> String:
	return _sellers.get(id, "")


## Parts the shops will ever stock. The Silent's are contraband, nobody would put a price on a legend, and what
## turns up in an alley (`found`) is not on any shelf.
func parts_in_shops() -> Array:
	return parts.values().filter(func(p): return p.tier <= SHOP_LEVELS.size() and p.family != "silent" and not p.get("found", false))


## Level factor of a part, given its row of the catalog: some grow faster than the rest.
static func factor(part: Dictionary, level: int) -> float:
	return Progression.part_factor(level, part.get("growth", Progression.GROWTH))


## What one use of the action of a part is worth at that level, all its hits together. What a head gives is the same
## at any level, except in the ones that are found: those grow in everything.
static func power(part: Dictionary, level: int) -> int:
	if not part.has("action"):
		return 0
	var full: float = part.action.power * part.action.hits
	return roundi(full if part.slot == "head" and not part.has("growth") else full * factor(part, level))


## Those who wait in the streets for a duel, in the order they were added.
func street_rivals() -> Array:
	return rivals.keys().filter(func(id: String) -> bool: return rivals[id].street)


func kokoros_in_shops() -> Array:
	return kokoros.values().filter(func(k): return k.price > 0)


func gadgets_in_shops() -> Array:
	return gadgets.values().filter(func(g): return g.price > 0)


func parts_for_sale(trainer_level: int) -> Array:
	return parts_in_shops().filter(func(p): return trainer_level >= sale_level(p))


func kokoros_for_sale(trainer_level: int) -> Array:
	return kokoros_in_shops().filter(func(k): return trainer_level >= sale_level(k))


## The level at which a shop sells something. Parts and kokoros follow their tier; the rest name it.
static func sale_level(item: Dictionary) -> int:
	return SHOP_LEVELS[mini(item.tier, SHOP_LEVELS.size()) - 1] if item.has("tier") else int(item.level)


## The shops with an arm that strikes with `element`: those that have it by now or, if none does, those that will.
func shops_with(element: String, trainer_level: int) -> Array:
	var arms := parts_in_shops().filter(func(p: Dictionary) -> bool:
		return p.slot in ["arm_r", "arm_l"] and p.action.get("element", "") == element)
	var now := arms.filter(func(p: Dictionary) -> bool: return trainer_level >= sale_level(p))
	var found := {}
	for part: Dictionary in now if not now.is_empty() else arms:
		found[seller(part.id)] = true
	return found.keys()


## What the shops add to their shelves between two levels, the first one not counted.
func arrivals(from: int, to: int) -> Array:
	return (parts_in_shops() + kokoros_in_shops() + gadgets_in_shops() + clothes.values()).filter(
		func(item: Dictionary) -> bool: return sale_level(item) > from and sale_level(item) <= to)


static func shop_tier(trainer_level: int) -> int:
	return SHOP_LEVELS.filter(func(level: int) -> bool: return trainer_level >= level).size()
