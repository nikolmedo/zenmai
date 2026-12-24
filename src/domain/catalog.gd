class_name Catalog
extends RefCounted
## Read-only game content, indexed by id. Built from plain data so tests can inject their own.

const SLOTS: Array[String] = ["head", "torso", "arm_r", "arm_l", "legs"]
const STARTERS: Array[String] = ["tsubame", "kamado", "hanabi"]
const STARTER_KOKOROS: Array[String] = ["ember", "dew", "gale"]

var parts := {}
var kokoros := {}
var clothes := {}
var rivals := {}
var allies := {}
var quests := {}


func _init(raw: Dictionary) -> void:
	for entry in raw.parts:
		parts[entry.id] = entry
	for entry in raw.kokoros:
		kokoros[entry.id] = entry
	for entry in raw.clothes:
		clothes[entry.id] = entry
	for entry in raw.get("quests", []):
		quests[entry.id] = entry
	rivals = raw.rivals
	for rival in rivals.values():
		if rival.has("look_of"):
			rival.look = rivals[rival.look_of].look
	allies = raw.allies


func parts_for_sale(trainer_level: int) -> Array:
	var tier := shop_tier(trainer_level)
	return parts.values().filter(func(p): return p.tier <= tier and p.family != "silent")


func kokoros_for_sale(trainer_level: int) -> Array:
	var tier := shop_tier(trainer_level)
	return kokoros.values().filter(func(k): return k.price > 0 and k.tier <= tier)


static func shop_tier(trainer_level: int) -> int:
	return 1 if trainer_level < 4 else (2 if trainer_level < 8 else 3)
