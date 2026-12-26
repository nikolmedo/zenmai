class_name PosterHunt
extends StreetFinds
## Old posters of the High Tide Cup, forgotten on the walls of back alleys. Each has its own print.

## Middle of the paper on its wall, and the way the wall faces. Saved by number: only ever add at the end.
const SPOTS: Array[Array] = [
	[Vector3(-89.25, 1.6, -16.0), Vector3.FORWARD], [Vector3(1.12, 1.6, -57.25), Vector3.LEFT],
	[Vector3(-30.75, 1.6, 42.0), Vector3.BACK], [Vector3(-39.25, 1.6, 16.0), Vector3.BACK],
	[Vector3(27.75, 1.6, -16.0), Vector3.FORWARD], [Vector3(96.0, 1.6, 50.75), Vector3.LEFT],
	[Vector3(-44.0, 1.6, -48.25), Vector3.RIGHT], [Vector3(-96.77, 1.6, 22.25), Vector3.LEFT],
	[Vector3(-4.25, 1.6, 58.03), Vector3.BACK], [Vector3(8.75, 1.6, -21.0), Vector3.BACK],
	[Vector3(21.12, 1.6, 12.25), Vector3.LEFT], [Vector3(61.75, 1.6, 29.5), Vector3.FORWARD],
]
## What each of them says to whoever reads it.
const NOTES: Array[String] = [
	"The very first Cup. One ring, one rope, and admission was a fish.",
	"The year it rained so hard they dueled from boats.",
	"Round two: Aya of Three Chimes against a florist. Someone penciled in: \"The florist won.\"",
	"The champion, a baker, winds the Great Clock with flour on both hands.",
	"The stadium had no roof yet. Nor walls. It was a field with ambition.",
	"Misprinted: \"High Tide Cap\". Collectors fight over this one.",
	"The final went on from lunch to supper. Both corners were served soup.",
	"Someone drew a moustache on the champion. It suits her.",
	"\"No umbrellas in the trophy, please.\" So it was already going on back then.",
	"The last Cup before 11:11. The corner is worn from being touched.",
	"Paid for by Perpetua. Their name is bigger than the Cup.",
	"It announces next year's Cup. Whoever printed it is an optimist.",
]
const PAPER := Vector2(0.92, 1.24)
## Paper, sky and ink of each print.
const PRINTS: Array[Array] = [
	["f3e3c0", "e2543b", "2b3550"], ["dfe8e6", "2f8fa8", "1f2f4a"], ["f6e6c8", "2f9f8c", "7a1f2e"], ["f7ead0", "f0a63c", "5a3424"],
	["efe6cf", "7fae58", "2b3550"], ["f6dfd0", "e07a9a", "3a2a5a"], ["f3e3c0", "8a5ab0", "2b2440"], ["f8ecd2", "f28a34", "34405c"],
	["e8ecdf", "3f6fae", "22304a"], ["e9dcc0", "4a5064", "c9984a"], ["f4f4f0", "c8d4e0", "e2543b"], ["fbf3da", "ffc23c", "1b6f7c"],
]
## Motifs in strokes, within a square of side 2: wave, wind-up key, lighthouse, fish, bolt and gear.
const MOTIFS: Array[Array] = [
	[[-1.0, -0.1, -0.5, 0.35, 0.0, -0.1, 0.5, 0.35, 1.0, -0.1], [-1.0, -0.6, -0.5, -0.15, 0.0, -0.6, 0.5, -0.15, 1.0, -0.6]],
	[[0.0, -0.9, 0.0, 0.1, -0.8, 0.15, -0.8, 0.8, 0.0, 0.1, 0.8, 0.8, 0.8, 0.15, 0.0, 0.1]],
	[[-0.45, -0.9, -0.25, 0.4, 0.25, 0.4, 0.45, -0.9, -0.45, -0.9], [-0.35, 0.4, -0.35, 0.75, 0.0, 1.0, 0.35, 0.75, 0.35, 0.4], [0.5, 0.6, 1.0, 0.8], [0.5, 0.5, 1.0, 0.4]],
	[[-0.9, 0.0, -0.3, 0.5, 0.4, 0.25, 0.9, 0.55, 0.9, -0.55, 0.4, -0.25, -0.3, -0.5, -0.9, 0.0]],
	[[0.3, 1.0, -0.5, -0.05, 0.4, 0.05, -0.3, -1.0]],
	[[0.9, 0.0, 0.64, 0.64, 0.0, 0.9, -0.64, 0.64, -0.9, 0.0, -0.64, -0.64, 0.0, -0.9, 0.64, -0.64, 0.9, 0.0], [0.35, 0.0, 0.0, 0.35, -0.35, 0.0, 0.0, -0.35, 0.35, 0.0]],
]


