extends SceneTree
## Sculpts the folds that people's clothes wear and writes them to assets/cloth/folds.png, a tile without edges:
## tools/shot.sh res://tools/bake_cloth.gd, then an import. Folds run along x. Red and green keep how steep the cloth is
## along and across them (STEEP, the same number as in human.gdshader), blue how high it stands.
const SIZE := 512
const STEEP := 64.0
const SEED := 1111


func _initialize() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = SEED
	var high := PackedFloat32Array()
	high.resize(SIZE * SIZE)
	# Few long soft folds that carry the light, and some short ones between them. More than this and cloth looks slept in.
	for i in 13:
		_fold(high, dice, Vector2(0.45, 0.95), Vector2(0.030, 0.048), Vector2(0.55, 1.0))
	for i in 12:
		_fold(high, dice, Vector2(0.22, 0.45), Vector2(0.018, 0.028), Vector2(0.25, 0.50))
	var picture := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	for y in SIZE:
		for x in SIZE:
			var along := (high[y * SIZE + (x + 1) % SIZE] - high[y * SIZE + (x + SIZE - 1) % SIZE]) * 0.5 * SIZE
			var across := (high[((y + 1) % SIZE) * SIZE + x] - high[((y + SIZE - 1) % SIZE) * SIZE + x]) * 0.5 * SIZE
			picture.set_pixel(x, y, Color(along / STEEP * 0.5 + 0.5, across / STEEP * 0.5 + 0.5, high[y * SIZE + x]))
	picture.save_png("res://assets/cloth/folds.png")
	quit()


## One fold: a ridge that swells and dies away, steep on one side and falling softly on the other.
func _fold(high: PackedFloat32Array, dice: RandomNumberGenerator, lengths: Vector2, widths: Vector2, heights: Vector2) -> void:
	var from := Vector2(dice.randf(), dice.randf())
	var length := dice.randf_range(lengths.x, lengths.y)
	var width := dice.randf_range(widths.x, widths.y)
	var height := dice.randf_range(heights.x, heights.y)
	var slant := dice.randf_range(-0.16, 0.16)
	var bend := dice.randf_range(-0.10, 0.10)
	var steep_above := dice.randf() < 0.5
	var columns := int(length * SIZE)
	for i in columns:
		var t := (i + 0.5) / columns
		var swell := pow(sin(t * PI), 0.75)
		var wide := width * lerpf(0.45, 1.0, swell)
		var middle := from.y + slant * t + bend * sin(t * PI)
		var x := posmod(int(from.x * SIZE) + i, SIZE)
		var reach := int(wide * 5.0 * SIZE)
		for j in range(-reach, reach + 1):
			var row := int(floor(middle * SIZE)) + j
			var off := (row + 0.5) / SIZE - middle
			var side := wide * (0.62 if (off < 0.0) == steep_above else 1.75)
			var h := height * swell * exp(-pow(absf(off) / side, 1.7))
			var at := posmod(row, SIZE) * SIZE + x
			high[at] = high[at] + h - high[at] * h
