extends TestCase
## The tide and what it brings: fish, errands, the peddler, the album, the riddles and the bell.

const FOLDER := "user://test_life"


## Moves the game to the start of a tide.
func _at(game: GameSession, tide: int) -> void:
	game.state.play_seconds = tide * Tides.SPAN + 1.0


## Lands everything that bites in the tide the game is in.
func _fish_out(game: GameSession) -> Array:
	var reports := []
	for spot in Tides.SPOTS.size():
		while game.life.bites_left(spot) > 0:
			reports.append(game.life.land(spot))
	return reports


func test_a_tide_is_always_the_same_and_the_next_is_another() -> void:
	equal(Tides.number(0.0), 0)
	equal(Tides.number(Tides.SPAN * 3 + 5.0), 3)
	equal(Tides.phase(5), "flood")
	equal(Tides.table(7), Tides.table(7))
	check(Tides.table(7) != Tides.table(8), "two tides with the same fish")
	equal(Tides.errands(7), Tides.errands(7))
	var seen := {}
	for tide in 80:
		for spot in Tides.SPOTS.size():
			for turn in Tides.BITES:
				var bite := Tides.bite(tide, spot, turn)
				var row := Tides.fish(bite.fish)
				check(Tides.swims(row, tide, spot), "%s out of its water in tide %d" % [bite.fish, tide])
				check(bite.cm >= row.cm[0] and bite.cm <= row.cm[1], "%s of %d cm" % [bite.fish, bite.cm])
				seen[bite.fish] = true
	for row in Tides.FISH:
		check(seen.has(row.id), "%s never bites" % row.id)
		check(not row.has("spot") or row.spot < Tides.SPOTS.size(), "%s lives nowhere" % row.id)


func test_the_board_asks_for_what_can_be_done() -> void:
	var subjects := TownLife.SUBJECTS.map(func(row: Dictionary) -> String: return row.id)
	for id in Tides.SNAPS:
		check(id in subjects, "no page in the album for %s" % id)
	for place in Tides.ROUND:
		check(JournalScreen.PLACES.has(place), "nowhere called %s" % place)
	var asked := {}
	for tide in 80:
		var list := Tides.errands(tide)
		var biting := Tides.table(tide)
		equal(list.size(), 3)
		var kinds := {}
		for errand in list:
			kinds[errand.kind] = true
			asked[errand.kind] = true
			check(errand.ryo > 0, "an errand for nothing")
			match errand.kind:
				"catch":
					check(biting.any(func(bite: Dictionary) -> bool: return bite.fish == errand.fish), "no %s in tide %d" % [errand.fish, tide])
					check(not Tides.fish(errand.fish).has("spot"), "the board asks for a legend")
				"size":
					check(biting.filter(func(bite: Dictionary) -> bool: return bite.cm >= errand.cm).size() >= 3, "too long a fish in tide %d" % tide)
				"photo":
					check(errand.subject in Tides.SNAPS, errand.subject)
				"round":
					equal(errand.places.size(), 3)
		equal(kinds.size(), 3, "the same errand twice in tide %d" % tide)
	equal(asked.size(), Tides.ERRANDS.size(), "an errand that is never asked")


func test_the_peddler_comes_and_goes() -> void:
	equal(Tides.peddler(0, 5), -1, "nobody on the first tide")
	var days := 0
	var places := {}
	for tide in 300:
		var place := Tides.peddler(tide, 5)
		check(place >= -1 and place < 5, "a place that is not there")
		if place >= 0:
			days += 1
			places[place] = true
	check(days > 140 and days < 220, "in town %d tides of 300" % days)
	equal(places.size(), 5, "places he never stops at")


func test_a_patient_hand_lands_it_and_a_stubborn_one_does_not() -> void:
	for row in Tides.FISH:
		for seed_value in 6:
			var reel := Reel.new(row.pull, seed_value)
			var time := 0.0
			while not reel.over() and time < 120.0:
				reel.step(1.0 / 60.0, reel.mood == Reel.Mood.CALM)
				time += 1.0 / 60.0
			equal(reel.outcome, "landed", "%s with seed %d" % [row.id, seed_value])
			check(time > 1.5 and time < 30.0, "%s took %.1f s" % [row.id, time])
	for pull: float in [0.6, 1.0]:
		var held := Reel.new(pull, 3)
		var loose := Reel.new(pull, 3)
		for i in 60 * 120:
			held.step(1.0 / 60.0, true)
			loose.step(1.0 / 60.0, false)
		equal(held.outcome, "snapped", "never letting go")
		equal(loose.outcome, "away", "never reeling")


