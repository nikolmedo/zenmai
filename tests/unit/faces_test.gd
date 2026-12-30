extends TestCase
## Whose face may be painted by hand, and what becomes of the picture on its way to the head.

const DIR := "user://faces_test"


func _look(given: Dictionary) -> Dictionary:
	return HumanModel.complete(given)


func test_the_six_of_the_story_have_a_painted_face_and_nobody_else() -> void:
	equal(HumanFace.painted_name(_look(catalog.allies.tobi.look)), "tobi", "Tobi")
	equal(HumanFace.painted_name(_look(catalog.allies.rin.look)), "rin", "Rin")
	equal(HumanFace.painted_name(_look(catalog.rivals.rin_true.look)), "rin", "Rin as a rival")
	equal(HumanFace.painted_name(_look(catalog.rivals.luna_true.look)), "luna", "Luna")
	equal(HumanFace.painted_name(_look(catalog.rivals.cup_3.look)), "sora", "Sora")
	equal(HumanFace.painted_name(_look(catalog.rivals.cup_1.look)), "pipo", "Pipo")
	equal(HumanFace.painted_name(_look(HumanModel.START_LOOK)), HumanFace.HERO, "the look a new game starts with")
	equal(HumanFace.painted_name(_look(HumanModel.START_LOOK.merged({"skin": "9a6444"}, true))), "", "another skin")
	equal(HumanFace.painted_name(_look(HumanModel.START_LOOK.merged({"body": "f"}, true))), "", "another body")
	for i in 400:
		equal(HumanFace.painted_name(_look(HumanModel.townsperson(i))), "", "townsperson %d" % i)
	for id: String in catalog.rivals:
		if id.begins_with("street_"):
			equal(HumanFace.painted_name(_look(catalog.rivals[id].look)), "", id)


func test_a_painted_face_is_brought_to_a_square_with_skin_under_what_is_clear() -> void:
	var look := _look(catalog.allies.tobi.look)
	var given := Image.create_empty(96, 64, false, Image.FORMAT_RGBA8)
	given.fill(Color(0, 0, 0, 0)) # clear and black, as a painting program leaves it
	given.fill_rect(Rect2i(40, 24, 16, 16), Color(1, 0, 0, 1))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var path := "%s/tobi.png" % DIR
	given.save_png(path)
	HumanFace.painted_dir = DIR
	var img := HumanFace.painted(look)
	var none := HumanFace.painted(_look(catalog.allies.rin.look))
	HumanFace.painted_dir = HumanFace.PAINTED_DIR
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	check(img != null, "the picture beside the game is found")
	check(none == null, "whoever has no picture keeps the drawn face")
	if img == null:
		return
	equal(img.get_size(), Vector2i(96, 96), "square, as large as its longer side")
	check(img.has_mipmaps(), "with its smaller copies")
	var red := img.get_pixel(48, 48)
	check(red.a > 0.99 and red.r > 0.9 and red.g < 0.1, "what was painted is kept: %s" % red)
	var clear := img.get_pixel(2, 2)
	var skin := Color(look.skin)
	check(clear.a < 0.01 and absf(clear.r - skin.r) < 0.01 and absf(clear.b - skin.b) < 0.01, "clear pixels carry the skin: %s" % clear)


func test_every_picture_in_the_folder_belongs_to_somebody() -> void:
	var known: Array = HumanFace.PAINTED.values() + [HumanFace.HERO]
	var dir := DirAccess.open(HumanFace.PAINTED_DIR)
	check(dir != null, "%s exists" % HumanFace.PAINTED_DIR)
	if dir == null:
		return
	for file in dir.get_files():
		if file.get_extension() == "png":
			check(file.get_basename() in known, "%s/%s is nobody's face: the names are %s" % [HumanFace.PAINTED_DIR, file, known])
