class_name Pastimes
extends Node3D
## What the tide brings to the streets, in one place for the scene to ask: fishing posts, and what comes of them.
## Each thing is its own node; this one tells the player what they got and keeps the turn of the tide.

var scene: ExploreScene
var life: TownLife
var fishing := FishingSpots.new()
var boards := TideBoards.new()
var caches := BuriedCaches.new()
var bell := TideBell.new()
var peddler := Peddler.new()
var _seals := 0 ## how many hollows of the bell could be filled when it was last counted
var _tide := -1
var _beat := 0


func setup(explore: ExploreScene) -> void:
	scene = explore
	life = Game.session.life
	_tide = life.tide()
	add_child(fishing)
	fishing.setup(scene.city.lift)
	add_child(boards)
	boards.setup(scene.city.lift, _tide)
	add_child(caches)
	caches.setup(life.state.caches, scene.city.lift)
	add_child(bell)
	bell.setup(life.state.bell, scene.city.lift)
	add_child(peddler)
	peddler.setup(scene, life.peddler_place())
	_seals = _seals_met()


## The closest of these within `reach` of whoever stands at `from`: {pastime, prompt}, where `pastime` is what
## pressing the key does. Empty when there is none.
func nearest(from: Vector3, reach: float) -> Dictionary:
	if caches.on_spot(from, life.state.riddle):
		return {"pastime": dig, "prompt": tr("Dig here")}
	var number := fishing.nearest(from, minf(reach, ExploreScene.TAKE))
	if number >= 0:
		return {"pastime": fish.bind(number), "fishing": number, "prompt": tr("Cast the line")}
	number = boards.nearest(from, minf(reach, ExploreScene.TAKE))
	if number >= 0:
		return {"pastime": read_board, "board": number, "prompt": tr("Read the tide board")}
	if bell.nearest(from, minf(reach, ExploreScene.TAKE)) >= 0:
		return {"pastime": try_bell, "bell": 0, "prompt": tr("Ring the bell") if life.state.bell or life.sealed() else tr("Look at the bell")}
	if peddler.nearest(from, minf(reach, ExploreScene.TAKE + 0.4)) >= 0:
		return {"pastime": barter, "pedlar": 0, "prompt": tr("Talk to the peddler")}
	return {}


## The signs of what is in sight, for the scene to show with its own.
func signs(target: Dictionary) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var from := scene.player.global_position
	for finds: Array in [[fishing, "fishing"], [boards, "board"], [bell, "bell"], [peddler, "pedlar"]]:
		var number: int = finds[0].nearest(from, 11.0)
		if number >= 0 and scene._in_sight(finds[0].hand(number) + Vector3.UP * 0.9):
			list.append({"position": finds[0].sign_place(number), "kind": "find", "chosen": target.get(finds[1], -1) == number})
	return list


## Called a few times a second while the player walks the town.
func update() -> void:
	var now := life.tide()
	if now != _tide:
		_tide = now
		Audio.play("wind")
		boards.show_tide(now)
		scene.hud.toast(tr("The tide has turned: %s") % tr(Tides.PHASE_NAMES[Tides.phase(now)]))
		if "board" in life.state.notes:
			scene.hud.toast(tr("New errands on the tide boards"))
	_beat += 1
	if _beat % 3 == 0:
		_errands()
	if _beat % 7 == 1:
		peddler.update(life.peddler_place())
		var seals := _seals_met()
		if seals > _seals and "bell" in life.state.notes and not life.state.bell:
			scene.hud.toast(tr("One more hollow of the bell can be filled: %d of 4") % seals)
		_seals = seals


func _seals_met() -> int:
	return life.seals().values().filter(func(pair: Array) -> bool: return pair[0] >= pair[1]).size()


## Notes the places of a round that are passed by, and pays the errands that have just been done.
func _errands() -> void:
	var from := scene.player.global_position
	for errand in life.errands():
		if errand.kind != "round" or errand.done:
			continue
		for place: String in errand.places:
			if place not in life.page().seen and from.distance_to(scene.city.point(place).origin) < 9.0:
				life.pass_by(place)
				var count := life.errand_progress(errand)
				scene.hud.toast(tr("On your round: %s (%d/%d)") % [tr(JournalScreen.PLACES[place]), count[0], count[1]])
	var paid := life.settle()
	for report in paid:
		Audio.play("level_up")
		scene.hud.toast(tr("Errand done: %s") % Discoveries.errand_text(report.errand))
		scene.hud.toast(tr("+%d ryo and a stamp") % report.ryo)
		if report.full:
			scene.hud.toast(tr("All three this tide: one stamp more"))
	if not paid.is_empty():
		_keep()