func test_fish_pay_once_a_bite_and_the_first_of_a_kind_teaches() -> void:
	var game := session()
	_at(game, 4)
	var ryo: int = game.state.ryo
	var bite := game.life.next_bite(0)
	var catch := game.life.land(0)
	equal([catch.fish, catch.cm], [bite.fish, bite.cm])
	check(catch.first and catch.xp == TownLife.FIRST_CATCH_XP, "the first of a kind")
	equal(game.state.ryo, ryo + Tides.worth(bite.fish, bite.cm))
	equal(catch.bottle, 0, "the first fish ever brings up a bottle")
	game.life.lose(0)
	equal(game.life.bites_left(0), 1)
	game.life.land(0)
	equal(game.life.land(0), {}, "fished out")
	equal(game.life.next_bite(0), {})
	_at(game, 5)
	equal(game.life.bites_left(0), Tides.BITES, "the tide turned")
	equal(game.state.fish[catch.fish].best >= catch.cm, true)


func test_riddles_come_one_at_a_time_and_only_the_one_in_hand_can_be_dug() -> void:
	var game := session()
	_at(game, 2)
	game.life.land(0)
	equal(game.state.riddle, 0)
	equal(game.life.dig(1), {}, "not the riddle in hand")
	var ryo: int = game.state.ryo
	var found := game.life.dig(0)
	equal(found.cache, 0)
	equal(game.state.ryo, ryo + TownLife.RIDDLES[0].reward.ryo)
	check(TownLife.RIDDLES[0].reward.clothes[0] in game.state.clothes, "what was in the box")
	equal(game.life.dig(0), {}, "dug already")
	equal(game.state.riddle, -1)
	var bottles := _fish_out(game).filter(func(report: Dictionary) -> bool: return report.bottle >= 0)
	equal(bottles.size(), 1, "one riddle at a time")
	equal(game.state.riddle, 1)
	for number in TownLife.RIDDLES.size():
		game.state.riddle = number
		game.life.dig(number)
	equal(game.life.next_riddle(), -1)
	_at(game, 3)
	check(_fish_out(game).all(func(report: Dictionary) -> bool: return report.bottle < 0), "a bottle with nothing left to find")


func test_errands_are_stamped_once_and_a_full_card_pays_more() -> void:
	var game := session()
	for tide in range(1, 12):
		_at(game, tide)
		equal(game.life.settle(), [], "nothing done yet")
		var ryo: int = game.state.ryo
		var stamps: int = game.state.stamps
		_fish_out(game)
		var fished: int = game.state.ryo
		game.life.note_win("street_01")
		game.life.note_win("first_rival") # a story duel is not a street duel
		for errand in game.life.errands():
			if errand.kind == "photo":
				game.life.photograph(errand.subject, 1)
			if errand.kind == "round":
				equal(game.life.errand_progress(errand), [0, 3])
				for place: String in errand.places:
					game.life.pass_by(place)
		var after_photo: int = game.state.ryo
		var paid := game.life.settle()
		equal(paid.size(), 3, "tide %d" % tide)
		check(paid[2].full and not paid[0].full, "the last one fills the card")
		equal(game.state.stamps, stamps + 3 + TownLife.FULL_CARD)
		equal(game.state.ryo - after_photo, paid[0].ryo + paid[1].ryo + paid[2].ryo)
		equal(game.life.settle(), [], "stamped already")
		check(game.life.errands().all(func(errand: Dictionary) -> bool: return errand.done), "all done")
		check(fished - ryo <= 520, "fishing a tide out paid %d" % (fished - ryo))
		check(game.state.ryo - ryo <= 720, "a tide paid %d" % (game.state.ryo - ryo))
	equal(game.state.stamped, game.state.stamps)


