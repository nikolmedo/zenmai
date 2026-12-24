class_name BattleCrowd
extends RefCounted
## Audience drawn in bulk, one draw call per kind of spectator; crowd.gdshader dresses and moves them.

## What the town wears, see HumanModel.townsperson().
const SHIRTS: Array[Color] = [Color("d9654a"), Color("f6ead2"), Color("2f8f96"), Color("e0a23c"), Color("34508c"), Color("c9d4dc"), Color("5f9a62"), Color("b8566e"), Color("3f7fb0"), Color("8f6bb0")]
## Flags and scarves are raised for one corner or the other, in the colours of the ring.
const TEAMS: Array[Color] = [Color("2f7fd6"), Color("e2543b")]

enum { SHIRT, SKIN, HAIR, INK, TROUSERS, WHITE, SLEEVE, FACE, FRONT }

## Kinds of spectator, one mesh each. crowd.gdshader dresses them by layer and swings whatever is marked as an
## arm about a shoulder at (0.19, 0.90); arms left unmarked stay where they are modelled.
enum { SEATED, SEATED_CAP, STANDING, SUNHAT, SCARF, FLAG }
const KINDS: Array[int] = [SEATED, SEATED_CAP, STANDING, SUNHAT, SCARF, FLAG]
const SINK := 0.12 ## how far a seated body comes down, so that its shoulders stay where the shader turns them

static var _figures := {}


static func make(kind: int, seats: Array[Transform3D], rng: RandomNumberGenerator, air: float) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.use_custom_data = true
	multi.mesh = _figure(kind)
	multi.instance_count = seats.size()
	for i in seats.size():
		multi.set_instance_transform(i, seats[i])
		var shirt := SHIRTS[rng.randi() % SHIRTS.size()]
		if kind in [SCARF, FLAG]: # each half of the stands has its favourite, with a few strays
			shirt = TEAMS[int((seats[i].origin.x > 0.0) != (absi(hash(seats[i].origin)) % 7 == 0))]
		multi.set_instance_color(i, shirt.srgb_to_linear())
		# Who cheers all the time is told by the last number: those on their feet, never those who sit.
		var who := Color(pow(rng.randf(), 1.5), rng.randf(), rng.randf(), rng.randf())
		who.a = who.a * 0.71 if kind in [SEATED, SEATED_CAP] else lerpf(0.45, 0.999, who.a)
		multi.set_instance_custom_data(i, who)
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/presentation/battle/crowd.gdshader")
	mat.set_shader_parameter("air", air)
	node.material_override = mat
	return node