## Opens the notebook at the page of this tide, as if the board had been copied into it.
func read_board() -> void:
	life.read_board()
	if "board" not in life.state.notes:
		life.state.notes.append("board")
		await scene.say([["", tr("Paper pinned in neat rows, and over it a brass dial whose hand shows how the water stands.")],
			["", tr("A card at the bottom: «Done is done, read or not. A stamp for each, paid on the spot. The harbor office.»")],
			["", tr("You copy it all into the notebook.")]])
	var journal := JournalScreen.new()
	journal.opens_at = "tide"
	scene._open(journal)


## Casts the line from a post and plays whatever takes it.
func fish(number: int) -> void:
	var bite := life.next_bite(number)
	if bite.is_empty():
		scene.say([["", tr("Nothing stirs. This spot has given what it had, until the tide turns.")]])
		return
	var player: Player = scene.player
	var out: Vector3 = FishingSpots.SPOTS[number][1]
	player.model.rotation.y = atan2(-out.x, -out.z)
	var dial := ReelLine.new()
	dial.setup(Tides.fish(bite.fish).pull, hash([life.tide(), number, life.bites_taken(number)]))
	fishing.cast(number, dial, player.global_position + Vector3.UP * 1.05 + out * 0.4)
	var outcome: String = await _play(dial)
	fishing.stow()
	if outcome == "landed":
		var caught := life.land(number)
		var row := Tides.fish(caught.fish)
		Audio.play("level_up" if caught.first else "buy")
		scene.hud.toast(tr("%s, %d cm  +%d ryo") % [tr(row.name), caught.cm, caught.ryo])
		if caught.first:
			scene.hud.toast(tr("New in the fish log, %d of %d  +%d xp") % [life.state.fish.size(), Tides.FISH.size(), caught.xp])
		elif caught.record:
			scene.hud.toast(tr("The longest %s you have landed") % tr(row.name))
		tell(caught)
		_keep()
		if caught.first:
			await scene.say([["", row.desc]])
		if caught.bottle >= 0:
			await scene.say([["", tr("Something else comes up tangled in the line: a bottle, corked, with a note rolled up inside.")], ["", TownLife.RIDDLES[caught.bottle].desc]])
			scene.hud.toast(tr("A riddle to solve: read it again in your notebook"))
	elif outcome != "":
		life.lose(number)
		Audio.play("break" if outcome == "snapped" else "miss")
		scene.hud.toast(tr("The line parted. Let go sooner when it runs.") if outcome == "snapped" else tr("It ran off with all the line. Reel in while it rests."))


## What a report brought besides ryo: things, and a new level.
func tell(report: Dictionary) -> void:
	for one: Dictionary in [report] + report.get("prizes", []):
		for group: String in ["parts", "gadgets", "clothes"]:
			for id: String in one[group]:
				scene.hud.toast(tr("You got: %s") % tr(Game.catalog.get(group)[id].name))
		if one != report and one.ryo > 0:
			scene.hud.toast(tr("And a purse with it: +%d ryo") % one.ryo)
	if report.levels > 0:
		scene.hud.toast(tr("You are now a level %d artisan") % life.state.trainer.level)
		scene.hud.toast(Prizes.arrivals_text(report.arrivals))


func _keep() -> void:
	scene.remember_position()
	Game.autosave()
	Game.changed.emit()


## Opens a game played over the street and waits for it to close: what it closed with.
func _play(game: Control) -> Variant:
	scene._screen = game
	scene._set_busy(true)
	scene._layer.add_child(game)
	var result: Variant = await game.closed
	game.queue_free()
	scene._screen = null
	scene._set_busy(false)
	return result


## Takes out of the ground what the riddle in hand speaks of.
func dig() -> void:
	var number: int = life.state.riddle
	var report := life.dig(number)
	if report.is_empty():
		return
	Audio.play("equip")
	caches.open(number)
	await scene.say([["", tr("The ground gives under your fingers. A hand deep, something rings like tin.")], ["", tr(TownLife.RIDDLES[number].page)]])
	Audio.play("level_up")
	scene.hud.toast(tr("Buried box %d of %d  +%d ryo") % [life.state.caches.size(), TownLife.RIDDLES.size(), report.ryo])
	tell(report)
	_keep()


