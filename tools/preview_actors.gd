extends SceneTree
## Renders contact sheets of every actor to artifacts/actors_*.png. Optional user args filter sheets by name.

const HEARTS: PackedStringArray = ["58d8ff", "ffb03a", "ff7aa8", "8fe36a", "c79bff", "ffe066", "5ff0d0", "ff5a4a"]

var stage: Node3D
var camera: Camera3D
var only: PackedStringArray = []


func _initialize() -> void:
	only = OS.get_cmdline_user_args()
	HumanModel.still = true
	var world := Node3D.new()
	root.add_child(world)
	Toon.add_daylight(world)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	ground.mesh = plane
	ground.material_override = Toon.material(Color("cfe0c0"))
	world.add_child(ground)
	stage = Node3D.new()
	world.add_child(stage)
	camera = Camera3D.new()
	camera.fov = 15.5
	world.add_child(camera)
	await process_frame
	var fams := KarakuriParts.FAMILIES
	for half in 2:
		var group := []
		for i in 4:
			var f := fams[half * 4 + i]
			group.append(_same(f, HEARTS[half * 4 + i]))
		await _sheet("front_%d" % half, group, 162.0)
		await _sheet("back_%d" % half, group, 325.0)
	var mixes := []
	for i in 4:
		var mix := {}
		for s in 5:
			mix[KarakuriParts.SLOTS[s]] = fams[(i * 5 + s * 3 + i * s) % 8]
		mixes.append({"families": mix, "heart": HEARTS[i + 2]})
	await _sheet("mixed", mixes, 155.0)
	var broken := []
	for i in 4:
		var b := _same(fams[[0, 1, 3, 4][i]], HEARTS[i])
		b.broken = [["arm_r"], ["head", "arm_l"], ["legs"], ["torso"]][i]
		broken.append(b)
	await _sheet("broken", broken, 160.0)
	var moves := [["walk", 0.17], ["melee", 0.28], ["melee", 0.46], ["ranged", 0.38], ["guard", 1.0], ["hit", 0.09], ["wind", 0.6], ["defeat", 1.2], ["victory", 0.35]]
	for part in 3:
		var group := []
		for i in 3:
			var m: Array = moves[part * 3 + i]
			var a := _same(fams[(part * 3 + i) % 8], HEARTS[i])
			a.anim = m
			group.append(a)
		await _sheet("anims_%d" % part, group, 125.0)
	var fallen := []
	for f: String in ["kamado", "komainu", "kitsune", "shirasagi"]:
		var a := _same(f, HEARTS[1])
		a.anim = ["defeat", 1.5]
		fallen.append(a)
	await _sheet("defeat", fallen, 125.0)
	# Gameplay distance, where LODs kick in.
	var crowd := []
	for i in 8:
		crowd.append(_same(fams[i], HEARTS[i]))
	await _sheet("far", crowd, 160.0)
	await _sheet("mid", crowd.slice(0, 4) + [people_look()], 160.0)
	root.mesh_lod_threshold = 0.0
	await _sheet("mid_nolod", crowd.slice(0, 4) + [people_look()], 160.0)
	root.mesh_lod_threshold = 1.0
	var people := [
		{"hair": "short", "top": "jacket", "hat": "none", "accessory": "backpack", "hair_color": "4a3328", "top_color": "34508c", "bottom_color": "e9dcc0", "shoes_color": "e2543b", "watch": true},
		{"hair": "ponytail", "top": "haori", "hat": "none", "accessory": "creel", "hair_color": "2b2f52", "top_color": "2f9fa8", "bottom_color": "3c4466", "shoes_color": "8a5a3c", "skin": "f6d7b8", "watch": true},
		{"hair": "spiky", "top": "apron", "hat": "headband", "accessory": "camera", "hair_color": "c4622d", "top_color": "e2543b", "bottom_color": "4b5570", "shoes_color": "6fae58", "skin": "c98d62"},
		{"hair": "long", "top": "uniform", "hat": "none", "accessory": "glasses", "hair_color": "e8dcc8", "top_color": "4a5fa8", "bottom_color": "2d3454", "shoes_color": "34508c", "watch": true},
		{"hair": "bun", "top": "haori", "hat": "straw_hat", "accessory": "scarf", "hair_color": "9a93a8", "top_color": "8f6bb0", "bottom_color": "5d6f5a", "shoes_color": "8a5a3c", "skin": "eec29c"},
		{"hair": "buzz", "top": "jacket", "hat": "cap", "accessory": "none", "hair_color": "2c2424", "top_color": "6fae58", "bottom_color": "4b5570", "shoes_color": "f6ead2", "skin": "8d5a3d"},
	]
	for i in 6:
		people[i] = {"look": people[i]}
	await _sheet("humans_front", people, 160.0, true)
	await _sheet("humans_back", people, 330.0, true)
	var faces := []
	for i: int in [0, 1, 2, 3]:
		faces.append(people[i])
	await _sheet("faces", faces, 165.0, true)
	# What the player sees all day: from behind, over the shoulder camera.
	await _sheet("play_idle", [people[0], _same("tsubame", HEARTS[0]), people[1], _same("kamado", HEARTS[1]), people[2]], 0.0)
	var strolling := []
	for i in 5:
		var a: Dictionary = [people[0], _same("tsubame", HEARTS[0]), people[3], _same("kamado", HEARTS[1]), people[5]][i].duplicate()
		a.anim = ["walk", 0.1 + i * 0.13]
		strolling.append(a)
	await _sheet("play_walk", strolling, 20.0)
	# One slot alone, as the part cards show them.
	for fam: String in ["tsubame", "kamado"]:
		var slots := []
		for slot: String in KarakuriParts.SLOTS:
			var a := _same(fam, HEARTS[0])
			a.only = slot
			slots.append(a)
		await _sheet("slots_" + fam, slots, 155.0)
	# Every arm alone, right ones first: the weapon has to read from its outline.
	for slot: String in ["arm_r", "arm_l"]:
		var arms := []
		for i in 8:
			var a := _same(fams[i], HEARTS[i])
			a.only = slot
			arms.append(a)
		await _sheet("all_" + slot, arms, 140.0 if slot == "arm_r" else 220.0)
	# The companion as the walking camera sees it: from behind, five meters away.
	await _sheet("follow_0", crowd.slice(0, 4), 340.0)
	await _sheet("follow_1", crowd.slice(4, 8), 340.0)
	# Static display figures: every family, then mixes.
	var shown := []
	for i in 8:
		shown.append({"figure": crowd[i].families, "heart": HEARTS[i]})
	await _sheet("figures", shown, 160.0)
	await _sheet("figures_back", shown, 330.0)
	var shown_mixes := []
	for mix: Dictionary in mixes:
		shown_mixes.append({"figure": mix.families, "heart": mix.heart})
	if only.is_empty() or only.has("figures_mixed"): # two hundred robots: minutes
		print("figure, worst of 200 mixes: %d tris" % _heaviest())
	await _sheet("figures_mixed", shown_mixes, 155.0)
	await _sheet("silhouettes", crowd, 162.0)
	for part in 2:
		var town := []
		for i in 6:
			town.append({"look": HumanModel.townsperson(part * 6 + i + 1)})
		await _sheet("town_%d" % part, town, 160.0, true)
	# The five idle postures, seen from the front and from behind.
	for view: Array in [["idles", 165.0], ["idles_back", -15.0], ["idles_side", 80.0]]:
		var waiting := []
		for i in 5:
			waiting.append({"look": people[[5, 0, 5, 2, 3][i]].look, "habit": i})
		await _sheet(view[0], waiting, view[1], true)
	# Every way the player has of standing still, which is what is on screen the longest.
	for view: Array in [["player_front", 165.0], ["player_back", -15.0], ["player_side", 80.0]]:
		var still := []
		for habit: int in [0, 1, 2, 3, 5, 6]:
			still.append({"look": HumanModel.DEFAULT_LOOK.merged({"watch": true}, true), "habit": habit})
		await _sheet(view[0], still, view[1], true)
	var riders := []
	for i in 4:
		riders.append({"look": HumanModel.townsperson([1, 2, 5, 6][i]), "ride": i * 0.25})
	await _sheet("ride", riders, 60.0, true)
	await _sheet("hands", [people[5], _same("tsubame", HEARTS[0]), {"look": HumanModel.townsperson(6)}, _same("kamado", HEARTS[1])], 118.0)
	for distance: int in [5, 8, 12, 18]:
		await _sheet("away_%d" % distance, crowd, 160.0)
	var acting := []
	for i in 6:
		var a: Dictionary = people[(i + 3) % 6].duplicate()
		a.anim = [["walk", 0.2], ["run", 0.12], ["talk", 0.5], ["wave", 0.4], ["cheer", 0.32], ["run", 0.36]][i]
		acting.append(a)
	await _sheet("humans_anims", acting, 130.0, true)
	await _match()
	await _heroes()
	await _hair()
	await _gear()
	await _chronicler()
	await _legend()
	await _stray()
	quit()