static func _figure(kind: int) -> ArrayMesh:
	if _figures.has(kind):
		return _figures[kind]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_color(Color.WHITE)
	var sits := kind in [SEATED, SEATED_CAP]
	for s: float in [-1.0, 1.0]:
		if sits: # knees apart, one foot ahead of the other
			var foot := 0.31 + 0.05 * s
			_limb(tool, [Vector3(s * 0.075, 0.46, -0.02), Vector3(s * 0.1, 0.465, 0.13), Vector3(s * 0.12, 0.45, 0.28), Vector3(s * 0.12, 0.33, foot), Vector3(s * 0.12, SINK + 0.05, foot - 0.01)], [0.09, 0.085, 0.074, 0.062, 0.05], TROUSERS)
			_blob(tool, Vector3(s * 0.125, SINK + 0.04, foot + 0.045), Vector3(0.052, 0.042, 0.095), INK, 6, 3)
		else: # weight on one leg
			var wide := 0.095 if s > 0.0 else 0.13
			_limb(tool, [Vector3(s * 0.07, 0.5, 0), Vector3(s * 0.085, 0.36, 0.01), Vector3(s * wide, 0.22, 0.025 if s < 0.0 else 0.0), Vector3(s * wide, 0.06, 0)], [0.085, 0.08, 0.062, 0.05], TROUSERS)
			_blob(tool, Vector3(s * (wide + 0.005), 0.04, 0.045), Vector3(0.052, 0.042, 0.095), INK, 6, 3)
		var raised := kind == SCARF or (kind == FLAG and s > 0.0)
		var elbow := Vector3(s * 0.225, 0.68, -0.025)
		var wrist := Vector3(s * 0.225, 0.525, 0.045)
		if sits:
			elbow = Vector3(s * 0.235, 0.69, 0.01)
			wrist = Vector3(s * 0.15, 0.565, 0.17)
		elif raised:
			elbow = Vector3(s * 0.33, 1.0, 0.03)
			wrist = Vector3(s * (0.3 if kind == SCARF else 0.36), 1.2, 0.07)
		var arm := 0.0 if raised else s
		var way := (wrist - elbow).normalized()
		_limb(tool, [Vector3(s * 0.155, 0.885, 0), Vector3(s * 0.19, 0.84, 0).lerp(elbow, 0.15), elbow, elbow + way * 0.06], [0.05, 0.062, 0.052, 0.054], SHIRT, 6, arm)
		_limb(tool, [elbow + way * 0.03, wrist], [0.043, 0.034], SLEEVE, 5, arm)
		# Mitten: a palm that is longer than wide, and the thumb.
		var palm := wrist + way * 0.05
		_limb(tool, [wrist - way * 0.01, palm, palm + way * 0.045, palm + way * 0.07], [0.028, 0.045, 0.04, 0.012], SKIN, 6, arm)
		_limb(tool, [palm - way * 0.02, palm + way * 0.03 + Vector3(-s * 0.045, 0, 0.03)], [0.022, 0.012], SKIN, 4, arm)
	_lathe(tool, [Vector2(0.44, 0.0), Vector2(0.44, 0.145), Vector2(0.58, 0.13), Vector2(0.80, 0.175), Vector2(0.895, 0.155), Vector2(0.945, 0.06)], SHIRT)
	_limb(tool, [Vector3(0, 0.9, 0), Vector3(0, 1.02, 0)], [0.052, 0.048], SKIN)
	_blob(tool, Vector3(0, 1.13, 0.015), Vector3(0.150, 0.165, 0.145), FACE, 12, 8)
	_blob(tool, Vector3(0, 1.165, -0.01), Vector3(0.185, 0.185, 0.18), HAIR, 14, 10)
	for s: float in [-1.0, 1.0]:
		_eye(tool, Vector3(s * 0.060, 1.093, 0.155), Vector2(0.027, 0.047), INK)
		_eye(tool, Vector3(s * 0.060 - 0.008, 1.113, 0.160), Vector2(0.009, 0.013), WHITE)
		_eye(tool, Vector3(s * 0.062, 1.158, 0.155), Vector2(0.034, 0.007), INK)
	_front(tool)
	# On their feet they shout, seated they smile.
	if sits:
		_eye(tool, Vector3(0, 1.03, 0.146), Vector2(0.032, 0.02), INK, 0.5)
	else:
		_eye(tool, Vector3(0, 1.022, 0.144), Vector2(0.026, 0.02), INK)
	if kind not in [SEATED_CAP, SUNHAT]:
		for item: Array in [[0.0, 0.25, 0.20], [0.9, 0.35, 0.17], [-0.9, 0.35, 0.17], [1.9, 0.55, 0.19], [-1.9, 0.55, 0.19], [PI, 0.5, 0.22], [2.5, 0.95, 0.17], [-2.5, 0.95, 0.17]]:
			_tuft(tool, item[0], item[1], item[2])
	match kind:
		SEATED_CAP: # in a darker tone of what they wear
			tool.set_color(Color(0.5, 0.42, 0.5))
			_limb(tool, [Vector3(0, 1.2, -0.01), Vector3(0, 1.27, -0.01), Vector3(0, 1.34, -0.01), Vector3(0, 1.37, -0.01)], [0.196, 0.19, 0.125, 0.0], SHIRT, 10)
			_blob(tool, Vector3(0, 1.205, 0.2), Vector3(0.12, 0.018, 0.1), SHIRT, 8, 3)
		SUNHAT:
			_limb(tool, [Vector3(0, 1.225, -0.01), Vector3(0, 1.205, -0.01), Vector3(0, 1.235, -0.01), Vector3(0, 1.33, -0.01), Vector3(0, 1.375, -0.01)], [0.19, 0.31, 0.195, 0.16, 0.0], WHITE, 12)
			_limb(tool, [Vector3(0, 1.232, -0.01), Vector3(0, 1.268, -0.01)], [0.2, 0.188], SHIRT, 12)
		SCARF: # stretched overhead between both hands, in stripes
			for i in 6:
				var from := Vector3(lerpf(-0.36, 0.36, i / 6.0), 1.27, 0.09)
				var to := Vector3(lerpf(-0.36, 0.36, (i + 1) / 6.0), 1.27, 0.09)
				var sag := 0.05
				from.y -= sag * (1.0 - pow(from.x / 0.36, 2.0)) - 0.13
				to.y -= sag * (1.0 - pow(to.x / 0.36, 2.0)) - 0.13
				_cloth(tool, from, to, 0.13, SHIRT if i % 2 == 0 else WHITE)
		FLAG:
			_limb(tool, [Vector3(0.355, 1.1, 0.06), Vector3(0.42, 1.85, 0.14)], [0.011, 0.011], INK, 4)
			for i in 3: # rippling away from the pole, a pale band in the middle
				var from := Vector3(0.418 - i * 0.15, 1.82, 0.137 + 0.03 * (i % 2))
				var to := Vector3(0.418 - (i + 1) * 0.15, 1.82, 0.137 + 0.03 * ((i + 1) % 2))
				_cloth(tool, to, from, 0.3, SHIRT if i != 1 else WHITE)
	_figures[kind] = tool.commit()
	return _figures[kind]


