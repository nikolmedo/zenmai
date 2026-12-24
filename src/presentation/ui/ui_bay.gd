class_name UiBay
extends RefCounted
## Clockmaker's robot workshop behind the models: five wall panels around a great dial, with benches and spare parts.
## Everything is one unlit mesh with the shading baked in its vertex colours, plus one mesh for the lights.

const APOTHEM := 3.6
const SIDE := 2.98 ## width of each wall panel
const TOP := 3.1
const FLOOR := -0.17
const WALL := Color("45627a")
const DARK := Color("1f3345")
const STEEL := Color("88a5bc")
const LIGHT := Color("a8f8ff")
const WOOD := Color("8a6048")
const TIMBER := Color("4e372c")
const BRASS := Color("cfa158")
const LAMP := Color("ffe2a8")
const DIAL := Vector3(0, 1.22, -0.02)

static var _room: Array[Mesh] = []
static var _platform: Array[Mesh] = []

var _solid := SurfaceTool.new()
var _lights := SurfaceTool.new()
var _frame := Transform3D.IDENTITY


static func room() -> Node3D:
	if _room.is_empty():
		_room = UiBay.new()._bake(func(bay: UiBay) -> void: bay._build_room())
	var node := _node(_room)
	for x: float in [-1.42, 1.42]:
		node.add_child(_halo(Vector3(x, 1.3, 3.35), Vector2(1.1, 3.4), 0.16))
		node.add_child(_halo(Vector3(x * 0.6, 1.3, 3.25), Vector2(1.0, 1.1), 0.34, Color("ffb65c")))
	node.add_child(_halo(Vector3(0, 0.9, 3.3), Vector2(3.4, 3.2), 0.17))
	# Dome light falling over the turntable.
	node.add_child(_halo(Vector3(0, 2.2, 0.8), Vector2(3.4, 2.6), 0.2, Color("c4f6ff")))
	return node


## Round platform with a light ring and three clamps. Its top is at y = 0.
static func platform() -> Node3D:
	if _platform.is_empty():
		_platform = UiBay.new()._bake(func(bay: UiBay) -> void: bay._build_platform())
	var node := _node(_platform)
	var shade := _halo(Vector3(0, 0.004, 0), Vector2(1.15, 1.0), 0.55, Color("050a12"), false)
	shade.rotation.x = -PI * 0.5
	node.add_child(shade)
	var pool := _halo(Vector3(0, FLOOR + 0.02, 0), Vector2(3.6, 3.6), 0.4)
	pool.rotation.x = -PI * 0.5
	node.add_child(pool)
	return node


static func _node(meshes: Array[Mesh]) -> Node3D:
	var node := Node3D.new()
	for i in meshes.size():
		var part := MeshInstance3D.new()
		part.mesh = meshes[i]
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(part)
	return node


static func _halo(at: Vector3, area: Vector2, strength: float, color := UiTheme.CYAN, add := true) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = area
	quad.flip_faces = add # vertical halos face the camera, which looks towards +Z
	node.mesh = quad
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ramp := Gradient.new()
	ramp.set_color(0, Color(color, strength))
	ramp.set_color(1, Color(color, 0.0))
	var picture := GradientTexture2D.new()
	picture.gradient = ramp
	picture.width = 64
	picture.height = 64
	picture.fill = GradientTexture2D.FILL_RADIAL
	picture.fill_from = Vector2(0.5, 0.5)
	picture.fill_to = Vector2(1.0, 0.5)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.albedo_texture = picture
	node.material_override = paint
	return node


func _bake(work: Callable) -> Array[Mesh]:
	_solid.begin(Mesh.PRIMITIVE_TRIANGLES)
	_lights.begin(Mesh.PRIMITIVE_TRIANGLES)
	work.call(self)
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	var out: Array[Mesh] = []
	for tool in [_solid, _lights]:
		var mesh: ArrayMesh = tool.commit()
		mesh.surface_set_material(0, paint)
		out.append(mesh)
	return out