func test_a_tide_does_not_make_anyone_rich() -> void:
	var total := 0
	for tide in 100:
		var sum := 0
		for bite: Dictionary in Tides.table(tide):
			sum += Tides.worth(bite.fish, bite.cm)
		for errand in Tides.errands(tide):
			sum += errand.ryo + TownLife.COINS
		sum += TownLife.COINS * TownLife.FULL_CARD
		check(sum <= 900, "tide %d is worth %d ryo" % [tide, sum])
		total += sum
	# Less than one side story for twelve minutes of doing everything there is.
	check(total / 100 <= 700, "a tide is worth %d ryo on average" % (total / 100))


func test_the_peddler_barters_stamps_for_what_no_shop_has() -> void:
	var game := session()
	_at(game, 0)
	game.state.stamps = 3
	equal(game.life.trade(3), {}, "nobody to barter with")
	game.state.stamps = 0
	var here: int = range(1, 40).filter(func(tide: int) -> bool: return Tides.peddler(tide) >= 0 and Tides.peddler(tide + 1) >= 0)[0]
	_at(game, here)
	for ware in TownLife.WARES:
		equal(catalog.seller(ware.id), "", "%s is in a shop" % ware.id)
		check(catalog.get(ware.group).has(ware.id), "nothing called %s" % ware.id)
		check(ware.id not in game.state.get(ware.group), "%s is owned from the start" % ware.id)
	var cart := game.life.offers()
	equal(cart.size(), 4)
	equal(cart[2].group, "bottle")
	equal(game.life.trade(0), {}, "no stamps")
	game.state.stamps = 12
	var deal := game.life.trade(0)
	equal(deal.ware.id, cart[0].id)
	check(cart[0].id in game.state.get(cart[0].group), "bought and not had")
	equal(game.state.stamps, 12 - cart[0].stamps)
	equal(game.life.trade(0), {}, "sold already")
	var again := game.life.offers()
	equal(again.map(func(ware: Dictionary) -> String: return ware.id), cart.map(func(ware: Dictionary) -> String: return ware.id), "the cart changed in the same tide")
	check(again[0].sold and not again[1].sold, "what is sold shows as sold")
	equal(game.life.trade(2).ware.id, "bottle")
	equal(game.state.riddle, 0)
	equal(game.life.trade(2), {}, "one bottle a tide")
	var ryo: int = game.state.ryo
	game.life.trade(3)
	game.life.trade(3)
	equal(game.state.ryo, ryo + 2 * TownLife.COINS, "coins as often as wanted")
	_at(game, here + 1)
	check(game.life.offers().all(func(ware: Dictionary) -> bool: return ware.id != cart[0].id), "what is owned is offered again")
	check(game.life.offers().all(func(ware: Dictionary) -> bool: return ware.group != "bottle"), "a second riddle with one in hand")


func test_the_album_keeps_the_best_picture() -> void:
	var game := session()
	var ryo: int = game.state.ryo
	var shot := game.life.photograph("pigeon", 2)
	check(shot.first and shot.ryo == TownLife.PHOTO_RYO, "the first picture")
	var worse := game.life.photograph("pigeon", 1)
	check(not worse.first and not worse.better and worse.ryo == 0, "a worse one")
	equal(game.state.photos.pigeon, 2)
	check(game.life.photograph("pigeon", 3).better, "a better one")
	equal(game.state.photos.pigeon, 3)
	equal(game.state.ryo, ryo + TownLife.PHOTO_RYO)
	equal(game.life.photograph("dragon", 3), {}, "no such page")
	for i in 5:
		var report := game.life.photograph(TownLife.SUBJECTS[i].id, 1)
		equal(report.prizes.size(), 1 if i == 4 else 0, "picture %d" % i)
	check(TownLife.ALBUM_PRIZES[6].clothes[0] in game.state.clothes, "the prize of the sixth page")
	check(TownLife.ALBUM_PRIZES.keys().max() <= TownLife.SUBJECTS.size(), "a prize out of reach")
	check(TownLife.FISHER_PRIZES.keys().max() <= Tides.FISH.size(), "a prize out of reach")