## The bell under the tower: looked at, and rung once its four hollows are filled.
func try_bell() -> void:
	var state: GameState = life.state
	if state.bell:
		Audio.play("victory")
		bell.ring()
		scene.hud.toast(tr("It carries over the water, as far as the boats"))
		return
	var first := "bell" not in state.notes
	if first:
		state.notes.append("bell")
	if not life.sealed():
		await scene.say([["", tr("A bell on a timber frame, green with salt. Its clapper is tied off with wire gone to rust.")],
			["", tr("Four hollows are cut in the beam: a fish, a spade, an eye and a hand. %d of 4 could be filled.") % _seals_met()],
			["", tr("Whoever hung it wanted it rung by somebody who knows the town. The notebook can keep count.")]])
		if first:
			_keep()
		return
	await scene.say([["", tr("A fish, a spade, an eye, a hand: each hollow takes what you bring it, as if it had been waiting.")],
		["", tr("The rusted wire parts. You take the clapper in both hands.")]])
	var report := life.ring_bell()
	Audio.play("victory")
	bell.ring()
	await scene.say([["", tr("The first stroke shakes the salt off it. The second comes back from the hills. Down on the quay somebody rings a ship's bell in answer.")]])
	scene.hud.toast(tr("The tide bell rings again  +%d ryo  +%d xp") % [report.ryo, report.xp])
	tell(report)
	_keep()


## Board stamps for what the peddler brought this tide.
func barter() -> void:
	var state: GameState = life.state
	var tide := life.tide()
	peddler.man.face(scene.player.global_position)
	if "pedlar" not in state.notes:
		state.notes.append("pedlar")
		await scene.say([[Peddler.NAME, tr("Ryo? Keep it. Ryo buys what shops sell, and I sell what they do not.")],
			[Peddler.NAME, tr("The harbor office stamps a card for every errand done. Bring me those stamps.")],
			[Peddler.NAME, tr("I go where the tide lets me, and some tides I stay home. No use looking for me twice in one place.")]])
	var dealt := false
	while true:
		var list := life.offers()
		var options: Array[String] = []
		for ware in list:
			var label := ware_name(ware)
			options.append(tr("%s (taken)") % label if ware.sold else tr("%s · 1 stamp") % label if int(ware.stamps) == 1 else tr("%s · %d stamps") % [label, ware.stamps])
		options.append(tr("Nothing, thanks"))
		scene._set_busy(true)
		var choice: int = await scene._dialogue.ask(tr("What will it be? Stamps on your card: %d") % state.stamps, options, [], Peddler.NAME)
		scene._set_busy(false)
		if choice < 0 or choice >= list.size():
			break
		if life.tide() != tide:
			await scene.say([[Peddler.NAME, tr("Feel that? The tide has turned, and my cart turns with it. Find me again.")]])
			break
		var ware: Dictionary = list[choice]
		if ware.sold:
			await scene.say([[Peddler.NAME, tr("That one is yours already. Next tide I bring something else.")]])
			continue
		if state.stamps < int(ware.stamps):
			await scene.say([[Peddler.NAME, tr("Not enough stamps for that. The boards always have work.")]])
			continue
		var report := life.trade(choice)
		if report.is_empty():
			break
		dealt = true
		Audio.play("buy")
		match String(ware.group):
			"coins":
				scene.hud.toast(tr("A stamp for a purse  +%d ryo") % report.ryo)
			"bottle":
				await scene.say([[Peddler.NAME, tr("Fished it out myself. Somebody wanted it read.")], ["", tr(TownLife.RIDDLES[state.riddle].desc)]])
				scene.hud.toast(tr("A riddle to solve: read it again in your notebook"))
			_:
				tell(report)
	if dealt:
		_keep()


## What a ware of the peddler is called.
static func ware_name(ware: Dictionary) -> String:
	match String(ware.group):
		"coins":
			return I18n.text("A purse of small coin")
		"bottle":
			return I18n.text("A corked bottle with paper in it")
	return I18n.text(Game.catalog.get(ware.group)[ware.id].name)


## Holds the camera up until it is put away, and tells what the plates were worth.
func photograph() -> void:
	var lens := CameraLens.new()
	lens.setup(scene)
	await _play(lens)
	var paid := 0
	for report in lens.reports:
		paid += report.ryo
		tell(report)
		if not report.prizes.is_empty():
			Audio.play("victory")
	if paid > 0:
		scene.hud.toast(tr("New plates for the album  +%d ryo") % paid)
	if not lens.reports.is_empty():
		_keep()
