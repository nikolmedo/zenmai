class_name UiBay
extends RefCounted
## Workshop bay behind the models: five wall panels around a clockwork hatch, with light strips and tools.
## Everything is one unlit mesh with the shading baked in its vertex colours, plus one mesh for the lights.

const APOTHEM := 3.6
const SIDE := 2.98 ## width of each wall panel
const TOP := 3.1
const FLOOR := -0.17
const WALL := Color("21364a")
const DARK := Color("121e2c")
const STEEL := Color("3b5268")
const LIGHT := Color("9af4f6")
const HATCH := Vector3(0, 0.98, 0)

static var _room: Array[Mesh] = []
static var _platform: Array[Mesh] = []

var _solid := SurfaceTool.new()
var _lights := SurfaceTool.new()
var _frame := Transform3D.IDENTITY


static func room() -> Node3D:
	if _room.is_empty():
		_room = UiBay.new()._bake(func(bay: UiBay) -> void: bay._build_room())
	var node := _node(_room)
	for i in 4:
		node.add_child(_halo(Vector3([-1.42, 1.42, -3.3, 3.3][i], 1.3, [3.35, 3.35, 1.5, 1.5][i]), Vector2(1.5, 3.6), 0.2))
	node.add_child(_halo(Vector3(0, 1.0, 3.3), Vector2(4.4, 4.0), 0.3))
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


## Baked light: tops are bright, and everything warms towards the hatch and darkens to the corners.
func _shade(color: Color, at: Vector3, normal: Vector3) -> Color:
	var level := 0.78 + 0.26 * absf(normal.y) - 0.18 * absf(normal.x)
	var near := clampf(1.0 - at.distance_to(Vector3(0, 0.9, 3.0)) / 3.6, 0.0, 1.0)
	level *= 0.62 + 0.75 * near
	return (color * level).lerp(UiTheme.CYAN * 0.55, near * 0.16)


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
	var steps := maxi(int(absf(to - from) / 0.1), 1)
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


# --- Pieces ---

func _build_platform() -> void:
	var up := Vector3.ZERO
	_band(up, 0.0, 0.60, 0, TAU, Color("56708a"), true)
	_band(up + Vector3(0, 0.002, 0), 0.40, 0.415, 0, TAU, Color("2c4258"), true)
	for i in 6:
		_frame = Transform3D(Basis(Vector3.UP, TAU * i / 6.0), Vector3.ZERO)
		_box(Vector3(0, 0.0, 0.5), Vector3(0.012, 0.004, 0.17), Color("2c4258"))
	_frame = Transform3D.IDENTITY
	_rim(up, 0.60, 0.60, -0.03, 0.0, Color("8aa4ba"))
	_band(up + Vector3(0, -0.03, 0), 0.60, 0.70, 0, TAU, LIGHT, true, _lights)
	_rim(up, 0.76, 0.70, -0.06, -0.03, Color("6c879f"))
	_band(up + Vector3(0, -0.06, 0), 0.76, 0.86, 0, TAU, Color("3c546a"), true)
	_rim(up, 0.92, 0.86, FLOOR, -0.06, Color("2b4055"))
	for i in 3:
		_frame = Transform3D(Basis(Vector3.UP, TAU * i / 3.0 + PI), Vector3.ZERO)
		_box(Vector3(0, -0.07, 0.84), Vector3(0.3, 0.12, 0.2), STEEL)
		_box(Vector3(0, -0.005, 0.84), Vector3(0.18, 0.012, 0.05), LIGHT, _lights)
	_frame = Transform3D.IDENTITY


func _build_room() -> void:
	# Floor: slabs in rings, with the seams of the turntable track.
	for ring: Array in [[0.9, 1.5, "1f3144"], [1.5, 1.56, "0f1925"], [1.56, 2.6, "1b2b3c"], [2.6, 2.66, "0f1925"], [2.66, 6.5, "182636"]]:
		_band(Vector3(0, FLOOR, 0), ring[0], ring[1], 0, TAU, Color(ring[2]), true)
	for i in 12:
		_frame = Transform3D(Basis(Vector3.UP, TAU * (i + 0.5) / 12.0), Vector3.ZERO)
		_box(Vector3(0, FLOOR + 0.002, 2.6), Vector3(0.03, 0.004, 2.0), Color("0f1925"))
	for i in 5:
		var turn := (i - 2) * PI * 0.25
		_frame = Transform3D(Basis(Vector3.UP, turn), Basis(Vector3.UP, turn) * Vector3(0, 0, APOTHEM))
		_wall(i)
	_frame = Transform3D.IDENTITY
	# Overhead rail with the hoist that lowers the robots.
	_box(Vector3(0, TOP - 0.1, 1.6), Vector3(7.0, 0.2, 0.3), DARK)
	for x: float in [-1.9, 1.75]:
		_box(Vector3(x, TOP - 0.3, 1.6), Vector3(0.34, 0.24, 0.36), STEEL)
		_box(Vector3(x, TOP - 0.62, 1.6), Vector3(0.05, 0.5, 0.05), DARK)
		_box(Vector3(x - 0.09, TOP - 0.92, 1.6), Vector3(0.05, 0.22, 0.08), STEEL)
		_box(Vector3(x + 0.09, TOP - 0.92, 1.6), Vector3(0.05, 0.22, 0.08), STEEL)