# --- Shapes ---

func _quad(tool: SurfaceTool, corners: Array, color: Color) -> void:
	var world: Array = corners.map(func(p: Vector3) -> Vector3: return _frame * p)
	var normal: Vector3 = (world[1] - world[0]).cross(world[2] - world[0]).normalized()
	for i in [0, 1, 2, 0, 2, 3]:
		tool.set_color(color if tool == _lights else _shade(color, world[i], normal))
		tool.add_vertex(world[i])


## Baked light: tops are bright, center warms towards the hatch and corners fall into deep slate shadow.
func _shade(color: Color, at: Vector3, normal: Vector3) -> Color:
	var level := 0.70 + 0.28 * absf(normal.y) - 0.22 * absf(normal.x)
	var near := clampf(1.0 - at.distance_to(Vector3(0, 1.0, 2.6)) / 3.8, 0.0, 1.0)
	level *= 0.90 + 0.56 * near
	return (color * level).lerp(Color("c4f0f8"), near * 0.16)


func _box(center: Vector3, size: Vector3, color: Color, tool := _solid) -> void:
	var h := size * 0.5
	for axis in 3:
		for sign: float in [-1.0, 1.0]:
			var u := Vector3.ZERO
			var v := Vector3.ZERO
			var n := Vector3.ZERO
			n[axis] = h[axis] * sign
			u[(axis + 1) % 3] = h[(axis + 1) % 3] * sign
			v[(axis + 2) % 3] = h[(axis + 2) % 3]
			_quad(tool, [center + n - u - v, center + n + u - v, center + n + u + v, center + n - u + v], color)


## Arc band in the local XY plane (flat) or XZ plane (lying), between two radii.
func _band(center: Vector3, inner: float, outer: float, from: float, to: float, color: Color, lying := false, tool := _solid) -> void:
	var steps := maxi(int(absf(to - from) / clampf(0.04 / outer, 0.1, 0.55)), 1) # small wheels need few sides
	for i in steps:
		var a := lerpf(from, to, float(i) / steps)
		var b := lerpf(from, to, float(i + 1) / steps)
		var corners := []
		for pair: Array in [[a, inner], [a, outer], [b, outer], [b, inner]]:
			var way: Vector2 = Vector2.from_angle(pair[0]) * pair[1]
			corners.append(center + (Vector3(way.x, 0, way.y) if lying else Vector3(way.x, way.y, 0)))
		_quad(tool, corners, color)


func _rim(center: Vector3, low: float, high: float, bottom: float, top: float, color: Color, sides := 48, tool := _solid) -> void:
	for i in sides:
		var a := Vector2.from_angle(TAU * i / sides)
		var b := Vector2.from_angle(TAU * (i + 1) / sides)
		_quad(tool, [center + Vector3(a.x * low, bottom, a.y * low), center + Vector3(b.x * low, bottom, b.y * low),
			center + Vector3(b.x * high, top, b.y * high), center + Vector3(a.x * high, top, a.y * high)], color)


## Straight bar on a plane facing the room, from one point to another.
func _stroke(from: Vector3, to: Vector3, width: float, color: Color, tool := _solid) -> void:
	var along := to - from
	var side := Vector3(-along.y, along.x, 0).normalized() * width * 0.5
	_quad(tool, [from - side, to - side, to + side, from + side], color)


## Cog wheel facing the room: toothed rim down to `hole` of the radius, four spokes and a hub.
func _gear(center: Vector3, radius: float, teeth: int, color: Color, hole: float) -> void:
	var outline := UiIcon.gear_points(Vector2.ZERO, radius, radius * 0.88, teeth)
	for i in outline.size():
		var a := Vector3(outline[i].x, outline[i].y, 0)
		var b := Vector3(outline[(i + 1) % outline.size()].x, outline[(i + 1) % outline.size()].y, 0)
		_quad(_solid, [center + a, center + b, center + b * hole, center + a * hole], color)
	for i in 4:
		var way := Vector2.from_angle(TAU * i / 4.0 + 0.4) * radius * hole
		_stroke(center + Vector3(0, 0, 0.004), center + Vector3(way.x, way.y, 0.004), radius * 0.13, color.darkened(0.15))
	_band(center + Vector3(0, 0, -0.004), 0.0, radius * 0.2, 0, TAU, color.lightened(0.1))