## The legendary family: around, beside the rest, one piece at a time on other bodies, its weapons and it in motion.
func _legend() -> void:
	const NAME := "zenith"
	var around := []
	for yaw: float in [180.0, 145.0, 90.0, 0.0]:
		around.append(_same(NAME, "ffd27a").merged({"yaw": yaw}))
	await _sheet("zenith_around", around, 0.0)
	await _sheet("zenith_beside", [_same("shirasagi", HEARTS[3]), _same(NAME, "ffd27a"), _same("silent", HEARTS[7]), _same("tsubame", HEARTS[0])], 160.0)
	var mixed := []
	var hosts: Array[String] = ["tsubame", "kamado", "kitsune", "komainu", "namazu"]
	for i in 5:
		var one := _same(hosts[i], HEARTS[i])
		one.families[["arm_r", "head", "torso", "arm_l", "legs"][i]] = NAME
		mixed.append(one)
	await _sheet("zenith_mixed", mixed.slice(0, 4), 155.0)
	await _sheet("zenith_mixed_2", [mixed[4], mixed[2].merged({"yaw": 330.0}), mixed[1].merged({"yaw": 330.0})], 155.0)
	var slots := []
	for slot: String in KarakuriParts.SLOTS:
		slots.append(_same(NAME, "ffd27a").merged({"only": slot}))
	await _sheet("zenith_slots", slots, 150.0)
	var moving := []
	for move: Array in [["walk", 0.17], ["melee", 0.46], ["ranged", 0.38], ["victory", 0.35]]:
		moving.append(_same(NAME, "ffd27a").merged({"anim": move}))
	await _sheet("zenith_moves", moving, 130.0)
	await _sheet("zenith_figure", [{"figure": _same(NAME, "").families, "heart": "ffd27a"}, {"figure": mixed[0].families, "heart": HEARTS[0]}], 160.0)


