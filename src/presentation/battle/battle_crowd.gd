class_name BattleCrowd
extends RefCounted
## Audience in one draw call. Bodies are a handful of low ellipsoids; crowd.gdshader dresses and moves them.

const SHIRTS: Array[Color] = [Color("d9614c"), Color("f0e8d8"), Color("4f8f9a"), Color("e0b25a"), Color("4a5f8f"), Color("dfe3e8"), Color("7d9a6a"), Color("c98aa0"), Color("8fb4cc")]

enum { SHIRT, SKIN, HAIR, INK, TROUSERS, WHITE }

static var _person: ArrayMesh


static func make(seats: Array[Transform3D], rng: RandomNumberGenerator, air: float) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.use_custom_data = true
	multi.mesh = _mesh()
	multi.instance_count = seats.size()
	for i in seats.size():
		multi.set_instance_transform(i, seats[i])
		multi.set_instance_color(i, SHIRTS[rng.randi() % SHIRTS.size()].srgb_to_linear())
		multi.set_instance_custom_data(i, Color(pow(rng.randf(), 1.5), rng.randf(), rng.randf(), rng.randf()))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/presentation/battle/crowd.gdshader")
	mat.set_shader_parameter("air", air)
	node.material_override = mat
	return node


static func _mesh() -> ArrayMesh:
	if _person:
		return _person
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.0, 1.0]:
		_blob(tool, Vector3(s * 0.085, 0.24, 0), Vector3(0.075, 0.26, 0.085), TROUSERS, 6, 4)
		_blob(tool, Vector3(s * 0.205, 0.74, 0), Vector3(0.062, 0.19, 0.066), SHIRT, 6, 4, s)
		_blob(tool, Vector3(s * 0.21, 0.51, 0), Vector3(0.048, 0.10, 0.05), SKIN, 6, 4, s)
	# Torso: hem, waist, chest and square shoulders.
	_lathe(tool, [Vector2(0.44, 0.0), Vector2(0.44, 0.145), Vector2(0.58, 0.125), Vector2(0.80, 0.185), Vector2(0.905, 0.175), Vector2(0.945, 0.07)], SHIRT)
	_lathe(tool, [Vector2(0.44, 0.15), Vector2(0.475, 0.15)], INK)
	_blob(tool, Vector3(0, 0.95, 0), Vector3(0.05, 0.08, 0.05), SKIN, 6, 3)
	_blob(tool, Vector3(0, 1.13, 0.015), Vector3(0.150, 0.165, 0.145), SKIN, 12, 8)
	_blob(tool, Vector3(0, 1.165, -0.01), Vector3(0.185, 0.185, 0.18), HAIR, 14, 10)
	for s: float in [-1.0, 1.0]:
		_eye(tool, Vector3(s * 0.060, 1.093, 0.155), Vector2(0.027, 0.047), INK)
		_eye(tool, Vector3(s * 0.060 - 0.008, 1.113, 0.160), Vector2(0.009, 0.013), WHITE)
		_eye(tool, Vector3(s * 0.062, 1.158, 0.155), Vector2(0.034, 0.007), INK)
	_eye(tool, Vector3(0, 1.018, 0.142), Vector2(0.024, 0.009), INK)
	# Tufts of the short styles: swept up and back from the crown.
	for item: Array in [[0.0, 0.25, 0.20], [0.9, 0.35, 0.17], [-0.9, 0.35, 0.17], [1.9, 0.55, 0.19], [-1.9, 0.55, 0.19], [PI, 0.5, 0.22], [2.5, 0.95, 0.17], [-2.5, 0.95, 0.17]]:
		_tuft(tool, item[0], item[1], item[2])
	_person = tool.commit()
	return _person


static func _blob(tool: SurfaceTool, at: Vector3, size: Vector3, layer: int, sides: int, rings: int, arm := 0.0) -> void:
	for r in rings:
		for i in sides:
			var quad: Array[Vector3] = []
			for c: Vector2i in [Vector2i(i, r), Vector2i(i + 1, r), Vector2i(i + 1, r + 1), Vector2i(i, r + 1)]:
				var a := TAU * c.x / sides
				var b := PI * c.y / rings
				quad.append(Vector3(sin(b) * sin(a), cos(b), sin(b) * cos(a)))
			for n: int in [0, 1, 2, 0, 2, 3]:
				var d := quad[n]
				var p := at + d * size
				var drop := 0.0
				if layer == HAIR:
					# The front opens for the face under a jagged fringe; the back can hang.
					var fringe := 0.12 + 0.16 * absf(fmod(atan2(d.x, d.z) * 2.6 + 10.0, 1.0) - 0.5)
					if d.z > 0.25 and d.y < fringe:
						p = at + d * size * 0.62
					elif d.y < -0.1 and d.z < 0.3:
						drop = clampf(-d.y * 1.6, 0.0, 1.0)
				tool.set_uv2(Vector2(layer, 0))
				tool.set_uv(Vector2(arm, drop))
				tool.set_normal((d / size).normalized())
				tool.add_vertex(p)


static func _eye(tool: SurfaceTool, at: Vector3, half: Vector2, layer: int) -> void:
	for i in 8:
		for k: int in [-1, i + 1, i]:
			var a := TAU * k / 8.0
			tool.set_uv2(Vector2(layer, 0))
			tool.set_uv(Vector2.ZERO)
			tool.set_normal(Vector3.BACK)
			tool.add_vertex(at + (Vector3.ZERO if k < 0 else Vector3(cos(a) * half.x, sin(a) * half.y, 0)))


static func _lathe(tool: SurfaceTool, profile: Array[Vector2], layer: int) -> void:
	for r in profile.size() - 1:
		for i in 10:
			for c: Vector2i in [Vector2i(i, r), Vector2i(i + 1, r + 1), Vector2i(i + 1, r), Vector2i(i, r), Vector2i(i, r + 1), Vector2i(i + 1, r + 1)]:
				var a := TAU * c.x / 10.0
				tool.set_uv2(Vector2(layer, 0))
				tool.set_uv(Vector2.ZERO)
				tool.set_normal(Vector3(sin(a), 0.15, cos(a)).normalized())
				tool.add_vertex(Vector3(sin(a) * profile[c.y].y, profile[c.y].x, cos(a) * profile[c.y].y * 0.66))


static func _tuft(tool: SurfaceTool, around: float, tilt: float, length: float) -> void:
	var way := Vector3(sin(around) * sin(tilt), cos(tilt), cos(around) * sin(tilt))
	var root := Vector3(0, 1.165, -0.01) + way * 0.15
	var tip := root + (way + Vector3(0.15, 0.1, -0.35)).normalized() * length
	var side := way.cross(Vector3(0.3, 0.2, 1)).normalized()
	var front := side.cross(way)
	for i in 5:
		for k: int in [-1, i, i + 1]:
			var a := TAU * k / 5.0
			var out := side * cos(a) + front * sin(a)
			tool.set_uv2(Vector2(HAIR, 0))
			tool.set_uv(Vector2(0, -1))
			tool.set_normal(way if k < 0 else (out + way * 0.4).normalized())
			tool.add_vertex(tip if k < 0 else root + out * 0.085)