# --- Pieces ---

func _build_platform() -> void:
	var up := Vector3.ZERO
	_band(up, 0.0, 0.60, 0, TAU, Color("7f9cb2"), true)
	_band(up + Vector3(0, 0.002, 0), 0.40, 0.415, 0, TAU, Color("4b687e"), true)
	_band(up + Vector3(0, 0.002, 0), 0.555, 0.575, 0, TAU, BRASS, true)
	for i in 6:
		_frame = Transform3D(Basis(Vector3.UP, TAU * i / 6.0), Vector3.ZERO)
		_box(Vector3(0, 0.0, 0.5), Vector3(0.012, 0.004, 0.17), Color("4b687e"))
	_frame = Transform3D.IDENTITY
	_rim(up, 0.60, 0.60, -0.03, 0.0, Color("b4cada"))
	_band(up + Vector3(0, -0.03, 0), 0.60, 0.70, 0, TAU, LIGHT, true, _lights)
	_band(up + Vector3(0, -0.028, 0), 0.645, 0.655, 0, TAU, Color("3f8f9c"), true, _lights)
	_rim(up, 0.76, 0.70, -0.06, -0.03, Color("93aec2"))
	_band(up + Vector3(0, -0.06, 0), 0.76, 0.86, 0, TAU, Color("66849a"), true)
	# Hour marks of a dial around the turntable.
	for i in 24:
		var a := TAU * i / 24.0
		_band(up + Vector3(0, -0.058, 0), 0.785, 0.835, a, a + (0.07 if i % 2 == 0 else 0.03), LIGHT, true, _lights)
	_rim(up, 0.92, 0.86, FLOOR, -0.06, Color("4d6b80"))
	_rim(up, 0.925, 0.921, FLOOR + 0.03, FLOOR + 0.045, LIGHT, 48, _lights)
	for i in 3:
		_frame = Transform3D(Basis(Vector3.UP, TAU * i / 3.0 + PI), Vector3.ZERO)
		_box(Vector3(0, -0.07, 0.84), Vector3(0.3, 0.12, 0.2), STEEL)
		_box(Vector3(0, -0.005, 0.84), Vector3(0.18, 0.012, 0.05), LIGHT, _lights)
		for x: float in [-0.11, 0.11]:
			_box(Vector3(x, -0.008, 0.84), Vector3(0.025, 0.012, 0.025), BRASS)
	_frame = Transform3D.IDENTITY


func _build_room() -> void:
	# Floor: slabs in rings, darker towards the walls, with a lit track around the turntable.
	for ring: Array in [[0.9, 1.5, "66808f"], [1.5, 1.57, "2f4252"], [1.57, 2.55, "566e80"], [2.55, 2.66, "2f4252"], [2.66, 3.3, "455b6c"], [3.3, 6.5, "33485a"]]:
		_band(Vector3(0, FLOOR, 0), ring[0], ring[1], 0, TAU, Color(ring[2]), true)
	_band(Vector3(0, FLOOR + 0.003, 0), 1.525, 1.545, 0, TAU, Color("4fc3d0"), true, _lights)
	_band(Vector3(0, FLOOR + 0.003, 0), 2.59, 2.62, 0, TAU, BRASS, true)
	for i in 16:
		_frame = Transform3D(Basis(Vector3.UP, TAU * (i + 0.5) / 16.0), Vector3.ZERO)
		_box(Vector3(0, FLOOR + 0.002, 2.1), Vector3(0.025, 0.004, 1.1), Color("2f4252"))
	for i in 5:
		var turn := (i - 2) * PI * 0.25
		_frame = Transform3D(Basis(Vector3.UP, turn), Basis(Vector3.UP, turn) * Vector3(0, 0, APOTHEM))
		_wall(i)
	_frame = Transform3D.IDENTITY
	# Overhead rail with the hoist that lowers the robots.
	_box(Vector3(0, TOP - 0.1, 1.6), Vector3(7.0, 0.2, 0.3), TIMBER)
	for x: float in [-1.9, 1.75]:
		_box(Vector3(x, TOP - 0.3, 1.6), Vector3(0.34, 0.24, 0.36), BRASS)
		_box(Vector3(x, TOP - 0.62, 1.6), Vector3(0.05, 0.5, 0.05), DARK)
		_box(Vector3(x - 0.09, TOP - 0.92, 1.6), Vector3(0.05, 0.22, 0.08), STEEL)
		_box(Vector3(x + 0.09, TOP - 0.92, 1.6), Vector3(0.05, 0.22, 0.08), STEEL)