## Tapered tube through a few points, closed at its far end by the taper or by what it runs into.
static func _limb(tool: SurfaceTool, points: Array[Vector3], radii: Array[float], layer: int, sides := 6, arm := 0.0) -> void:
	var rings: Array[Array] = []
	for i in points.size():
		var along := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var across := along.cross(Vector3.BACK if absf(along.z) < 0.8 else Vector3.UP).normalized()
		var over := across.cross(along)
		var ring: Array[Vector3] = []
		for j in sides:
			ring.append(across * cos(TAU * j / sides) + over * sin(TAU * j / sides))
		rings.append(ring)
	tool.set_uv2(Vector2(layer, 0))
	tool.set_uv(Vector2(arm, 0))
	for i in points.size() - 1:
		for j in sides:
			for c: Vector2i in [Vector2i(j, i), Vector2i(j + 1, i), Vector2i(j, i + 1), Vector2i(j + 1, i), Vector2i(j + 1, i + 1), Vector2i(j, i + 1)]:
				var out: Vector3 = rings[c.y][c.x % sides]
				tool.set_normal(out)
				tool.add_vertex(points[c.y] + out * radii[c.y])


## A strip hanging `drop` below the line from one point to the other, seen from both sides.
static func _cloth(tool: SurfaceTool, from: Vector3, to: Vector3, drop: float, layer: int) -> void:
	var down := Vector3.DOWN * drop
	tool.set_uv2(Vector2(layer, 0))
	tool.set_uv(Vector2.ZERO)
	for face: Array in [[Vector3.BACK, [from, to, from + down, to, to + down, from + down]], [Vector3.FORWARD, [to, from, from + down, to, from + down, to + down]]]:
		tool.set_normal((face[0] + Vector3.UP * 0.7).normalized())
		for p: Vector3 in face[1]:
			tool.add_vertex(p)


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


## What shows in an open collar, from the neck to the waist: a pale shirt, a dark one or nothing, as the shader picks.
static func _front(tool: SurfaceTool) -> void:
	tool.set_uv2(Vector2(FRONT, 0))
	tool.set_uv(Vector2.ZERO)
	tool.set_normal(Vector3(0, 0.45, 0.9))
	for p: Vector3 in [Vector3(-0.05, 0.9, 0.108), Vector3(0.05, 0.9, 0.108), Vector3(0.036, 0.8, 0.12), Vector3(-0.05, 0.9, 0.108), Vector3(0.036, 0.8, 0.12), Vector3(-0.036, 0.8, 0.12), Vector3(-0.036, 0.8, 0.12), Vector3(0.036, 0.8, 0.12), Vector3(0.0, 0.62, 0.1)]:
		tool.add_vertex(p)


## Flat oval, or only the lower `share` of its turn.
static func _eye(tool: SurfaceTool, at: Vector3, half: Vector2, layer: int, share := 1.0) -> void:
	for i in 8:
		for k: int in [-1, i + 1, i]:
			var a := PI + TAU * share * k / 8.0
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
