extends TestCase


func test_new_game() -> void:
	var game := session("hanabi", "rocio")
	equal(game.state.trainer.name, "Noa")
	equal(game.state.equipped_part("legs").id, "hanabi_legs")
	equal(game.state.tracked, "primer_latido")
	equal(GameSession.clean_name("   "), "Haru")


func test_shop_charges_and_respects_tier() -> void:
	var game := session()
	game.state.ryo = 5000
	check(not game.buy_part("namazu_head"), "nivel de tienda ignorado")
	check(not game.buy_part("silente_head"), "pieza silente a la venta")
	check(game.buy_part("kamado_arm_r"), "no compra")
	equal(game.state.ryo, 5000 - catalog.parts["kamado_arm_r"].price)
	game.state.ryo = 0
	check(not game.buy_part("kamado_arm_r"), "compra sin plata")


func test_equip_and_sell() -> void:
	var game := session()
	var item := game.state.add_part("kamado_arm_r")
	var old: int = game.state.equipped.arm_r
	check(not game.sell_part(old), "vende pieza equipada")
	check(game.equip(item.uid), "no equipa")
	check(game.sell_part(old), "no vende")
	check(game.state.part(old).is_empty(), "sigue en inventario")


func test_clothes() -> void:
	var game := session()
	game.state.ryo = 1000
	check(not game.wear("hat_gorra"), "usa ropa ajena")
	check(game.buy_clothes("hat_gorra") and game.wear("hat_gorra"), "no se la pone")
	equal(game.state.look.hat, "gorra")
	check(not game.buy_clothes("hat_gorra"), "compra repetida")


func test_repairs() -> void:
	var game := session()
	var torso := game.state.equipped_part("torso")
	torso.damage = game.part_max_hp(torso)
	check(not game.can_fight(), "pelea roto")
	game.state.ryo = 0
	check(not game.repair_all(), "repara sin plata")
	check(game.grandma_repair() and game.can_fight(), "la abuela no ayuda")
	game.state.ryo = 500
	check(game.repair_all(), "no repara")
	equal(torso.damage, 0)


func test_levels() -> void:
	var item := {"level": 1, "xp": 0}
	equal(Progression.gain(item, "part", 45 + 90 + 5), 2)
	equal(item, {"level": 3, "xp": 5})
	Progression.gain(item, "part", 999999)
	equal(item, {"level": 10, "xp": 0})


func test_quest_gates() -> void:
	var game := session()
	check(not game.quests.is_active("marea_alta"), "capítulo adelantado")
	game.advance_quest("primer_latido")
	var result := game.advance_quest("primer_latido")
	check(result.finished, "no termina")
	equal(game.state.tracked, "marea_alta")
	equal(game.quests.at_point("plaza"), ["marea_alta"] as Array[String])


func test_track_only_active_quests() -> void:
	var game := session()
	check(not game.track_quest("final"), "sigue una misión bloqueada")
	check(not game.track_quest("inexistente"), "sigue una misión inexistente")
	equal(game.state.tracked, "primer_latido")
	for id in ["primer_latido", "primer_latido", "marea_alta"]:
		game.advance_quest(id)
	check(game.track_quest("caldo_perfecto") or not game.quests.is_active("caldo_perfecto"), "no sigue una misión activa")
	check(game.track_quest("marea_alta"), "no sigue la principal")
	equal(game.state.tracked, "marea_alta")
