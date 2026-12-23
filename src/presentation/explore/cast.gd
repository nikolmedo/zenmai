class_name Cast
extends RefCounted
## Who stands where in Shiokaze, and what they say when there is no quest for them.

const SHOPS := {"bazaar": "Gearwork Bazaar", "boutique": "Thread & Steam", "clinic": "Winding Clinic", "workshop": "Three Chimes"}

const HOSTS := {
	"workshop": {"name": "Grandma Hisa", "rival": "tutorial"},
	"bazaar": {"name": "Don Baltasar", "look": {"skin": "d9a377", "hair": "buzz", "hair_color": "2a2a30", "top_color": "c9984a", "bottom_color": "34405c", "shoes_color": "3a3a48", "top": "apron", "hat": "cap", "accessory": "glasses"}},
	"boutique": {"name": "Orie the Dressmaker", "look": {"skin": "f0c8a0", "hair": "bun", "hair_color": "7a1f2e", "top_color": "f58f6c", "bottom_color": "1f2440", "shoes_color": "3a3a48", "top": "haori", "hat": "none", "accessory": "scarf"}},
	"clinic": {"name": "Doctor Mori", "look": {"skin": "b57b50", "hair": "ponytail", "hair_color": "1f1f26", "top_color": "f6ead2", "bottom_color": "2f9fa8", "shoes_color": "3a3a48", "top": "haori", "hat": "none", "accessory": "glasses"}},
	"ramen": {"name": "Tobi Hamada", "ally": "tobi", "lines": ["My mom says a rushed broth is just sad water.", "If you're about to fight hungry, tell me. That's an emergency."]},
	"plaza": {"name": "Rin Kurose", "ally": "rin", "lines": ["I know every shortcut. Some are even legal.", "There are people on the street itching for a duel. Ask them."]},
	"stadium": {"name": "Announcer Banzo", "look": {"skin": "f0c8a0", "hair": "spiky", "hair_color": "d9a55c", "top_color": "e2543b", "bottom_color": "1f2440", "shoes_color": "f6ead2", "top": "haori", "hat": "headband", "accessory": "none"}, "lines": ["The High Tide Cup! You win it one duel at a time."]},
	"shrine": {"name": "Sister Seiran", "rival": "cup_2", "lines": ["Listen. Something happens between two chimes, too."]},
	"cable_car": {"name": "Operator Chiro", "look": {"skin": "f0c8a0", "hair": "short", "hair_color": "8a5a3c", "top_color": "34508c", "bottom_color": "34405c", "shoes_color": "3a3a48", "top": "uniform", "hat": "cap", "accessory": "none"}, "lines": ["From up there the canal looks like a coiled spring."]},
}

const NEIGHBOURS := [
	["npc_13", "Kid with a Kite", "short", "6fae58", ["Have you seen the lighthouse? It's said 11:11 since before I was born."]],
	["npc_14", "Neighbor Tomoe", "bun", "f58f6c", ["Strike breaks shot, shot stops slash, slash splits strike. I know it as a song."]],
	["npc_15", "Retired Mail Carrier", "buzz", "2f9fa8", ["Break a karakuri's legs and it loses half its turns."]],
	["npc_16", "Clockmaking Student", "long", "6b5a9a", ["Run out of winding and you're stuck. Watch the six coils."]],
]


static func look_for(host: Dictionary, catalog: Catalog) -> Dictionary:
	if host.has("rival"):
		return catalog.rivals[host.rival].look
	return catalog.allies[host.ally].look if host.has("ally") else host.look


static func random_look(rng: RandomNumberGenerator) -> Dictionary:
	return HumanModel.townsperson(rng.randi())


## A mixed build for someone in the street: one family with a couple of parts from another.
static func random_robot(rng: RandomNumberGenerator, catalog: Catalog) -> Dictionary:
	var known := {}
	for part in catalog.parts.values():
		if part.family != "silent":
			known[part.family] = true
	var names := known.keys()
	var main: String = names[rng.randi() % names.size()]
	var other: String = names[rng.randi() % names.size()]
	var families := {}
	for slot in Catalog.SLOTS:
		families[slot] = other if slot in ["arm_l", "head"] and rng.randf() < 0.5 else main
	return families