## Flat panel facing the room, shaded from one colour at the bottom to another at the top.
func _face(x: float, width: float, low: float, high: float, z: float, bottom: Color, top: Color) -> void:
	var half := width * 0.5
	var corners := [Vector3(x - half, low, z), Vector3(x + half, low, z), Vector3(x + half, high, z), Vector3(x - half, high, z)]
	var world: Array = corners.map(func(p: Vector3) -> Vector3: return _frame * p)
	var normal: Vector3 = _frame.basis.z
	for i in [0, 1, 2, 0, 2, 3]:
		_solid.set_color(_shade(bottom if i < 2 else top, world[i], normal))
		_solid.add_vertex(world[i])


func _wall(index: int) -> void:
	var mid := (TOP + FLOOR) * 0.5
	_box(Vector3(0, mid, 0.1), Vector3(SIDE, TOP - FLOOR, 0.1), WALL.darkened(0.3))
	# Plaster, dim where it meets the floor and the ceiling.
	_face(0, SIDE, 0.6, 1.35, 0.045, WALL.darkened(0.22), WALL.lightened(0.06))
	_face(0, SIDE, 1.35, TOP, 0.045, WALL.lightened(0.06), WALL.darkened(0.42))
	for i in 14:
		var x := (i - 6.5) * SIDE / 14.0
		var tone := WOOD.darkened([0.0, 0.12, 0.05, 0.18][(i + index) % 4])
		_face(x, SIDE / 14.0 - 0.012, FLOOR, 0.62, 0.02, tone.darkened(0.55), tone)
	_box(Vector3(0, 0.63, 0.0), Vector3(SIDE, 0.05, 0.08), BRASS.darkened(0.15))
	_box(Vector3(0, FLOOR + 0.05, 0.0), Vector3(SIDE, 0.1, 0.07), TIMBER.darkened(0.2))
	_box(Vector3(0, TOP - 0.2, -0.06), Vector3(SIDE, 0.34, 0.3), TIMBER)
	for x: float in [-1.0, 1.0]:
		var edge := x * (SIDE * 0.5 - 0.02)
		_box(Vector3(edge, mid, -0.04), Vector3(0.2, TOP - FLOOR, 0.24), TIMBER)
		for y: float in [0.05, 0.63, 2.3]:
			_box(Vector3(edge, y, -0.05), Vector3(0.23, 0.08, 0.27), BRASS.darkened(0.2))
		_box(Vector3(x * (SIDE * 0.5 - 0.15), 1.45, -0.02), Vector3(0.028, 1.45, 0.03), LIGHT, _lights)
	match index:
		2:
			_clock_wall()
		1: # to the right of the picture
			_bench()
		3:
			_drawers()
		_: # side walls, at the edge of the widest windows only
			for y: float in [1.1, 1.7]:
				_box(Vector3(0, y, -0.1), Vector3(SIDE - 0.7, 0.05, 0.24), WOOD)