## What turns up in the alleys: around, piece by piece, in motion and mixed with other families.
func _stray() -> void:
	const NAME := "nora"
	var around := []
	for yaw: float in [165.0, 205.0, 90.0, 335.0]:
		around.append(_same(NAME, "8fe36a").merged({"yaw": yaw}))
	await _sheet("nora_around", around, 0.0)
	await _sheet("nora_beside", [_same("tsubame", HEARTS[0]), _same(NAME, "8fe36a"), _same("kitsune", HEARTS[2]), _same("hanabi", HEARTS[1])], 160.0)
	var mixed := []
	for i in 4:
		var one := _same(["shirasagi", "komainu", NAME, NAME][i], HEARTS[i])
		for slot: String in [["head", "arm_r"], ["torso", "arm_l"], ["head", "legs"], ["torso", "arm_r"]][i]:
			one.families[slot] = [NAME, NAME, "namazu", "kamado"][i]
		mixed.append(one)
	await _sheet("nora_mixed", mixed, 158.0)
	await _sheet("nora_mixed_back", mixed, 330.0)
	var slots := []
	for slot: String in KarakuriParts.SLOTS:
		slots.append(_same(NAME, "8fe36a").merged({"only": slot}))
	await _sheet("nora_slots", slots, 150.0)
	var moving := []
	for move: Array in [["walk", 0.17], ["melee", 0.46], ["ranged", 0.38], ["guard", 1.0]]:
		moving.append(_same(NAME, "8fe36a").merged({"anim": move}))
	await _sheet("nora_moves", moving, 130.0)
	await _sheet("nora_figure", [{"figure": _same(NAME, "").families, "heart": "8fe36a"}, {"figure": mixed[1].families, "heart": HEARTS[1]}], 160.0)


func people_look() -> Dictionary:
	return {"look": {"hair": "spiky", "hat": "headband", "top": "haori"}}


