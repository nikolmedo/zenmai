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


func test_street_winner_keeps_a_broken_part_once() -> void:
	var game := session("tsubame")
	var battle := game.create_battle("calle_03", 1)
	var foe := battle.fighters[1]
	foe.parts.arm_r.hp = 0
	foe.parts.torso.hp = 0
	equal(game.finish_battle("calle_03", battle).get("spoil", ""), "hanabi_arm_r")
	equal(game.finish_battle("calle_03", battle).get("spoil", ""), "", "no se repite")


func test_loose_gears_pay_once_and_every_tenth_gives_a_part() -> void:
	var game := session()
	var ryo: int = game.state.ryo
	for i in 10:
		var prize := game.collect_gear(i)
		equal(prize.part != "", i == 9)
	equal(game.state.ryo, ryo + 10 * GameSession.GEAR_RYO)
	equal(game.collect_gear(3).size(), 0, "ya juntado")


func test_late_delivery_goes_back_to_the_pickup() -> void:
	var game := session()
	game.state.quests.ramen_volador = {"step": 1, "done": false}
	equal(game.quests.place("ramen_volador"), "ramen")
	game.quests.start_delivery("ramen_volador")
	equal(game.quests.place("ramen_volador"), "estadio")
	check(not game.quests.tick(25.0), "todavía a tiempo")
	check(game.quests.tick(2.0), "se acabó el tiempo")
	equal(game.quests.place("ramen_volador"), "ramen")


func test_map_destination_and_autosave_are_kept() -> void:
	var game := GameSession.start_new(catalog, "Noa", {}, "vendaval", "tsubame")
	equal(game.state.autosave, GameState.Autosave.ASK, "nadie eligió todavía")
	game.head_for("faro")
	game.state.autosave = GameState.Autosave.ON
	var copy := GameState.from_dict(JSON.parse_string(JSON.stringify(game.state.to_dict())))
	equal(copy.goal, "faro")
	equal(copy.autosave, GameState.Autosave.ON)
	game.track_quest(game.state.tracked)
	equal(game.state.goal, "", "seguir una historia reemplaza el destino")
	var old: Dictionary = game.state.to_dict()
	old.erase("autosave")
	old.erase("goal")
	equal(GameState.from_dict(old).autosave, GameState.Autosave.ASK, "una partida vieja vuelve a preguntar")


func test_street_guide_goes_around_and_over_the_bridge() -> void:
	var guide := StreetGuide.new()
	guide.setup([{"kind": "road", "rect": Rect2(-40, -40, 80, 80)}, {"kind": "park", "rect": Rect2(-40, -40, 80, 80)},
		{"kind": "building", "rect": Rect2(-20, -4, 40, 8)}])
	var way := guide.path(Vector2(0, -20), Vector2(0, 20))
	check(way.size() > 2, "no hay camino")
	for point in way:
		check(not Rect2(-19, -3, 38, 6).has_point(point), "atraviesa el edificio")
	guide = StreetGuide.new()
	guide.setup([{"kind": "park", "rect": Rect2(-40, -40, 80, 80)}], [[Vector2(-40, 0), Vector2(20, 0)]])
	way = guide.path(Vector2(-20, -20), Vector2(-20, 20))
	check(Array(way).any(func(p: Vector2) -> bool: return p.x > 20.0), "el camino cruza un límite invisible")
	guide = StreetGuide.new()
	guide.setup([{"kind": "park", "rect": Rect2(-40, -40, 80, 80)}, {"kind": "water", "rect": Rect2(-4, -40, 8, 80)}, {"kind": "road", "rect": Rect2(-6, 20, 12, 6)}])
	way = guide.path(Vector2(-20, -20), Vector2(20, -20))
	check(Array(way).any(func(p: Vector2) -> bool: return absf(p.x) < 3.0 and p.y > 19.0 and p.y < 27.0), "no usa el puente")