func _wall(index: int) -> void:
	var tall := TOP - FLOOR
	var mid := (TOP + FLOOR) * 0.5
	_box(Vector3(0, mid, 0.1), Vector3(SIDE, tall, 0.1), WALL)
	_box(Vector3(0, FLOOR + 0.16, 0.0), Vector3(SIDE, 0.32, 0.16), DARK)
	_box(Vector3(0, TOP - 0.2, -0.06), Vector3(SIDE, 0.4, 0.3), DARK)
	for x: float in [-1.0, 1.0]:
		_box(Vector3(x * (SIDE * 0.5 - 0.02), mid, -0.06), Vector3(0.3, tall, 0.3), STEEL.darkened(0.25))
		_box(Vector3(x * (SIDE * 0.5 - 0.2), mid + 0.1, -0.02), Vector3(0.05, tall * 0.72, 0.03), LIGHT, _lights)
	match index:
		2:
			_hatch()
		1: # to the right of the picture
			_bench()
		3:
			_rack()
		_:
			for y: float in [0.6, 1.2, 1.8, 2.4]:
				_box(Vector3(0, y, 0.0), Vector3(SIDE - 0.7, 0.42, 0.08), WALL.lightened(0.06))
				_box(Vector3(0.7, y, -0.05), Vector3(0.3, 0.05, 0.02), UiTheme.CYAN.darkened(0.3), _lights)


## Clockwork gate: toothed ring, shutter blades and three arcs of light, like the hours of a dial.
func _hatch() -> void:
	var gear := UiIcon.gear_points(Vector2.ZERO, 1.36, 1.24, 24)
	var center := HATCH + Vector3(0, 0, -0.02)
	for i in gear.size():
		var a := gear[i]
		var b := gear[(i + 1) % gear.size()]
		_quad(_solid, [center + Vector3(a.x, a.y, 0), center + Vector3(b.x, b.y, 0), center + Vector3(b.x, b.y, 0) * Vector3(0.84, 0.84, 1), center + Vector3(a.x, a.y, 0) * Vector3(0.84, 0.84, 1)], STEEL)
	_band(center + Vector3(0, 0, 0.03), 0.0, 1.12, 0, TAU, DARK)
	for i in 8:
		var a := TAU * i / 8.0
		var tip := Vector2.from_angle(a + 1.9) * 0.24
		var one := Vector2.from_angle(a) * 1.0
		var two := Vector2.from_angle(a + 0.66) * 1.0
		_quad(_solid, [center + Vector3(tip.x, tip.y, 0.0), center + Vector3(one.x, one.y, 0.0), center + Vector3(two.x, two.y, 0.0), center + Vector3(tip.x, tip.y, 0.0)], WALL.lightened(0.05 + 0.05 * (i % 2)))
	for i in 3:
		var a := TAU * i / 3.0 + 0.35
		_band(center + Vector3(0, 0, -0.03), 1.05, 1.1, a, a + 1.4, LIGHT, false, _lights)
	for i in 12:
		var way := Vector2.from_angle(TAU * i / 12.0) * 1.18
		_box(center + Vector3(way.x, way.y, -0.02), Vector3(0.05, 0.05, 0.03), DARK)


func _bench() -> void:
	_box(Vector3(0, 0.36, -0.3), Vector3(2.1, 0.07, 0.6), STEEL)
	for x: float in [-0.95, 0.95]:
		_box(Vector3(x, 0.09, -0.3), Vector3(0.1, 0.5, 0.5), DARK)
	_box(Vector3(0.5, 0.12, -0.3), Vector3(0.7, 0.42, 0.5), WALL.lightened(0.1))
	for y: float in [0.02, 0.16, 0.28]:
		_box(Vector3(0.5, y, -0.56), Vector3(0.34, 0.025, 0.02), STEEL.lightened(0.3))
	for screen: Array in [[-0.42, 1.12, 0.95, 0.62], [0.55, 1.0, 0.66, 0.44]]:
		_box(Vector3(screen[0], screen[1], -0.1), Vector3(screen[2], screen[3], 0.08), DARK)
		_box(Vector3(screen[0], screen[1], -0.15), Vector3(screen[2] - 0.08, screen[3] - 0.08, 0.02), Color("14506a"), _lights)
		for i in 5:
			var wide: float = (screen[2] - 0.3) * [0.9, 0.5, 0.7, 0.35, 0.8][i]
			_box(Vector3(screen[0] + (screen[2] - 0.3 - wide) * 0.5, screen[1] + 0.16 - i * 0.085, -0.17), Vector3(wide, 0.022, 0.01), Color("54c9d6"), _lights)
	for i in 4:
		_box(Vector3(-0.8 + i * 0.17, 0.46, -0.3), Vector3(0.1, 0.13 + 0.04 * (i % 2), 0.1), [STEEL, Color("8a5a34"), WALL.lightened(0.2), STEEL][i])


func _rack() -> void:
	_box(Vector3(0, 1.35, 0.02), Vector3(2.1, 1.3, 0.06), DARK)
	for i in 7:
		var x := -0.85 + i * 0.28
		var long: float = [0.6, 0.45, 0.7, 0.5, 0.62, 0.4, 0.55][i]
		_box(Vector3(x, 1.85 - long * 0.5, -0.05), Vector3(0.05, long, 0.04), STEEL.lightened(0.15))
		_box(Vector3(x, 1.85 - long, -0.05), Vector3(0.13, 0.13, 0.05), STEEL)
	for crate: Array in [[-0.6, 0.02, 0.7, 0.36, "7a4a34"], [0.25, 0.06, 0.8, 0.46, "2d4a5c"], [-0.5, 0.36, 0.5, 0.3, "2d4a5c"]]:
		_box(Vector3(crate[0], crate[1] + 0.02, -0.4), Vector3(crate[2], crate[3], 0.5), Color(crate[4]))
		_box(Vector3(crate[0], crate[1] + 0.05, -0.66), Vector3(crate[2] * 0.4, 0.05, 0.02), Color("d9a24a"))