## The six of the story, in the order of the reference drawing: Tobi, Sora, Luna, the player, Rin and Pipo.
func heroes() -> Array:
	var c := ContentLoader.load_catalog()
	var out := []
	for look: Dictionary in [c.allies.tobi.look, c.rivals.cup_3.look, c.rivals.luna_true.look, HumanModel.START_LOOK.merged({"accessory": "backpack"}), c.allies.rin.look, c.rivals.cup_1.look]:
		out.append({"look": look.merged({"watch": true}, true)})
	return out


func _heroes() -> void:
	var six := heroes()
	await _sheet("heroes", six, 160.0, true)
	await _sheet("heroes_back", six, 335.0, true)
	await _sheet("heroes_side", six, 90.0, true)
	await _sheet("heroes_faces_0", six.slice(0, 3), 168.0, true)
	await _sheet("heroes_faces_1", six.slice(3, 6), 168.0, true)
	var moving := []
	for i in 6:
		moving.append(six[i].merged({"anim": [["wave", 0.5], ["talk", 0.5], ["talk", 0.9], ["walk", 0.2], ["walk", 0.45], ["idle", 0.0]][i], "habit": 1}))
	await _sheet("heroes_moves", moving, 160.0, true)
	await _sheet("heroes_play", six, 0.0)


## Three to a picture, as large as they fit, to lie beside the reference drawings: see tools/compare_people.gd.
func _match() -> void:
	var six := heroes()
	var street := [
		{"look": {"top": "tshirt", "top_color": "b85a34", "bottom_color": "4a4c50", "hair": "spiky", "hair_color": "5a3a24", "hat": "headband", "accent": "34508c", "accessory": "satchel", "shoes": "boots", "shoes_color": "7a5030", "skin": "e0aa7c", "build": "adult", "body": "m", "face": 2}},
		{"look": {"top": "jacket", "top_color": "2c3f66", "pattern": 2, "bottom_color": "3a4456", "hair": "bob", "hair_color": "d6d8de", "shoes_color": "33405c", "skin": "f6d9c2", "build": "young", "body": "f", "face": 4}},
		{"look": {"top": "blazer", "top_color": "6b7a48", "pattern": 1, "accent": "e4d9bf", "bottom_color": "4e3c30", "hair": "parted", "hair_color": "23252c", "accessory": "glasses", "shoes": "loafers", "shoes_color": "6b4a34", "skin": "f3cfae", "build": "adult", "body": "m", "face": 1, "hold": "tablet"}},
		{"look": {"top": "jacket", "top_color": "78bcd0", "bottom": "short", "bottom_color": "2d3038", "hair": "ponytail", "hair_color": "b0522a", "shoes_color": "7c8090", "skin": "f3cbaa", "build": "young", "body": "f", "face": 5}},
		{"look": {"top": "blazer", "top_color": "2a2f48", "pattern": 0, "bottom_color": "43454c", "hair": "parted", "hair_color": "1f2128", "shoes": "loafers", "shoes_color": "2a2a2e", "skin": "f0c8a6", "build": "adult", "body": "m", "face": 4}},
	]
	for half in 2:
		var three := six.slice(half * 3, half * 3 + 3)
		await _sheet("match_front_%d" % half, three, 172.0, true)
		await _sheet("match_back_%d" % half, three, 352.0, true)
		await _sheet("match_street_%d" % half, street.slice(half * 3, half * 3 + 3), 172.0, true)
		await _sheet("match_faces_%d" % half, three, 172.0, true)