## The great dial of the shop with the bench under it, spare parts on one side and tools on the other.
func _clock_wall() -> void:
	_gear(DIAL + Vector3(0, 0, 0.01), 0.74, 28, BRASS, 0.84)
	_band(DIAL + Vector3(0, 0, -0.005), 0.0, 0.62, 0, TAU, Color("213b50"))
	_band(DIAL + Vector3(0, 0, -0.012), 0.55, 0.58, 0, TAU, BRASS)
	for i in 3:
		var a := TAU * i / 3.0 + 0.35
		_band(DIAL + Vector3(0, 0, -0.02), 0.6, 0.625, a, a + 1.4, LIGHT, false, _lights)
	for i in 12:
		var way := Vector2.from_angle(TAU * i / 12.0)
		_stroke(DIAL + Vector3(way.x, way.y, 0) * (0.4 if i % 3 == 0 else 0.45) + Vector3(0, 0, -0.02),
			DIAL + Vector3(way.x, way.y, 0) * 0.51 + Vector3(0, 0, -0.02), 0.022 if i % 3 == 0 else 0.012, Color("7fdbe4"), _lights)
	_stroke(DIAL + Vector3(0, 0, -0.03), DIAL + Vector3(0.24, 0.17, -0.03), 0.04, BRASS.lightened(0.2))
	_stroke(DIAL + Vector3(0, 0, -0.035), DIAL + Vector3(-0.34, 0.27, -0.035), 0.026, BRASS.lightened(0.35))
	_band(DIAL + Vector3(0, 0, -0.045), 0.0, 0.055, 0, TAU, BRASS)
	_gear(Vector3(-0.64, 1.82, 0.02), 0.24, 12, STEEL.darkened(0.15), 0.8)
	_gear(Vector3(0.7, 0.78, 0.02), 0.17, 10, BRASS.darkened(0.25), 0.78)
	_shelf(-1.04, 1.56, 0.5, 0)
	_shelf(-1.04, 1.1, 0.5, 1)
	_pegboard(1.04, 1.24)
	for x: float in [-0.72, 0.72]:
		_lamp(x, 1.68)
	# Bench: top, two chests of drawers and the work left on it.
	_box(Vector3(0, 0.42, -0.24), Vector3(2.7, 0.07, 0.5), WOOD.lightened(0.1))
	_box(Vector3(0, 0.375, -0.485), Vector3(2.7, 0.022, 0.02), BRASS)
	for x: float in [-0.98, 0.98]:
		_box(Vector3(x, 0.11, -0.22), Vector3(0.6, 0.56, 0.42), TIMBER.lightened(0.08))
		for y: float in [-0.03, 0.13, 0.29]:
			_box(Vector3(x, y, -0.44), Vector3(0.5, 0.13, 0.02), WOOD.darkened(0.1))
			_box(Vector3(x, y, -0.46), Vector3(0.12, 0.022, 0.02), BRASS.lightened(0.2))
	_head(Vector3(-0.92, 0.55, -0.25), Color("f0483e"))
	_spring(Vector3(-0.66, 0.46, -0.3), 0.055, 5)
	_gear(Vector3(0.76, 0.54, -0.28), 0.09, 9, BRASS, 0.78)
	_box(Vector3(1.0, 0.5, -0.28), Vector3(0.22, 0.09, 0.16), STEEL.darkened(0.2))
	_box(Vector3(1.0, 0.57, -0.28), Vector3(0.07, 0.06, 0.2), STEEL)