func test_the_bell_rings_once_the_four_seals_are_earned() -> void:
	var game := session()
	check(not game.life.sealed(), "sealed from the start")
	equal(game.life.ring_bell(), {})
	for i in TownLife.SEALS.fisher:
		game.state.fish[Tides.FISH[i].id] = {"n": 1, "best": 10}
	for i in TownLife.SEALS.eye:
		game.state.photos[TownLife.SUBJECTS[i].id] = 1
	game.state.caches = range(TownLife.SEALS.finder)
	game.state.stamped = TownLife.SEALS.hand - 1
	check(not game.life.sealed(), "one seal short")
	equal(game.life.seals().hand, [TownLife.SEALS.hand - 1, TownLife.SEALS.hand])
	game.state.stamped += 1
	var rung := game.life.ring_bell()
	equal(rung.gadgets, TownLife.BELL.gadgets)
	equal(game.life.ring_bell(), {}, "it rang already")
	check(TownLife.SEALS.finder <= TownLife.RIDDLES.size() and TownLife.SEALS.eye <= TownLife.SUBJECTS.size(), "a seal out of reach")


func test_every_prize_exists_and_is_nobodys_goods() -> void:
	var rewards: Array = [TownLife.BELL] + TownLife.ALBUM_PRIZES.values() + TownLife.FISHER_PRIZES.values()
	rewards.append_array(TownLife.RIDDLES.map(func(riddle: Dictionary) -> Dictionary: return riddle.reward))
	var game := session()
	for reward: Dictionary in rewards:
		for group: String in ["parts", "gadgets", "clothes"]:
			for id: String in reward.get(group, []):
				check(catalog.get(group).has(id), "nothing called %s" % id)
				if group != "parts":
					equal(catalog.seller(id), "", "%s is in a shop" % id)
					check(id not in game.state.get(group), "%s is owned from the start" % id)


func test_it_all_comes_back_from_a_save_and_an_old_save_has_none_of_it() -> void:
	var game := session()
	var tide: int = range(1, 40).filter(func(one: int) -> bool: return Tides.peddler(one) >= 0)[0]
	_at(game, tide)
	_fish_out(game)
	game.life.photograph("pigeon", 2)
	game.life.pass_by("plaza")
	game.life.settle()
	game.state.stamps += 5
	check(game.life.peddler_here(), "pick a tide with the peddler in town")
	game.life.trade(3)
	var repo := SaveRepository.new(FOLDER)
	equal(repo.save("1", game.state), OK)
	var loaded := repo.load_state("1")
	equal(loaded.to_dict(), game.state.to_dict())
	var back := GameSession.new(catalog, loaded)
	equal(back.life.tide(), tide)
	equal(back.life.bites_left(2), 0, "fished out before saving")
	equal(back.life.errands().map(func(errand: Dictionary) -> bool: return errand.done), game.life.errands().map(func(errand: Dictionary) -> bool: return errand.done))
	equal(back.life.settle(), [], "stamped before saving")
	equal(back.state.photos.pigeon, 2)
	var old := game.state.to_dict()
	for key in ["fish", "photos", "caches", "riddle", "stamps", "stamped", "tide_log", "bell"]:
		old.erase(key)
	var before := GameSession.new(catalog, GameState.from_dict(old))
	equal([before.state.fish, before.state.riddle, before.state.stamps, before.state.bell], [{}, -1, 0, false], "a save from before the tides")
	equal(before.life.bites_left(0), Tides.BITES)
	check(not before.life.land(0).is_empty(), "an old save cannot fish")

## What the rules count and what stands in the town are two lists: they must be as long as each other.
func test_the_town_has_a_place_for_every_rule() -> void:
	equal(FishingSpots.SPOTS.size(), Tides.SPOTS.size(), "fishing posts")
	equal(BuriedCaches.SPOTS.size(), TownLife.RIDDLES.size(), "places to dig")
	equal(Peddler.SPOTS.size(), Tides.PEDDLER_PLACES, "corners for the peddler")
	var sights := TownLife.SUBJECTS.filter(func(row: Dictionary) -> bool: return row.kind == "sight").map(func(row: Dictionary) -> String: return row.id)
	equal(CameraLens.SIGHTS.keys(), sights, "sights the lens knows")
	check(DialogueBox.OFFSTAGE.has(Peddler.NAME), "the peddler has no face")
	for number in TownLife.RIDDLES.size():
		for other in number:
			check(BuriedCaches.SPOTS[number].distance_to(BuriedCaches.SPOTS[other]) > BuriedCaches.REACH * 2, "two riddles share a place")