## What is worn over the clothes, from close by and on every kind of body: `gear_0_front`... And what the arms do
## in each posture, for the six of the story and four of the town: `pose_0_a`...
func _gear() -> void:
	var six := heroes()
	var town := func(n: int, extra: Dictionary) -> Dictionary: return {"look": HumanModel.townsperson(n).merged(extra, true)}
	var packed := [
		[six[0], six[3], six[1], {"look": {"top": "hoodie", "top_color": "5f9a62", "accessory": "backpack", "body": "m"}}],
		[{"look": {"top": "tshirt", "body": "f", "hair": "bob", "accessory": "backpack", "bottom": "skirt"}}, town.call(2, {"top": "tshirt", "accessory": "backpack"}), town.call(4, {"top": "haori", "accessory": "backpack"}), town.call(3, {"top": "blazer", "build": "sturdy", "girth": 1.17, "accessory": "satchel"})],
		[{"look": {"top": "jacket", "body": "f", "hair": "long", "accessory": "satchel", "bottom": "skirt"}}, town.call(9, {"top": "apron", "accessory": "satchel"}), {"look": {"top": "uniform", "accessory": "backpack", "build": "athletic"}}, {"look": {"top": "blazer", "body": "f", "hair": "bun", "accessory": "backpack", "build": "adult"}}],
		[{"look": {"top": "jacket", "pattern": 2, "hood": true, "accessory": "backpack"}}, town.call(7, {"accessory": "camera"}), town.call(10, {"accessory": "creel"}), town.call(5, {"accessory": "scarf"})],
	]
	for i in packed.size():
		for view: Array in [["front", 150.0], ["left", 262.0], ["back", 22.0]]:
			await _sheet("gear_%d_%s" % [i, view[0]], packed[i], view[1], true)
	var who := [six[0], six[3], six[4], six[5], six[2], six[1].merged({"look": six[1].look.merged({"hold": "none"}, true)}, true),
		town.call(3, {"top": "blazer", "build": "sturdy", "girth": 1.17}), town.call(1, {"top": "tshirt", "bottom": "skirt"}), town.call(4, {}), town.call(8, {"top": "jacket", "build": "athletic"})]
	var moves := [["idle", 2.0, 1], ["idle", 2.0, 2], ["idle", 2.0, 4], ["idle", 2.0, 5], ["idle", 2.0, 6], ["talk", 0.6, 0], ["talk", 1.8, 0], ["idle", 2.0, 0]]
	for i in who.size():
		for half in 2:
			var row := []
			for move: Array in moves.slice(half * 4, half * 4 + 4):
				row.append(who[i].merged({"anim": [move[0], move[1]], "habit": move[2], "yaw": 205.0 if move[2] == 4 else 150.0}))
			await _sheet("pose_%d_%s" % [i, "ab"[half]], row, 150.0, true)
	# Crossed arms and the hand to the chin from the side and from the other shoulder, where an arm in the chest shows.
	for h: int in [2, 6]:
		var four := []
		for p: int in [0, 6, 9, 7]:
			four.append(who[p].merged({"anim": ["idle", 2.0], "habit": h}, true))
		await _sheet("pose_x%d_side" % h, four, 100.0, true)
		await _sheet("pose_x%d_mirror" % h, four, 212.0, true)
	# Collars, lapels and necklines of everything that is worn, from the chest up: `tops_0_front`...
	var worn := [
		[town.call(3, {"top": "blazer", "pattern": 0, "body": "m", "build": "adult"}), town.call(1, {"top": "blazer", "pattern": 0, "body": "f", "build": "adult"}), town.call(3, {"top": "blazer", "pattern": 1, "build": "sturdy", "girth": 1.17}), six[2]],
		[six[3], six[4], town.call(5, {"top": "jacket", "pattern": 2, "body": "f"}), six[5]],
		[six[0], town.call(4, {"top": "uniform", "body": "m"}), town.call(2, {"top": "haori", "body": "m", "accessory": "satchel"}), town.call(6, {"top": "haori", "body": "f", "accessory": "satchel"})],
		[town.call(7, {"top": "apron", "accessory": "satchel"}), six[1], town.call(9, {"top": "tshirt", "body": "f"}), town.call(8, {"top": "jacket", "hood": true, "accessory": "backpack"})],
	]
	for i in worn.size():
		for view: Array in [["front", 158.0], ["side", 240.0], ["back", 20.0]]:
			await _sheet("tops_%d_%s" % [i, view[0]], worn[i], view[1], true)


