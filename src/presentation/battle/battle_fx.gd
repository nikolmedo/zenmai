class_name BattleFx
extends Node3D
## Effects drawn as painted shapes that grow and shrink. Time comes from the scene, so hit-stop and
## fast playback affect everything alike.

const HOT: Array[Color] = [Color("ffd36b"), Color("ff9a4d"), Color("fff6dc")]
const STEEL: Array[Color] = [Color("8d93a8"), Color("c4c9d6"), Color("565c74")]
const _STROKES := preload("res://src/presentation/battle/strokes.gdshader")
const _LINES := preload("res://src/presentation/battle/speed_lines.gdshader")
const _DOME := preload("res://src/presentation/battle/dome.gdshader")

var view: Camera3D
var _live: Array[Dictionary] = []
var _domes := {} ## Battler -> MeshInstance3D
var _quad := QuadMesh.new()
var _shards: Array[Mesh] = [] ## broken armour, no two outlines alike
var _paper: Mesh
var _bolt: Mesh
var _streak: Mesh
var _gear: Mesh
var _sheet := CanvasLayer.new() ## speed lines, under the interface
var _burst := ColorRect.new()
var _burst_left := 0.0
var _burst_life := 1.0
var _hot := StandardMaterial3D.new() ## glowing metal: flat colour, no shadow


func _init() -> void:
	_quad.size = Vector2(2, 2)
	_hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hot.vertex_color_use_as_albedo = true
	_sheet.layer = 0
	_burst.set_anchors_preset(Control.PRESET_FULL_RECT)
	_burst.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_burst.material = ShaderMaterial.new()
	_burst.material.shader = _LINES
	_burst.visible = false
	_sheet.add_child(_burst)
	add_child(_sheet)
	var kit := MeshKit.new()
	for outline: Array in [[Vector2(-1, -0.45), Vector2(0.1, -0.7), Vector2(1.0, -0.25), Vector2(0.55, 0.5), Vector2(-0.6, 0.35)],
			[Vector2(-0.8, -0.6), Vector2(0.5, -0.8), Vector2(0.9, 0.2), Vector2(0.3, 0.8), Vector2(-0.6, 0.55)],
			[Vector2(-0.45, -1.0), Vector2(0.4, -0.6), Vector2(0.5, 0.95), Vector2(-0.25, 0.4)]]:
		kit = MeshKit.new()
		kit.plate(outline, 0.16, Color.WHITE, Transform3D.IDENTITY, 1, 0.05)
		_shards.append(kit.to_mesh())
	kit = MeshKit.new()
	kit.plate([Vector2(-1, -0.5), Vector2(1, -0.5), Vector2(1, 0.5), Vector2(-1, 0.5)], 0.05, Color.WHITE)
	_paper = kit.to_mesh()
	kit = MeshKit.new()
	kit.plate(hexagon(0.62), 0.5, Color.WHITE, MeshKit.at(Vector3(0, 0, 0.75)), 1, 0.06)
	kit.tube([Vector3(0, 0, 0.6), Vector3(0, 0, -0.9)], [0.3, 0.3], Color.WHITE, 1.0, Vector3.UP, 8, 1)
	_bolt = kit.to_mesh()
	kit = MeshKit.new()
	kit.ball(Vector3.ZERO, Vector3(0.05, 0.05, 1.0), Color.WHITE, Vector3.ZERO, 6)
	_streak = kit.to_mesh()
	kit = MeshKit.new()
	kit.plate(gear_outline(9), 0.4, Color.WHITE, Transform3D.IDENTITY, 1, 0.05)
	_gear = kit.to_mesh()


