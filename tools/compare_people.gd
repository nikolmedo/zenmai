extends SceneTree
## Puts people of the game beside the reference drawings, each pair at the same height, in artifacts/compare_*.png.
## The drawings are not in the repository: leave them in artifacts/ref/ as 1.jpg (the six from the front), 2.jpg (from
## behind) and 3.jpg (five of the street). First: tools/preview_actors.gd -- match_front_0 match_front_1 match_back_0
## match_back_1 match_street_0 match_street_1 match_faces_0 match_faces_1; then this one, headless.

const TALL := 880
## Where each person stands in the drawings.
const DRAWN := {
	"match_front_0": ["1", [Rect2i(265, 255, 335, 805), Rect2i(560, 365, 220, 700), Rect2i(745, 305, 295, 765)]],
	"match_front_1": ["1", [Rect2i(1035, 310, 245, 775), Rect2i(1265, 345, 285, 725), Rect2i(1510, 275, 275, 810)]],
	"match_back_0": ["2", [Rect2i(295, 260, 335, 795), Rect2i(580, 365, 220, 695), Rect2i(805, 305, 235, 760)]],
	"match_back_1": ["2", [Rect2i(1035, 310, 245, 760), Rect2i(1270, 345, 280, 725), Rect2i(1510, 275, 275, 810)]],
	"match_street_0": ["3", [Rect2i(255, 180, 330, 880), Rect2i(560, 210, 250, 850), Rect2i(885, 180, 290, 870)]],
	"match_street_1": ["3", [Rect2i(1165, 225, 370, 820), Rect2i(1510, 165, 275, 915)]],
	"match_faces_0": ["1", [Rect2i(385, 260, 150, 170), Rect2i(600, 370, 140, 160), Rect2i(840, 310, 180, 175)]],
	"match_faces_1": ["1", [Rect2i(1070, 310, 160, 170), Rect2i(1330, 350, 160, 170), Rect2i(1565, 275, 160, 175)]],
}


func _initialize() -> void:
	var only := OS.get_cmdline_user_args()
	for title: String in DRAWN:
		if not only.is_empty() and not only.has(title):
			continue
		var shot := Image.load_from_file("artifacts/actors_%s.png" % title)
		var drawing := Image.load_from_file("artifacts/ref/%s.jpg" % DRAWN[title][0])
		if shot == null or drawing == null:
			continue
		var spots: Array = DRAWN[title][1]
		var each := shot.get_width() / 3
		var parts: Array[Image] = []
		for i in spots.size():
			var drawn := drawing.get_region(spots[i])
			drawn.resize(drawn.get_width() * TALL / drawn.get_height(), TALL, Image.INTERPOLATE_LANCZOS)
			var made := shot.get_region(Rect2i(i * each + 60, 0, each - 120, shot.get_height()))
			made.resize(made.get_width() * TALL / made.get_height(), TALL, Image.INTERPOLATE_LANCZOS)
			for part: Image in [drawn, made]:
				part.convert(Image.FORMAT_RGB8)
				parts.append(part)
		var wide := 0
		for part in parts:
			wide += part.get_width() + 6
		var sheet := Image.create_empty(wide, TALL, false, Image.FORMAT_RGB8)
		var x := 0
		for part in parts:
			sheet.blit_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i(x, 0))
			x += part.get_width() + 6
		sheet.save_png("artifacts/compare_%s.png" % title.trim_prefix("match_"))
	quit()
