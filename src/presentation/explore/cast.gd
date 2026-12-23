class_name Cast
extends RefCounted
## Who stands where in Shiokaze, and what they say when there is no quest for them.

const SHOPS := {"bazar": "Bazar Engranaje", "boutique": "Hilo & Vapor", "clinica": "Clínica de Cuerda", "taller": "Tres Campanadas"}

const HOSTS := {
	"taller": {"name": "Abuela Hisa", "rival": "tutorial"},
	"bazar": {"name": "Don Baltasar", "look": {"skin": "d9a377", "hair": "rapado", "hair_color": "2a2a30", "top_color": "c9984a", "bottom_color": "34405c", "shoes_color": "3a3a48", "top": "delantal", "hat": "gorra", "accessory": "anteojos"}},
	"boutique": {"name": "Modista Orie", "look": {"skin": "f0c8a0", "hair": "rodete", "hair_color": "7a1f2e", "top_color": "f58f6c", "bottom_color": "1f2440", "shoes_color": "3a3a48", "top": "haori", "hat": "ninguno", "accessory": "bufanda"}},
	"clinica": {"name": "Doctora Mori", "look": {"skin": "b57b50", "hair": "coleta", "hair_color": "1f1f26", "top_color": "f6ead2", "bottom_color": "2f9fa8", "shoes_color": "3a3a48", "top": "haori", "hat": "ninguno", "accessory": "anteojos"}},
	"ramen": {"name": "Tobi Hamada", "ally": "tobi", "lines": ["Mi vieja dice que un caldo apurado es agua triste.", "Si peleás con hambre, avisame. Es una emergencia."]},
	"plaza": {"name": "Rin Kurose", "ally": "rin", "lines": ["Conozco todos los atajos. Algunos hasta son legales.", "En la calle hay gente con ganas de un duelo. Preguntales."]},
	"estadio": {"name": "Presentador Banzo", "look": {"skin": "f0c8a0", "hair": "puntas", "hair_color": "d9a55c", "top_color": "e2543b", "bottom_color": "1f2440", "shoes_color": "f6ead2", "top": "haori", "hat": "vincha", "accessory": "ninguno"}, "lines": ["¡La Copa Marea Alta! Se gana de a un duelo por vez."]},
	"santuario": {"name": "Hermana Seiran", "rival": "copa_2", "lines": ["Escuchá. Entre dos campanadas también pasa algo."]},
	"teleferico": {"name": "Operador Chiro", "look": {"skin": "f0c8a0", "hair": "corto", "hair_color": "8a5a3c", "top_color": "34508c", "bottom_color": "34405c", "shoes_color": "3a3a48", "top": "uniforme", "hat": "gorra", "accessory": "ninguno"}, "lines": ["Desde arriba el canal parece una cuerda enrollada."]},
}

const NEIGHBOURS := [
	["npc_13", "Chico del barrilete", "corto", "6fae58", ["¿Viste el faro? Marca las 11:11 desde antes de que yo naciera."]],
	["npc_14", "Vecina Tomoe", "rodete", "f58f6c", ["Golpe rompe disparo, disparo frena corte, corte parte golpe. Me lo sé cantado."]],
	["npc_15", "Cartero jubilado", "rapado", "2f9fa8", ["Si le rompés las piernas a un karakuri, pierde la mitad de sus turnos."]],
	["npc_16", "Estudiante de relojería", "melena", "6b5a9a", ["El que ataca sin cuerda se queda quieto. Mirá los seis resortes."]],
]


static func look_for(host: Dictionary, catalog: Catalog) -> Dictionary:
	if host.has("rival"):
		return catalog.rivals[host.rival].look
	return catalog.allies[host.ally].look if host.has("ally") else host.look


static func random_look(rng: RandomNumberGenerator) -> Dictionary:
	var pick := func(options: Array) -> Variant: return options[rng.randi() % options.size()]
	return {"skin": pick.call(["f0c8a0", "d9a377", "b57b50", "8c5a3a"]), "hair": pick.call(["corto", "melena", "coleta", "rodete", "puntas", "rapado"]),
		"hair_color": pick.call(["22222c", "3b2a24", "5a3424", "8a5a3c", "c9c9d4"]), "top_color": pick.call(["e2543b", "2f9fa8", "34508c", "6fae58", "c9984a", "f6ead2", "f58f6c"]),
		"bottom_color": pick.call(["34405c", "4a4038", "1f2440", "7a6a58"]), "shoes_color": "3a3a48", "top": pick.call(["haori", "campera", "delantal", "uniforme"]),
		"hat": pick.call(["ninguno", "ninguno", "ninguno", "gorra", "sombrero_paja"]), "accessory": pick.call(["ninguno", "ninguno", "mochila", "bufanda", "anteojos"])}


## A mixed build for someone in the street: one family with a couple of parts from another.
static func random_robot(rng: RandomNumberGenerator, catalog: Catalog) -> Dictionary:
	var known := {}
	for part in catalog.parts.values():
		if part.family != "silente":
			known[part.family] = true
	var names := known.keys()
	var main: String = names[rng.randi() % names.size()]
	var other: String = names[rng.randi() % names.size()]
	var families := {}
	for slot in Catalog.SLOTS:
		families[slot] = other if slot in ["arm_l", "head"] and rng.randf() < 0.5 else main
	return families