static func hexagon(radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 6:
		points.append(Vector2.from_angle(TAU * (i + 0.5) / 6.0) * radius)
	return points


static func gear_outline(teeth: int, depth := 0.22) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in teeth:
		for step: Array in [[0.0, 1.0 - depth], [0.22, 1.0], [0.5, 1.0], [0.72, 1.0 - depth]]:
			points.append(Vector2.from_angle(TAU * (i + step[0]) / teeth) * step[1])
	return points


func tick(delta: float) -> void:
	if _burst_left > 0.0:
		_burst_left -= delta
		_burst.visible = _burst_left > 0.0
		_burst.material.set_shader_parameter("t", 1.0 - _burst_left / _burst_life)
	for item in _live.duplicate():
		item.age += delta
		if item.age < 0.0:
			continue
		var t := minf(item.age / item.life, 1.0)
		item.node.visible = true
		item.update.call(t)
		if t >= 1.0:
			item.node.queue_free()
			_live.erase(item)


func _run(node: Node3D, life: float, update: Callable, delay := 0.0) -> void:
	add_child(node)
	node.visible = delay <= 0.0
	if node.visible:
		update.call(0.0) # hit-stop may hold this very frame
	_live.append({"node": node, "life": life, "age": -delay, "update": update})


# --- Building blocks ---

func stroke(kind: int, at: Vector3, size: float, color: Color, life: float, flat := false, roll := 0.0, delay := 0.0, core := Color.WHITE, drift := Vector3.ZERO) -> void:
	var node := MeshInstance3D.new()
	node.mesh = _quad
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = _STROKES
	mat.set_shader_parameter("kind", kind)
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("core", core)
	mat.set_shader_parameter("turn", randf() * TAU)
	mat.render_priority = 1
	node.material_override = mat
	_run(node, life, func(t: float) -> void:
		mat.set_shader_parameter("t", t)
		var basis := Basis.from_euler(Vector3(-PI / 2, 0, 0)) if flat else view.global_basis * Basis(Vector3.BACK, roll)
		node.global_transform = Transform3D(basis.scaled(Vector3.ONE * size), at + drift * (1.0 - pow(1.0 - t, 3.0))), delay)


## Radial lines that rush towards a point of the scene.
func speed_lines(at: Vector3, power: float, life: float) -> void:
	var screen := view.get_viewport().get_visible_rect().size
	_burst.material.set_shader_parameter("centre", view.unproject_position(at) / screen)
	_burst.material.set_shader_parameter("aspect", screen.x / screen.y)
	_burst.material.set_shader_parameter("power", power)
	_burst.material.set_shader_parameter("roll", randf() * 50.0)
	_burst.material.set_shader_parameter("t", 0.0)
	_burst_life = life
	_burst_left = life
	_burst.visible = true


## Drawn billows pushed outwards from a point.
func smoke(at: Vector3, count: int, size: float, power: float, life: float, tone := Color("c9ced8"), delay := 0.0, aim := Vector3.ZERO) -> void:
	for i in count:
		var a := TAU * (i + randf() * 0.6) / count
		var way := aim * randf_range(0.7, 1.3) if aim != Vector3.ZERO else Vector3(cos(a), randf_range(0.15, 0.55), sin(a))
		stroke(4, at + way * 0.06, size * randf_range(0.75, 1.2), tone, life * randf_range(0.8, 1.15), false, 0.0, delay + i * 0.012, tone.lightened(0.55), way * power)


## Many equal pieces with ballistic motion that shrink away. `pull` is gravity, `spread` the launch cone (1 = sphere).
func swarm(mesh: Mesh, count: int, at: Vector3, colors: Array, options := {}) -> void:
	var size: float = options.get("size", 0.06)
	var push: float = options.get("speed", 2.0)
	var pull: float = options.get("pull", 4.0)
	var drag: float = options.get("drag", 1.5)
	var aim: Vector3 = options.get("aim", Vector3.UP)
	var spread: float = options.get("spread", 1.0)
	var life: float = options.get("life", 0.7)
	var along: bool = options.get("along", false)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = mesh
	multi.instance_count = count
	var speeds := PackedVector3Array()
	var axes := PackedVector3Array()
	var scales := PackedFloat32Array()
	for i in count:
		var way := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized()
		speeds.append(aim.lerp(way, spread).normalized() * push * randf_range(0.55, 1.1))
		axes.append(way)
		scales.append(size * randf_range(0.6, 1.25))
		multi.set_instance_color(i, (colors[i % colors.size()] as Color).srgb_to_linear())
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override = _hot if options.get("hot", false) else Toon.robot_material(Color.WHITE, {"gloss": 0.56, "metal": 0.9, "rim": 0.16, "grain": 0.45})
	node.custom_aabb = AABB(at - Vector3.ONE * 5.0, Vector3.ONE * 10.0)
	_run(node, life, func(t: float) -> void:
		var s := t * life
		var travel := (1.0 - exp(-drag * s)) / drag
		for i in count:
			var p := at + speeds[i] * travel + Vector3.DOWN * pull * s * s * 0.5
			var falling := speeds[i] * exp(-drag * s) + Vector3.DOWN * pull * s
			if p.y < 0.03:
				p.y = 0.03
			var basis := Basis(axes[i], s * 9.0 + i)
			if along and falling.length() > 0.05:
				basis = Basis.looking_at(falling, Vector3.UP if absf(falling.normalized().y) < 0.98 else Vector3.RIGHT)
			var k: float = scales[i] * (1.0 - t * t) * minf(t * 14.0 + 0.35, 1.0)
			multi.set_instance_transform(i, Transform3D(basis.scaled(Vector3.ONE * maxf(k, 0.0001)), p)), options.get("delay", 0.0))


func confetti(at: Vector3, delay: float) -> void:
	swarm(_paper, 26, at, [Toon.VERMILION, Toon.SEA, Color("ffc65c"), Color.WHITE],
		{"size": 0.04, "speed": 1.8, "pull": 1.4, "drag": 2.5, "life": 2.6, "delay": delay})


func dust(at: Vector3, amount := 9, power := 1.4) -> void:
	smoke(at, ceili(amount * 0.6), 0.19 + power * 0.035, power * 0.34, 0.5)


func sparks(at: Vector3, count: int, way: Vector3, force := 4.5) -> void:
	swarm(_streak, count, at, HOT, {"size": 0.17, "speed": force * 1.2, "pull": 7.0, "drag": 1.6, "aim": way + Vector3.UP * 0.4,
		"spread": 0.6, "life": 0.42, "along": true, "hot": true})


# --- Attacks ---

func impact(element: String, at: Vector3, strong: bool, way: Vector3) -> void:
	var big := 1.3 if strong else 1.0
	if strong:
		stroke(5, at, 1.5, Color("fff6dc"), 0.22, false, randf_range(-0.5, 0.5))
	match element:
		"slash":
			for i in (3 if strong else 2):
				stroke(1, at, 0.74 * big, Color("35b9d8"), 0.34, false, [-0.6, PI + 0.65, 0.1][i], i * 0.06, Color("f4ffff"))
			sparks(at, 10, way)
		"shot":
			stroke(2, at, 0.42 * big, Color("ff8a3d"), 0.24, false, 0.0, 0.0, Color("fff3c9"))
			sparks(at, 10, -way, 3.4)
			smoke(at, 3, 0.2, 0.35, 0.5, Color("aeb4c2"), 0.08)
			if strong:
				stroke(0, at, 0.8, Color("ffb83d"), 0.3)
		"spark":
			stroke(2, at, 0.48 * big, Color("4f8dff"), 0.28, false, 0.0, 0.0, Color("f1faff"))
			for i in 5:
				var out := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).normalized() * 0.6 * big
				bolt(at, at + out, 0.32, 0.014)
		_:
			stroke(2, at, 0.56 * big, Color("ffa62e"), 0.26, false, 0.0, 0.0, Color("fff9e6"))
			stroke(0, at, 0.75 * big, Color("fff0c4"), 0.3, false, 0.0, 0.04)
			sparks(at, 12, way)
			# Piston exhaust escapes to both sides of the blow.
			var side := way.cross(Vector3.UP).normalized()
			for s: float in [-1.0, 1.0]:
				smoke(at, 3, 0.13 * big, 0.55 * big, 0.42, Color("c9ced8"), 0.03, side * s)