## Every hairstyle from the front, the side and behind, and the ones that go under a hat: `hair_front_0`...
func _hair() -> void:
	var tones := ["4a3328", "2b2f52", "c4622d", "e8dcc8", "1c1c26", "f2d26b"]
	var heads := []
	for i in HumanHair.STYLES.size():
		var style := HumanHair.STYLES[i]
		var fem := style in ["long", "wavy", "ponytail", "bun", "bob", "braid", "twintails"]
		heads.append({"look": {"hair": style, "hair_color": tones[i % 6], "body": "f" if fem else "m", "top": ["tshirt", "jacket", "uniform"][i % 3], "top_color": ["34508c", "e2543b", "6fae58"][i % 3]}.merged({"streak": "3d8bff"} if style == "wavy" else {})})
	for half in 2:
		for view: Array in [["front", 165.0], ["side", 90.0], ["back", 0.0], ["above", 200.0]]:
			await _sheet("hair_%s_%d" % [view[0], half], heads.slice(half * 6, half * 6 + 6), view[1], true)
	# A braid is the trunk's and its knot the head's: as far as the animations turn and nod a head.
	var turned := []
	for turn: Array in [[Vector3(0, 30, 0), 0.0], [Vector3(0, -30, 0), 0.0], [Vector3(-22, 0, 0), 20.0], [Vector3(13, 26, 0), 110.0], [Vector3(0, -30, 0), 150.0], [Vector3(0, 30, 0), 230.0]]:
		turned.append({"look": {"hair": "braid", "hair_color": "c4622d", "body": "f", "top": "uniform", "top_color": "6fae58"}, "head": turn[0], "yaw": turn[1]})
	await _sheet("hair_turn", turned, 0.0, true)
	var hats := []
	for pair: Array in [["short", "cap"], ["long", "straw_hat"], ["curls", "cap"], ["braid", "straw_hat"], ["bun", "straw_hat"], ["spiky", "headband"], ["ponytail", "cap"], ["bob", "straw_hat"], ["wavy", "headband"], ["twintails", "cap"], ["parted", "straw_hat"], ["buzz", "headband"]]:
		hats.append({"look": {"hair": pair[0], "hat": pair[1], "hair_color": tones[hats.size() % 6], "body": "f" if pair[0] in ["long", "braid", "bun", "ponytail", "bob", "wavy", "twintails"] else "m", "top": "jacket", "top_color": "f2c230"}})
	for half in 2:
		for view: Array in [["front", 165.0], ["side", 90.0], ["back", 0.0]]:
			await _sheet("hats_%s_%d" % [view[0], half], hats.slice(half * 6, half * 6 + 6), view[1], true)


## Luna from every side, and among the people of the street.
func _chronicler() -> void:
	var look: Dictionary = ContentLoader.load_catalog().rivals.luna_true.look.merged({"watch": true}, true)
	var around := []
	for turn: float in [180.0, 145.0, 90.0, 0.0, 215.0]:
		around.append({"look": look, "yaw": turn})
	await _sheet("luna_around", around, 0.0, true)
	await _sheet("luna_faces", [around[0], around[1], around[4], {"look": look, "yaw": 100.0}], 0.0, true)
	var lit: Dictionary = look.merged({"hold": "lantern"})
	await _sheet("luna_moves", [{"look": lit}, {"look": lit, "habit": 3}, {"look": look, "anim": ["talk", 0.5]}, {"look": look, "habit": 5}, {"look": look, "habit": 6}, {"look": look, "anim": ["wave", 0.4]}], 150.0, true)
	var crowd := []
	for i in 6:
		crowd.append({"look": look if i == 3 else HumanModel.townsperson(i + 1)})
	await _sheet("luna_crowd", crowd, 160.0, true)


func _same(family: String, heart: String) -> Dictionary:
	var out := {}
	for s in KarakuriParts.SLOTS:
		out[s] = family
	return {"families": out, "heart": heart}