## A board with a few spare things standing on it; `pick` chooses which.
func _shelf(x: float, y: float, width: float, pick: int) -> void:
	_box(Vector3(x, y, -0.12), Vector3(width, 0.05, 0.28), WOOD)
	_box(Vector3(x, y - 0.035, -0.255), Vector3(width, 0.022, 0.015), BRASS.darkened(0.1))
	for side: float in [-1.0, 1.0]:
		_stroke(Vector3(x + side * (width * 0.5 - 0.06), y - 0.02, -0.08), Vector3(x + side * (width * 0.5 - 0.06), y - 0.17, 0.0), 0.028, TIMBER)
	var places := maxi(int(width / 0.24), 2)
	for i in places:
		var at := Vector3(x - width * 0.5 + (i + 0.5) * width / places, y + 0.025, -0.13)
		match (pick + i) % 4:
			0:
				_head(at + Vector3(0, 0.085, 0), [Color("4b83ff"), Color("f79a3c"), Color("a9bd5c")][(pick + i) % 3])
			1:
				_spring(at, 0.06, 4 + i % 3)
			2:
				_rim(at, 0.06, 0.06, 0.0, 0.15, Color("7fb8c4"), 10)
				_rim(at, 0.045, 0.045, 0.15, 0.18, BRASS, 10)
			3:
				_gear(at + Vector3(0, 0.1, 0), 0.1, 9, BRASS, 0.76)


## Spare karakuri head waiting for a body.
func _head(at: Vector3, paint: Color) -> void:
	_box(at, Vector3(0.16, 0.13, 0.13), paint)
	_box(at + Vector3(0, 0.08, 0), Vector3(0.1, 0.035, 0.1), STEEL.lightened(0.3))
	_box(at + Vector3(0, 0.0, -0.067), Vector3(0.12, 0.045, 0.008), DARK)
	_box(at + Vector3(0, 0.0, -0.073), Vector3(0.085, 0.018, 0.004), LIGHT, _lights)
	for side: float in [-1.0, 1.0]:
		_box(at + Vector3(side * 0.095, 0, 0), Vector3(0.03, 0.06, 0.06), BRASS)
	_box(at + Vector3(0, -0.075, 0), Vector3(0.07, 0.03, 0.07), DARK)


func _spring(foot: Vector3, radius: float, turns: int) -> void:
	for i in turns:
		_rim(foot, radius, radius, i * 0.034, i * 0.034 + 0.018, BRASS if i % 2 == 0 else BRASS.lightened(0.2), 7)


## Tools hung on a board: spanners, drivers and the great winding key.
func _pegboard(x: float, y: float) -> void:
	_box(Vector3(x, y, 0.0), Vector3(0.56, 0.86, 0.05), TIMBER)
	_face(x, 0.5, y - 0.4, y + 0.4, -0.03, WOOD.darkened(0.2), WOOD.lightened(0.05))
	for i in 3:
		var px := x - 0.16 + i * 0.16
		var long: float = [0.3, 0.24, 0.34][i]
		_stroke(Vector3(px, y + 0.3, -0.05), Vector3(px, y + 0.3 - long, -0.05), 0.035, STEEL.lightened(0.25))
		_band(Vector3(px, y + 0.3 - long - 0.035, -0.05), 0.022, 0.052, PI * 0.75, PI * 2.25, STEEL.lightened(0.25))
	# The winding key: two loops on a stem.
	_stroke(Vector3(x - 0.02, y - 0.34, -0.055), Vector3(x - 0.02, y - 0.14, -0.055), 0.045, BRASS)
	for side: float in [-1.0, 1.0]:
		_band(Vector3(x - 0.02 + side * 0.075, y - 0.13, -0.055), 0.04, 0.075, 0, TAU, BRASS)


## Hanging lamp with a warm mouth.
func _lamp(x: float, y: float) -> void:
	_box(Vector3(x, y + 0.45, -0.25), Vector3(0.012, 0.76, 0.012), DARK)
	_rim(Vector3(x, y, -0.25), 0.15, 0.04, 0.0, 0.11, Color("35586a"), 14)
	_rim(Vector3(x, y, -0.25), 0.158, 0.15, -0.015, 0.0, BRASS, 14)
	_band(Vector3(x, y - 0.012, -0.25), 0.0, 0.135, 0, TAU, LAMP, true, _lights)
	_box(Vector3(x, y - 0.04, -0.25), Vector3(0.05, 0.05, 0.05), LAMP, _lights)