func flare(at: Vector3, way: Vector3) -> void:
	stroke(2, at, 0.32, Color("ffc65c"), 0.16, false, 0.0, 0.0, Color.WHITE)
	swarm(_streak, 5, at, HOT, {"size": 0.07, "speed": 3.0, "aim": way, "spread": 0.25, "life": 0.2, "along": true, "hot": true})
	swarm(_bolt, 1, at, [Toon.BRASS], {"size": 0.035, "speed": 2.2, "pull": 9.0, "aim": Vector3.UP + way.cross(Vector3.UP), "spread": 0.2, "life": 0.7})


## Short burst of tracers. The last one lands at `life`, when the caller plays the impact.
func tracers(from: Vector3, to: Vector3, life: float) -> void:
	const ROUNDS := 4
	var way := (to - from).normalized()
	var flight := life * 0.55
	for i in ROUNDS:
		var node := MeshInstance3D.new()
		node.mesh = _streak
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.material_override = Toon.material(Color("ffb648") if i % 2 == 0 else Color("fff0c4"), {"glow": 0.95, "rim": 0.0})
		var goal := to + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.07
		var aim := Basis.looking_at(way).scaled_local(Vector3(0.13, 0.13, 0.32))
		var fired := [false]
		_run(node, flight, func(t: float) -> void:
			if not fired[0]:
				fired[0] = true
				flare(from, way)
			node.global_transform = Transform3D(aim, from.lerp(goal, t)), i * (life - flight) / (ROUNDS - 1))


