extends SceneTree
## Writes the faces of the six of the story as the code draws them, to paint over by hand.
##   tools/godot.sh --headless --path . --script res://tools/face_templates.gd
## For each of them, in artifacts/faces/:
##   <name>.png        the drawn face on a clear ground: the layer to paint on, saved as assets/faces/<name>.png
##   <name>_guide.png  the same on the skin, with the edge of the head and the lines of the eyes, nose and mouth:
##                     a layer to look at, never to save into the face
## The picture is laid flat on the front of the head: SPAN metres each way, the chin at the bottom, and the cheeks
## turn away towards its edges, so what is painted near the outline is seen stretched.

const OUT := "res://artifacts/faces"
const SIDE := 1024
const LINE := Color("2f6fd0")


func _init() -> void:
	var c := ContentLoader.load_catalog()
	var looks := {"tobi": c.allies.tobi.look, "sora": c.rivals.cup_3.look, "luna": c.rivals.luna_true.look,
		"hero": HumanModel.START_LOOK, "rin": c.allies.rin.look, "pipo": c.rivals.cup_1.look}
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for name: String in looks:
		var look := HumanModel.complete(looks[name])
		if HumanFace.painted_name(look) != name:
			push_error("%s is not who HumanFace.painted_name takes this look for" % name)
			continue
		var face := HumanFace.drawn(look)
		face.clear_mipmaps()
		face.resize(SIDE, SIDE, Image.INTERPOLATE_LANCZOS)
		face.save_png("%s/%s.png" % [OUT, name])
		_guide(look, face).save_png("%s/%s_guide.png" % [OUT, name])
		print("face %s -> %s/%s.png" % [name, OUT, name])
	quit()


## The face on its skin, with what the painter cannot see on a clear ground: where the head ends and where the
## features are.
func _guide(look: Dictionary, face: Image) -> Image:
	var skin := Color(look.skin)
	var img := Image.create_empty(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.5, 0.5, 0.5))
	var fem: bool = look.body == "f" and look.build != "child"
	var grown: bool = look.build in ["adult", "sturdy", "athletic", "elder"]
	var jaw: float = HumanParts.FACES[look.face][3] * (0.94 if fem else 1.0) * (1.04 if grown and not fem else 1.0)
	var scale := SIDE / HumanFace.SPAN.x
	var top: float = HumanParts.SKULL[HumanParts.SKULL.size() - 1][0]
	# The head as seen from the front, row by row of the picture.
	for py in SIDE:
		var y := (1.0 - (py + 0.5) / SIDE) * HumanFace.SPAN.y
		if y < 0.0 or y > top:
			continue
		var half := _half(y, jaw, fem) * scale
		for px in range(maxi(int(SIDE * 0.5 - half), 0), mini(int(SIDE * 0.5 + half) + 1, SIDE)):
			img.set_pixel(px, py, skin)
	img.blend_rect(face, Rect2i(0, 0, SIDE, SIDE), Vector2i.ZERO)
	for y: float in [HumanFace.EYE_Y, HumanFace.NOSE_Y, HumanFace.MOUTH_Y]:
		var py := int((1.0 - y / HumanFace.SPAN.y) * SIDE)
		for px in range(0, SIDE, 6):
			img.set_pixel(px, py, LINE)
	for x: float in [-HumanFace.EYE_X, 0.0, HumanFace.EYE_X]:
		var px := int((0.5 + x / HumanFace.SPAN.x) * SIDE)
		for py in range(0, SIDE, 6):
			img.set_pixel(px, py, LINE)
	return img


## Half the width of the head at a height, as HumanParts._face shapes it.
func _half(y: float, jaw: float, fem: bool) -> float:
	var rows: Array = HumanParts.SKULL
	for i in range(1, rows.size()):
		if y <= rows[i][0]:
			var t: float = inverse_lerp(rows[i - 1][0], rows[i][0], y)
			var wide: float = lerpf(rows[i - 1][1], rows[i][1], t)
			return wide * lerpf(1.0, jaw, 1.0 - smoothstep(0.02, 0.10, y)) * (0.965 if fem else 1.0)
	return 0.0