func _bench() -> void:
	_box(Vector3(0, 0.36, -0.3), Vector3(2.1, 0.07, 0.6), WOOD.lightened(0.1))
	for x: float in [-0.95, 0.95]:
		_box(Vector3(x, 0.09, -0.3), Vector3(0.1, 0.5, 0.5), TIMBER)
	_box(Vector3(0.5, 0.12, -0.3), Vector3(0.7, 0.42, 0.5), TIMBER.lightened(0.1))
	for y: float in [0.02, 0.16, 0.28]:
		_box(Vector3(0.5, y, -0.56), Vector3(0.34, 0.025, 0.02), BRASS)
	# Blueprint pinned up: a robot drawn in white over blue paper.
	_box(Vector3(-0.45, 1.3, 0.0), Vector3(1.02, 0.76, 0.03), Color("215178"))
	for line: Array in [[0, 0.2, 0.2, 0.15], [0, 0.0, 0.3, 0.2], [-0.23, -0.01, 0.08, 0.24], [0.23, -0.01, 0.08, 0.24], [-0.09, -0.23, 0.1, 0.2], [0.09, -0.23, 0.1, 0.2]]:
		var c := Vector3(-0.55 + line[0], 1.3 + line[1], -0.022)
		var h := Vector2(line[2], line[3]) * 0.5
		var corners := [c + Vector3(-h.x, -h.y, 0), c + Vector3(h.x, -h.y, 0), c + Vector3(h.x, h.y, 0), c + Vector3(-h.x, h.y, 0)]
		for i in 4:
			_stroke(corners[i] + Vector3(0, 0, -0.004), corners[(i + 1) % 4] + Vector3(0, 0, -0.004), 0.012, Color("6f9fc4"))
	for i in 5:
		_stroke(Vector3(-0.24, 1.5 - i * 0.09, -0.026), Vector3(-0.24 + [0.2, 0.14, 0.18, 0.1, 0.16][i], 1.5 - i * 0.09, -0.026), 0.012, Color("5a87ab"))
	for x: float in [-0.91, 0.01]:
		for y: float in [0.97, 1.63]:
			_box(Vector3(x, y, -0.03), Vector3(0.04, 0.04, 0.02), BRASS)
	_shelf(0.66, 1.62, 0.86, 1)
	_shelf(0.66, 1.1, 0.86, 3)
	_head(Vector3(-0.6, 0.48, -0.3), Color("4b83ff"))
	_spring(Vector3(-0.2, 0.4, -0.35), 0.07, 5)
	_gear(Vector3(0.14, 0.5, -0.32), 0.11, 10, BRASS, 0.76)


## Cabinet of small drawers, each with its brass label.
func _drawers() -> void:
	_box(Vector3(0, 1.3, -0.04), Vector3(2.0, 1.32, 0.18), TIMBER)
	for row in 5:
		for column in 6:
			var at := Vector3(-0.8 + column * 0.32, 0.78 + row * 0.25, -0.14)
			_box(at, Vector3(0.29, 0.22, 0.03), WOOD.darkened(0.07 * ((row + column) % 3)))
			_box(at + Vector3(0, 0.03, -0.022), Vector3(0.11, 0.05, 0.01), BRASS.lightened(0.15))
			_box(at + Vector3(0, -0.05, -0.025), Vector3(0.035, 0.035, 0.025), BRASS.darkened(0.2))
	_shelf(0.0, 2.15, 1.8, 2)
	for crate: Array in [[-0.6, 0.02, 0.7, 0.36, "7a4a34"], [0.25, 0.06, 0.8, 0.46, "2d4a5c"], [-0.5, 0.36, 0.5, 0.3, "2d4a5c"]]:
		_box(Vector3(crate[0], crate[1] + 0.02, -0.4), Vector3(crate[2], crate[3], 0.5), Color(crate[4]))
		_box(Vector3(crate[0], crate[1] + 0.05, -0.66), Vector3(crate[2] * 0.4, 0.05, 0.02), BRASS)