func setup(found: Array) -> void:
	for i in SPOTS.size():
		if i in found:
			continue
		var node := _show(print_of(i), _facing(SPOTS[i][0], SPOTS[i][1]))
		node.rotate_object_local(Vector3.BACK, deg_to_rad([-2.5, 1.5, 3.0, -1.0][i % 4]))
		var title := Label3D.new()
		title.text = "HIGH TIDE CAP" if i == 5 else "HIGH TIDE CUP" # the names on the walls of the town are its own
		title.font = UiTheme.heading_font()
		title.font_size = 48
		var wide := title.font.get_string_size(tr(title.text), HORIZONTAL_ALIGNMENT_LEFT, -1, title.font_size).x
		title.pixel_size = minf(0.0021, PAPER.x * 0.88 / wide) # some languages take more room
		title.outline_size = 0
		title.modulate = Color(PRINTS[i][2])
		title.position = Vector3(0, 0.49, -0.022)
		title.rotation.y = PI
		title.visibility_range_end = 25.0
		node.add_child(title)
		_things[i] = node


func hand(number: int) -> Vector3:
	return SPOTS[number][0] - Vector3.UP * 0.6


func sign_place(number: int) -> Vector3:
	return SPOTS[number][0] + Vector3.UP * 0.95


func _open(number: int, from: Vector3) -> bool:
	return (from - SPOTS[number][0] as Vector3).dot(SPOTS[number][1]) > 0.0


## Comes off the wall and flutters into the hand.
func take(number: int) -> void:
	var node: Node3D = _things[number]
	_things.erase(number)
	var tween := node.create_tween().set_parallel()
	tween.tween_property(node, "position", node.position + node.basis.z * -0.45 + Vector3.DOWN * 0.35, 0.4).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "rotation:z", node.rotation.z + 0.7, 0.4)
	tween.tween_property(node, "scale", Vector3.ONE * 0.02, 0.2).set_delay(0.28)
	tween.chain().tween_callback(node.queue_free)


## Sheet of paper with a sky, a rising sun, the sea and one motif over it, held by four bits of tape.
static func print_of(number: int) -> CityMesh:
	var k := CityMesh.new()
	k.kind = CityMesh.PLAIN
	var paper := Color(PRINTS[number][0])
	var sky := Color(PRINTS[number][1])
	var ink := Color(PRINTS[number][2])
	k.box(Transform3D.IDENTITY, 0, -PAPER.y / 2, -0.008, PAPER.x, PAPER.y, 0.012, paper)
	_sheet(k, Rect2(-0.4, -0.42, 0.8, 0.8), -0.016, sky)
	var sun := paper.lerp(Color.WHITE, 0.3)
	for i in 20:
		var a := Vector2.from_angle(TAU * i / 20) * 0.27
		var b := Vector2.from_angle(TAU * (i + 1) / 20) * 0.27
		k.tri(Vector3(0, 0.02, -0.018), Vector3(b.x, b.y + 0.02, -0.018), Vector3(a.x, a.y + 0.02, -0.018), sun)
	for row in 2:
		_sheet(k, Rect2(-0.4, -0.42, 0.8, 0.13 - row * 0.06), -0.019 - row * 0.001, sky.lerp(ink, 0.45 + row * 0.4))
	for line: Array in MOTIFS[number % MOTIFS.size()]:
		for i in range(0, line.size() - 2, 2):
			var a := Vector3(line[i] * 0.21, line[i + 1] * 0.21 + 0.02, -0.023)
			var b := Vector3(line[i + 2] * 0.21, line[i + 3] * 0.21 + 0.02, -0.023)
			k.strut(a, b, 0.035, 0.006, ink, Vector3.FORWARD)
	# The edition, in tally marks along the foot, as they were printed before anybody agreed on the numbers.
	for i in number + 1:
		_sheet(k, Rect2(-0.38 + i * 0.045 + (i / 5) * 0.03, -0.56, 0.016, 0.085), -0.017, ink)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			_sheet(k, Rect2(x * 0.42 - 0.07, y * 0.58 - 0.04, 0.14, 0.08), -0.021, Color("e8d9a0"))
	return k


static func _sheet(k: CityMesh, at: Rect2, z: float, tint: Color) -> void:
	var a := at.position
	var b := at.end
	k.quad(Vector3(b.x, a.y, z), Vector3(a.x, a.y, z), Vector3(a.x, b.y, z), Vector3(b.x, b.y, z), tint)
