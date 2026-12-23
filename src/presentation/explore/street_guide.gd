class_name StreetGuide
extends RefCounted
## Finds the way on foot between two places, on a grid laid over the shapes of the city map.

const CELL := 2.0
const BLOCKED := ["building", "water"]

var _grid := AStarGrid2D.new()


## Shapes are painted in order of importance: a bridge (road) opens the water, a building closes everything.
## Limits are invisible walls (pairs of points) and close the cells they cross.
func setup(shapes: Array, limits: Array = []) -> void:
	var area := Rect2()
	for shape in shapes:
		area = shape.rect if area.size == Vector2.ZERO else area.merge(shape.rect)
	_grid.region = Rect2i(Vector2i((area.position / CELL).floor()), Vector2i((area.size / CELL).ceil()) + Vector2i.ONE)
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.offset = Vector2(CELL, CELL) * 0.5
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	for kind in ["water", "road", "building"]:
		for shape in shapes:
			if shape.kind != kind:
				continue
			# Only roads need their whole cell: a wall counts as soon as it touches the middle.
			var from := Vector2i((shape.rect.position / CELL).round())
			var to := Vector2i((shape.rect.end / CELL).round())
			if kind == "building": # walking along the walls is possible, but the open street is better
				_grid.fill_weight_scale_region(Rect2i(from, to - from).grow(1).intersection(_grid.region), 3.0)
			_grid.fill_solid_region(Rect2i(from, to - from).intersection(_grid.region), kind in BLOCKED)
	for limit in limits:
		var steps := ceili(limit[0].distance_to(limit[1]) / (CELL * 0.25))
		for i in steps + 1:
			var cell := Vector2i((limit[0].lerp(limit[1], float(i) / maxi(steps, 1)) / CELL).floor())
			if _grid.is_in_boundsv(cell):
				_grid.set_point_solid(cell)


## Points in metres (x, z) from one place to the other; empty when they are already together.
func path(from: Vector2, to: Vector2) -> PackedVector2Array:
	if from.distance_to(to) < CELL * 2.0:
		return PackedVector2Array()
	var line := _grid.get_point_path(_free_cell(from), _free_cell(to), true)
	if line.size() < 2:
		return PackedVector2Array()
	line[0] = from
	line.append(to)
	return line


func _free_cell(at: Vector2) -> Vector2i:
	var last := _grid.region.end - Vector2i.ONE
	var home := Vector2i((at / CELL).floor()).clamp(_grid.region.position, last)
	for ring in 8:
		var best := home
		var distance := INF
		for x in range(home.x - ring, home.x + ring + 1):
			for y in range(home.y - ring, home.y + ring + 1):
				var cell := Vector2i(x, y).clamp(_grid.region.position, last)
				var away := (Vector2(cell) + Vector2(0.5, 0.5)).distance_to(at / CELL)
				if not _grid.is_point_solid(cell) and away < distance:
					distance = away
					best = cell
		if distance < INF:
			return best
	return home