## Jagged ribbon that redraws itself a few times.
func bolt(from: Vector3, to: Vector3, life: float, width := 0.02, delay := 0.0) -> void:
	var mesh := ImmediateMesh.new()
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var last := [-1]
	_run(node, life, func(t: float) -> void:
		var beat := int(t * life / 0.05)
		if beat == last[0]:
			return
		last[0] = beat
		mesh.clear_surfaces()
		var points := PackedVector3Array()
		var steps := maxi(int(from.distance_to(to) * 7.0), 4)
		var sway := minf(from.distance_to(to) * 0.12, 0.13)
		for i in steps + 1:
			var p := from.lerp(to, float(i) / steps)
			if i > 0 and i < steps:
				p += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * sway
			points.append(p)
		for layer: Array in [[width * 1.9, Color("1d47b8"), 0.012], [width * 1.25, Color("4b8dff"), 0.006], [width * 0.6, Color("f1faff"), 0.0]]:
			mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, mat)
			for i in points.size():
				var way := (points[mini(i + 1, steps)] - points[maxi(i - 1, 0)]).normalized()
				var look := (view.global_position - points[i]).normalized()
				var side: Vector3 = way.cross(look).normalized() * layer[0] * (0.25 if i in [0, steps] else 1.0) * (1.0 - t * 0.5)
				for s: float in [-1.0, 1.0]:
					mesh.surface_set_color(layer[1])
					mesh.surface_add_vertex(points[i] + side * s - look * layer[2])
			mesh.surface_end(), delay)


## A part gives way: plates keep the paint of the piece they came from.
func shatter(at: Vector3, colors: Array, way: Vector3) -> void:
	stroke(2, at, 0.62, Color("ffb02e"), 0.26, false, 0.0, 0.0, Color("fff3c9"))
	stroke(0, at, 0.62, Color("fff0c4"), 0.3, false, 0.0, 0.05)
	sparks(at, 18, way, 5.5)
	for i in _shards.size():
		var mix: Array = [colors[0], colors[0], colors[(i + 1) % colors.size()]]
		swarm(_shards[i], 5, at, mix, {"size": [0.135, 0.105, 0.09][i], "speed": 3.4 + i * 0.5, "pull": 8.0, "drag": 0.7, "aim": way * 0.5 + Vector3.UP, "spread": 0.7, "life": 1.25})
	swarm(_bolt, 5, at, STEEL, {"size": 0.032, "speed": 3.6, "pull": 9.0, "drag": 0.5, "aim": Vector3.UP, "spread": 0.7, "life": 1.3})
	smoke(at, 5, 0.24, 0.5, 0.7, Color("8f94a6"), 0.12)


# --- Support ---

## A power crank locks onto the backpack and ratchets the mainspring.
func winding(who: Battler, life: float) -> void:
	var kit := MeshKit.new()
	kit.tube([Vector3(0, 0, 0.0), Vector3(0, 0, 0.3)], [0.03, 0.03], STEEL[0], 1.0, Vector3.UP, 8, 1)
	kit.plate(hexagon(0.085), 0.09, STEEL[2], MeshKit.at(Vector3(0, 0, 0.32)), 1, 0.012)
	for side: float in [-1.0, 1.0]:
		kit.rbox(Vector3(side * 0.13, 0, 0.32), Vector3(0.16, 0.05, 0.045), 0.012, Toon.BRASS)
		kit.plate([Vector2(-0.05, -0.1), Vector2(0.03, -0.1), Vector2(0.06, -0.05), Vector2(0.06, 0.05), Vector2(0.03, 0.1), Vector2(-0.05, 0.1)],
			0.07, Toon.BRASS, MeshKit.at(Vector3(side * 0.24, 0, 0.32), Vector3(0, 0, 0.0 if side > 0.0 else 180.0)), 1, 0.012)
	var node := MeshInstance3D.new()
	node.mesh = kit.to_mesh()
	node.material_override = Toon.robot_material(Color.WHITE, {"gloss": 0.85, "metal": 1.0, "rim": 0.22, "grain": 0.55, "glow": 0.10})
	var back := who.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.62, 0.3))
	_run(node, life, func(t: float) -> void:
		var size := minf(t * 7.0, 1.0) * minf((1.0 - t) * 7.0, 1.0)
		var ratchet := floorf(t * 9.0) + smoothstep(0.35, 1.0, fmod(t * 9.0, 1.0))
		node.global_transform = back * Transform3D(Basis(Vector3.BACK, -ratchet * PI / 3.0).scaled(Vector3.ONE * maxf(size, 0.001)), Vector3.ZERO))
	coil(who, Toon.BRASS, life * 0.9, 0.1)