func _sheet(title: String, group: Array, yaw: float, tall := false) -> void:
	if not only.is_empty() and not only.has(title):
		return
	for child in stage.get_children():
		child.free()
	var gap := 0.66 if tall else (0.88 if group.size() < 5 else 0.62)
	if title == "silhouettes":
		gap = 0.95
	if title.begins_with("anims"):
		gap = 0.95
	var labels := PackedStringArray()
	for i in group.size():
		var spec: Dictionary = group[i]
		if spec.has("ride"):
			var rider: Node3D = load("res://src/presentation/explore/cyclist.gd").new()
			stage.add_child(rider)
			rider.setup(spec.look, PackedVector3Array(), [Color("2c7f88"), Color("e2543b"), Color("dfe5f1"), Color("34508c")][i])
			rider.set_process(false)
			rider.model.set_process(false)
			rider.model.snap("ride", 0.0)
			rider.model.stride = TAU * float(spec.ride)
			rider.model.snap("ride", 0.0)
			rider._crank.rotation.x = -rider.model.stride
			rider.position.x = (i - 1.5) * 1.35
			rider.rotation_degrees.y = [90.0, 70.0, 25.0, 200.0][i]
			labels.append("%d draws" % (rider.model.draw_calls() + 8))
			continue
		if spec.has("figure"):
			var still := MeshInstance3D.new()
			still.mesh = KarakuriModel.figure(spec.figure, Color(spec.heart))
			still.material_override = Toon.material(Color.WHITE, KarakuriModel.FIGURE)
			stage.add_child(still)
			still.position.x = (i - (group.size() - 1) * 0.5) * gap
			still.rotation_degrees.y = yaw
			labels.append("%d tris" % (still.mesh.surface_get_array_index_len(0) / 3))
			continue
		var actor: ActorRig
		var started := Time.get_ticks_usec()
		if spec.has("families"):
			var k := KarakuriModel.new()
			k.build(spec.families, Color(spec.heart))
			for slot: String in spec.get("broken", []):
				k.set_broken(slot, true)
			if spec.has("only"):
				for slot: String in KarakuriParts.SLOTS:
					for node: MeshInstance3D in k._meshes[slot]:
						node.visible = slot == spec.only
				if title.begins_with("all_"):
					k._eyes.hide()
					k._heart.hide()
			actor = k
		else:
			var h := HumanModel.new()
			h.habit = spec.get("habit", 0)
			h.build(spec.look)
			actor = h
		labels.append("%d draws/%d tris/%.0f ms" % [actor.draw_calls(), _triangles(actor), (Time.get_ticks_usec() - started) / 1000.0])
		stage.add_child(actor)
		actor.position.x = (i - (group.size() - 1) * 0.5) * gap
		actor.rotation_degrees.y = spec.get("yaw", yaw)
		actor.set_process(false)
		var move: Array = spec.get("anim", ["idle", 0.0])
		actor.snap(move[0], move[1])
		if spec.has("head"):
			actor.joints.head.rotation_degrees = spec.head
	var mid := 0.82 if tall else 0.68
	camera.look_at_from_position(Vector3(0, mid + 0.75, 7.6 if not tall else 8.4), Vector3(0, mid, 0))
	if title in ["faces", "luna_faces"]:
		for i in group.size():
			stage.get_child(i).position.x = (i - 1.5) * 0.46
		camera.look_at_from_position(Vector3(0, 1.5, 3.6), Vector3(0, 1.38, 0))
	if title.begins_with("heroes_faces"):
		for i in group.size():
			var one: ActorRig = stage.get_child(i)
			one.position.x = (i - 1.0) * 0.52
			one.position.y = 1.5 - (one._world(one.joints.head) * Vector3(0, 0.12, 0)).y
		camera.look_at_from_position(Vector3(0, 1.53, 3.3), Vector3(0, 1.47, 0))
	if title.begins_with("match_"):
		var close := title.begins_with("match_faces")
		var wide := 2.0 * tan(deg_to_rad(camera.fov * 0.5)) * (1.35 if close else 6.7) * 16.0 / 9.0 / 3.0 # a third of the picture each
		for i in group.size():
			var one: ActorRig = stage.get_child(i)
			one.position.x = (i - 1.0) * wide
			if close:
				one.position.y = 1.5 - (one._world(one.joints.head) * Vector3(0, 0.12, 0)).y
				one.position.z -= (one._world(one.joints.head).origin).z
		if close:
			camera.look_at_from_position(Vector3(0, 1.5, 1.35), Vector3(0, 1.5, 0))
		else:
			camera.look_at_from_position(Vector3(0, 1.0, 6.7), Vector3(0, 0.86, 0))
	if title.begins_with("hair_") or title.begins_with("hats_"):
		for i in group.size():
			var one: ActorRig = stage.get_child(i)
			one.position.x = (i - 2.5) * 0.4
			one.position.y = 1.5 - (one._world(one.joints.head) * Vector3(0, 0.12, 0)).y
		if title.begins_with("hair_above"):
			camera.look_at_from_position(Vector3(0, 3.2, 4.6), Vector3(0, 1.56, 0))
		else:
			camera.look_at_from_position(Vector3(0, 1.5, 4.95), Vector3(0, 1.45, 0))
	if title.begins_with("tops_"):
		for i in group.size():
			var one: ActorRig = stage.get_child(i)
			one.position.x = (i - 1.5) * 0.6
			one.position.y = 1.38 - (one._world(one.joints.head) * Vector3.ZERO).y
		camera.look_at_from_position(Vector3(0, 1.42, 5.0), Vector3(0, 1.24, 0))
	if title.begins_with("gear_") or title.begins_with("pose_"):
		for i in group.size():
			stage.get_child(i).position.x = (i - 1.5) * 0.62
		camera.look_at_from_position(Vector3(0, 1.38, 5.3), Vector3(0, 1.06, 0))
	if title == "ride":
		camera.look_at_from_position(Vector3(0, 1.5, 11.5), Vector3(0, 0.85, 0))
	if title == "hands":
		# Every actor moved so that its right hand sits in a row in front of the camera.
		for i in group.size():
			var one: ActorRig = stage.get_child(i)
			var hand: Vector3 = one._world(one.joints.fore_r) * Vector3(0, -0.13, 0)
			one.position += Vector3((i - 1.5) * 0.46, 1.0, 0) - hand
			one.position.z -= 0.0
		camera.look_at_from_position(Vector3(0, 1.05, 3.2), Vector3(0, 1.0, 0))
	if title.begins_with("away"):
		# Walking camera at a given distance.
		var meters := title.trim_prefix("away_").to_float()
		camera.fov = 62.0
		camera.look_at_from_position(Vector3(0, 1.6, meters), Vector3(0, 0.7, 0))
	if title.begins_with("all_"):
		camera.look_at_from_position(Vector3(0, 0.9, 11.5), Vector3(0, 0.6, 0))
	if title.begins_with("follow"):
		camera.fov = 62.0
		camera.look_at_from_position(Vector3(0, 1.7, 5.0), Vector3(0, 0.75, 0))
	if title.begins_with("mid"):
		camera.look_at_from_position(Vector3(0, 2.2, 12), Vector3(0, 0.7, 0))
	if title == "far":
		camera.look_at_from_position(Vector3(0, 6, 26), Vector3(0, 0.6, 0))
	if title.begins_with("play") or title == "heroes_play":
		camera.fov = 62.0
		camera.look_at_from_position(Vector3(0, 1.55, 0) + Vector3(0, sin(0.22), cos(0.22)) * 4.6, Vector3(0, 1.55, 0))
	if title == "silhouettes":
		var black := StandardMaterial3D.new()
		black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		black.albedo_color = Color.BLACK
		for node: MeshInstance3D in stage.find_children("*", "MeshInstance3D", true, false):
			node.material_override = black
		camera.look_at_from_position(Vector3(0, 0.9, 17), Vector3(0, 0.5, 0))
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var shot := root.get_texture().get_image()
	if title.begins_with("play") or title == "heroes_play":
		# Middle of the frame at its real size.
		shot = shot.get_region(Rect2i(400, 380, 800, 340))
	if title.begins_with("follow"):
		# As many pixels per robot as in play, where the frame is 1920 high.
		shot = shot.get_region(Rect2i(400, 300, 800, 300))
		shot.resize(1600, 600, Image.INTERPOLATE_LANCZOS)
	if title.begins_with("away"):
		# Real pixels around the group, enlarged for looking at.
		var span := int(4800.0 / title.trim_prefix("away_").to_float())
		shot = shot.get_region(Rect2i(800 - span / 2, 450 - span / 8, span, span * 3 / 8))
		shot.resize(1600, 600, Image.INTERPOLATE_NEAREST)
	shot.save_png("res://artifacts/actors_%s.png" % title)
	camera.fov = 15.5
	print(title, " ", root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME), " prims: ", ", ".join(labels))


func _triangles(actor: Node3D) -> int:
	var total := 0
	for node: MeshInstance3D in actor.find_children("*", "MeshInstance3D", true, false):
		for i in node.mesh.get_surface_count():
			total += node.mesh.surface_get_array_index_len(i) / 3
	return total


## Triangles of the heaviest static figure among random builds.
func _heaviest() -> int:
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	var worst := 0
	for i in 200:
		var mix := {}
		for slot in KarakuriParts.SLOTS:
			mix[slot] = KarakuriParts.FAMILIES[dice.randi() % 8]
		worst = maxi(worst, KarakuriModel.figure(mix, Color.WHITE).surface_get_array_index_len(0) / 3)
	return worst