func coil(who: Battler, color: Color, life := 0.8, delay := 0.0) -> void:
	var points := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 33:
		var a := TAU * i / 8.0
		points.append(Vector3(cos(a) * 0.5, i * 0.03, sin(a) * 0.5))
		radii.append(0.013)
	var kit := MeshKit.new()
	kit.tube(points, radii, Color.WHITE, 1.0, Vector3.UP, 6, 2)
	var node := MeshInstance3D.new()
	node.mesh = kit.to_mesh()
	node.material_override = Toon.robot_material(color, {"gloss": 0.72, "metal": 1.0, "rim": 0.20, "grain": 0.40, "glow": 0.35})
	var foot := who.global_position
	_run(node, life, func(t: float) -> void:
		var stretch := lerpf(0.15, 1.25, 1.0 - pow(1.0 - t, 3.0))
		var girth := lerpf(1.3, 0.9, t) * minf((1.0 - t) * 5.0, 1.0)
		node.global_transform = Transform3D(Basis(Vector3.UP, t * 9.0).scaled(Vector3(girth, stretch, girth) + Vector3.ONE * 0.001), foot), delay)


func mend(at: Vector3) -> void:
	swarm(_gear, 7, at + Vector3.DOWN * 0.15, [Toon.BRASS, Toon.LEAF], {"size": 0.06, "speed": 1.3, "pull": -1.0, "aim": Vector3.UP, "spread": 0.55, "life": 1.0})
	sparks(at, 12, Vector3.UP, 2.6)
	stroke(0, at, 0.5, Toon.LEAF, 0.55)


func seal(who: Battler) -> void:
	stroke(3, who.spot("head") + Vector3.UP * 0.02, 0.55, Toon.VERMILION, 1.1)


## Beads of stolen winding travelling along a loose thread.
func siphon(from: Vector3, to: Vector3, life: float) -> void:
	const BEADS := 12
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = _gear
	multi.instance_count = BEADS
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = Toon.robot_material(Toon.BRASS, {"gloss": 0.85, "metal": 1.0, "rim": 0.20, "grain": 0.45, "glow": 0.28})
	node.custom_aabb = AABB(Vector3.ONE * -12.0, Vector3.ONE * 24.0)
	var top := (from + to) * 0.5 + Vector3.UP * 0.8
	_run(node, life, func(t: float) -> void:
		for i in BEADS:
			var k := clampf(t * 1.7 - i * 0.055, 0.0, 1.0)
			var p := from.lerp(top, k).lerp(top.lerp(to, k), k)
			var size := 0.075 * sin(k * PI) + 0.0001
			multi.set_instance_transform(i, Transform3D(Basis(Vector3.UP, k * 8.0 + i).scaled(Vector3.ONE * size), p)))


## Guard stays up until the fighter's next turn, so domes live outside the timed list.
func set_dome(who: Battler, up: bool) -> void:
	if up == _domes.has(who):
		return
	if not up:
		var old: MeshInstance3D = _domes[who]
		_domes.erase(who)
		var fold := create_tween()
		fold.tween_property(old.material_override, "shader_parameter/t", 0.0, 0.25)
		fold.tween_callback(old.queue_free)
		return
	var node := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.8
	ball.height = 2.7
	node.mesh = ball
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = _DOME
	mat.set_shader_parameter("t", 0.0)
	node.material_override = mat
	node.position = Vector3(0, -0.02, 0)
	who.add_child(node)
	_domes[who] = node
	create_tween().tween_property(mat, "shader_parameter/t", 1.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
