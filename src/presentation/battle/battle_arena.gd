class_name BattleArena
extends Node3D
## Stages built in code. Fighters stand near the origin along Z; the camera mostly looks towards -Z.

const PALE := Color("efe3cc")
const STONE := Color("c9c3cf")
const ROOF := Color("3f6f8f")
const SKY := "res://src/presentation/world/sky/"

var _movers: Array[Callable] = [] ## called with the scene clock
var _clock := 0.0
var _boards: Array[Dictionary] = [] ## score screens of the stadium
var _rng := RandomNumberGenerator.new()


static func kind_for(rival_id: String) -> String:
	if rival_id.begins_with("copa_"):
		return "stadium"
	return {"silentes_muelle": "dock", "silentes_santuario": "shrine", "faro": "lighthouse"}.get(rival_id, "plaza")


func build(kind: String) -> void:
	_rng.seed = 1111
	match kind:
		"stadium":
			_open_air()
			_stadium()
		"dock":
			_open_air()
			_dock()
		"shrine":
			_open_air()
			_shrine()
		"lighthouse":
			_lighthouse()
		_:
			_open_air()
			_plaza()


func tick(delta: float) -> void:
	_clock += delta
	for mover in _movers:
		mover.call(_clock)


# --- Helpers ---

func _open_air() -> void:
	Toon.add_daylight(self)
	if not ResourceLoader.exists(SKY + "sky.gdshader") or not ResourceLoader.exists(SKY + "clouds.png"):
		return
	for child in get_children():
		if child is WorldEnvironment:
			var mat := ShaderMaterial.new()
			mat.shader = load(SKY + "sky.gdshader")
			mat.set_shader_parameter("clouds", load(SKY + "clouds.png"))
			var sky := Sky.new()
			sky.sky_material = mat
			sky.process_mode = Sky.PROCESS_MODE_QUALITY
			sky.radiance_size = Sky.RADIANCE_SIZE_32
			child.environment.sky = sky
			child.environment.background_mode = Environment.BG_SKY


func _place(mesh: Mesh, outline := 2.0, at := Vector3.ZERO, options := {}) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	var look := {"outline": outline, "rim": 0.0}
	look.merge(options, true)
	node.material_override = Toon.material(Color.WHITE, look)
	add_child(node)
	return node


func _plane(color: Color, size: Vector2, y := 0.0) -> void:
	var mesh := PlaneMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position.y = y
	node.material_override = Toon.material(color, {"rim": 0.0})
	add_child(node)


func _sea(y: float) -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(400, 400)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position.y = y
	node.material_override = ShaderMaterial.new()
	node.material_override.shader = preload("res://src/presentation/battle/sea.gdshader")
	add_child(node)


static func _drum_shape(kit: MeshKit, at: Vector3, radius: float, height: float, color: Color, top := -1.0, segs := 40) -> void:
	var r2 := radius if top < 0.0 else top
	kit.lathe([Vector2(0, 0), Vector2(radius, 0), Vector2(radius, 0.001), Vector2(r2, height - 0.001), Vector2(r2, height), Vector2(0, height)],
		color, MeshKit.at(at), 1.0, 1.0, 1, [], segs)


static func _annulus(kit: MeshKit, y: float, inner: float, outer: float, height: float, color: Color, segs := 48) -> void:
	kit.lathe([Vector2(outer, y - height), Vector2(outer, y - 0.02), Vector2(outer - 0.02, y), Vector2(inner + 0.02, y), Vector2(inner, y - 0.02), Vector2(inner, y - height)],
		color, Transform3D.IDENTITY, 1.0, 1.0, 1, [], segs)


static func _around(angle: float, radius: float, y := 0.0) -> Vector3:
	return Vector3(sin(angle) * radius, y, -cos(angle) * radius)


## Rounded tree crown made of overlapping balls.
func _tree(kit: MeshKit, at: Vector3, size: float, leaf := Toon.LEAF) -> void:
	kit.tube([at, at + Vector3(0.1, 1.0, 0) * size, at + Vector3(0, 2.0, 0.1) * size], [0.18 * size, 0.13 * size, 0.1 * size], Toon.WOOD)
	for i in 7:
		var a := TAU * i / 6.0
		var out := Vector3(cos(a) * 0.75, 2.2 + 0.25 * sin(i * 2.4), sin(a) * 0.75) if i < 6 else Vector3(0, 2.95, 0)
		kit.ball(at + out * size, Vector3(0.8, 0.62, 0.8) * size, leaf.lightened(0.14) if i == 6 else leaf.darkened(0.06 * (i % 3)), Vector3.ZERO, 14)


## String of light bulbs or pennants hanging between two points.
func _garland(kit: MeshKit, from: Vector3, to: Vector3, count: int, bulbs: bool) -> void:
	var points := PackedVector3Array()
	for i in 9:
		var t := i / 8.0
		points.append(from.lerp(to, t) + Vector3.DOWN * sin(t * PI) * from.distance_to(to) * 0.09)
	var radii := PackedFloat32Array()
	radii.resize(9)
	radii.fill(0.02)
	kit.tube(points, radii, Toon.INK, 1.0, Vector3.UP, 5, 1)
	var tones: Array[Color] = [Toon.VERMILION, Toon.CREAM, Toon.SEA, Color("ffc65c")]
	for i in count:
		var t := (i + 0.5) / count
		var p := from.lerp(to, t) + Vector3.DOWN * sin(t * PI) * from.distance_to(to) * 0.09
		if bulbs:
			kit.rbox(p + Vector3.DOWN * 0.08, Vector3(0.09, 0.14, 0.09), 0.02, Toon.INK)
			kit.ball(p + Vector3.DOWN * 0.24, Vector3(0.13, 0.15, 0.13), Color("ffe6a0"), Vector3.ZERO, 10)
		else:
			var side := (to - from).normalized()
			kit.plate([Vector2(-0.2, 0), Vector2(0.2, 0), Vector2(0, -0.48)], 0.02, tones[i % 4],
				Transform3D(Basis(side, Vector3.UP, side.cross(Vector3.UP)), p), 1)


# --- Stadium ---

## Shape between two regular hexagons of apothem `inner` and `outer`, flat side towards the camera.
func _hex_band(kit: MeshKit, y: float, inner: float, outer: float, thick: float, color: Color, inset := 0.0) -> void:
	for i in 6:
		var a := TAU * i / 6.0
		var near := inner * tan(PI / 6.0) - inset
		var far := outer * tan(PI / 6.0) - inset
		kit.plate([Vector2(-near, inner), Vector2(near, inner), Vector2(far, outer), Vector2(-far, outer)], thick, color,
			Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, -PI / 2), Vector3(0, y - thick * 0.5, 0)), 1, 0.012)


## Triangular steel truss with zigzag bracing.
func _truss(kit: MeshKit, from: Vector3, to: Vector3, gauge: float, color: Color) -> void:
	var way := (to - from).normalized()
	var side := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
	var up := side.cross(way)
	var rails: Array[Vector3] = [side * gauge * 0.5, -side * gauge * 0.5, up * gauge * 0.85]
	var radii: PackedFloat32Array = [gauge * 0.1, gauge * 0.1]
	for rail in rails:
		kit.tube([from + rail, to + rail], radii, color, 1.0, up, 6, 1)
	var bays := maxi(int(from.distance_to(to) / (gauge * 1.5)), 2)
	radii = [gauge * 0.055, gauge * 0.055]
	for i in bays:
		var a := from.lerp(to, float(i) / bays)
		var b := from.lerp(to, float(i + 1) / bays)
		for k in 3:
			kit.tube([a + rails[k], b + rails[(k + 1) % 3]], radii, color, 1.0, up, 4, 1)


func _stadium() -> void:
	const STEEL := Color("dfe5ee")
	const FRAME := Color("4b5876")
	_plane(Color("8d9ab8"), Vector2(140, 140), -0.75)
	# Raised hexagonal ring of armoured floor plates.
	var kit := MeshKit.new()
	_hex_band(kit, -0.02, 0.0, 6.4, 0.5, FRAME)
	_hex_band(kit, -0.3, 6.3, 7.1, 0.4, STEEL)
	_place(kit.to_mesh())
	kit = MeshKit.new()
	_hex_band(kit, 0.0, 0.0, 1.25, 0.06, Color("f3f1ea"), 0.012)
	for ring: Array in [[1.3, 2.9, Color("dcdfe6")], [2.95, 4.55, Color("eeece6")], [4.6, 5.55, Color("dcdfe6")]]:
		_hex_band(kit, 0.0, ring[0], ring[1], 0.06, ring[2], 0.02)
	for i in 6:
		var a := TAU * i / 6.0
		var turn := Basis(Vector3.UP, -a)
		for x: float in [-1.0, 1.0]:
			for r: float in [3.1, 4.4]:
				kit.ball(turn * Vector3(x * r * 0.5, 0.0, -r), Vector3(0.05, 0.015, 0.05), FRAME, Vector3.ZERO, 8)
	_place(kit.to_mesh(), 1.0)
	kit = MeshKit.new()
	_hex_band(kit, 0.012, 1.02, 1.14, 0.02, Toon.VERMILION)
	_hex_band(kit, 0.012, 4.52, 4.63, 0.02, Toon.INDIGO)
	for i in 6:
		# Hazard chevrons on the lip.
		var turn := Basis(Vector3.UP, -TAU * i / 6.0)
		for n in 13:
			kit.plate([Vector2(-0.19, 5.68), Vector2(0.05, 5.68), Vector2(0.26, 6.28), Vector2(0.02, 6.28)], 0.02, Color("f2b632") if n % 2 == 0 else Toon.INK,
				Transform3D(turn * Basis(Vector3.RIGHT, -PI / 2), turn * Vector3((n - 6) * 0.47, 0.0, 0.0)), 1, 0.004)
	_place(kit.to_mesh(), 0.0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Glowing edge of the ring and corner pylons.
	kit = MeshKit.new()
	_hex_band(kit, -0.13, 6.38, 6.46, 0.08, Color.WHITE)
	for i in 6:
		kit.rbox(_around(TAU * (i + 0.5) / 6.0, 7.35, 0.62), Vector3(0.34, 0.5, 0.34), 0.03, Color.WHITE, Vector3(0, -60.0 * (i + 0.5), 0))
	_place(kit.to_mesh(), 0.0).material_override = Toon.material(Color("3fc4dc"), {"glow": 0.35, "rim": 0.0})
	kit = MeshKit.new()
	for i in 6:
		var turn := Vector3(0, -60.0 * (i + 0.5), 0)
		var foot := _around(TAU * (i + 0.5) / 6.0, 7.35)
		kit.rbox(foot + Vector3.UP * -0.1, Vector3(0.8, 0.9, 0.8), 0.08, STEEL, turn, Vector2(0.7, 0.7))
		kit.rbox(foot + Vector3.UP * 0.98, Vector3(0.62, 0.22, 0.62), 0.05, FRAME, turn)
	_place(kit.to_mesh())

	# Stands: hexagonal terraces behind a wall of light panels.
	kit = MeshKit.new()
	for step in 5:
		_hex_band(kit, 1.0 + step * 0.8, 9.6 + step * 1.35, 11.0 + step * 1.35, 0.8 + step * 0.8, Color("c3cbdc") if step % 2 else Color("d5dbe7"))
	_hex_band(kit, 1.35, 9.35, 9.62, 2.2, STEEL)
	_hex_band(kit, 6.0, 16.4, 17.0, 6.8, FRAME)
	_place(kit.to_mesh())
	kit = MeshKit.new()
	var tones: Array[Color] = [Toon.VERMILION, Toon.INDIGO, Toon.SEA]
	for i in 6:
		var turn := Basis(Vector3.UP, -TAU * i / 6.0)
		for n in 5:
			var at := turn * Vector3((n - 2) * 2.05, 0.4, -9.3)
			kit.plate([Vector2(-0.95, -0.42), Vector2(0.8, -0.42), Vector2(0.95, -0.27), Vector2(0.95, 0.42), Vector2(-0.8, 0.42), Vector2(-0.95, 0.27)],
				0.06, tones[(i + n) % 3], Transform3D(turn, at), 1)
	_place(kit.to_mesh(), 1.5)

	# Light rig: hexagonal truss hung from six masts, with floodlights aimed at the ring.
	var white := Color("eef2f7")
	kit = MeshKit.new()
	var corners := PackedVector3Array()
	for i in 6:
		corners.append(_around(TAU * (i + 0.5) / 6.0, 10.6, 9.2))
	for i in 6:
		_truss(kit, corners[i], corners[(i + 1) % 6], 0.62, white)
		var mast := _around(TAU * (i + 0.5) / 6.0, 18.6, -0.7)
		_truss(kit, mast, mast + Vector3.UP * 13.0, 0.9, white)
		kit.tube([mast + Vector3.UP * 12.6, corners[i] + Vector3.UP * 0.4], [0.05, 0.05], FRAME, 1.0, Vector3.UP, 5, 1)
	_place(kit.to_mesh(), 1.2)
	kit = MeshKit.new()
	var lamps := MeshKit.new()
	for i in 6:
		for n in 4:
			var at := corners[i].lerp(corners[(i + 1) % 6], (n + 0.5) / 4.0) + Vector3.DOWN * 0.55
			var aim := Transform3D(Basis.looking_at(Vector3(0, 0.5, 0) - at), at)
			kit.plate([Vector2(-0.32, -0.24), Vector2(0.32, -0.24), Vector2(0.4, -0.16), Vector2(0.4, 0.16), Vector2(0.32, 0.24), Vector2(-0.32, 0.24), Vector2(-0.4, 0.16), Vector2(-0.4, -0.16)], 0.34, FRAME, aim, 1, 0.02)
			lamps.plate([Vector2(-0.3, -0.16), Vector2(0.3, -0.16), Vector2(0.3, 0.16), Vector2(-0.3, 0.16)], 0.04, Color("fff7da"), aim * MeshKit.at(Vector3(0, 0, -0.19)), 1, 0.005)
	_place(kit.to_mesh(), 1.2)
	_place(lamps.to_mesh(), 0.0, Vector3.ZERO, {"glow": 0.8})
	for i: int in [0, 1, 5]:
		_screen(i)
	_crowd()




func _screen(side: int) -> void:
	var turn := Basis(Vector3.UP, -TAU * side / 6.0)
	var holder := Node3D.new()
	holder.transform = Transform3D(turn, turn * Vector3(0, 7.2, -16.2)) * Transform3D(Basis(Vector3.RIGHT, 0.14), Vector3.ZERO)
	add_child(holder)
	var kit := MeshKit.new()
	kit.plate([Vector2(-4.6, -1.7), Vector2(4.2, -1.7), Vector2(4.6, -1.3), Vector2(4.6, 1.7), Vector2(-4.2, 1.7), Vector2(-4.6, 1.3)], 0.5, Color("4b5876"), MeshKit.at(Vector3(0, 0, -0.3)), 1, 0.05)
	var frame := _place(kit.to_mesh())
	frame.reparent(holder, false)
	kit = MeshKit.new()
	kit.plate([Vector2(-4.3, -1.45), Vector2(4.05, -1.45), Vector2(4.3, -1.2), Vector2(4.3, 1.45), Vector2(-4.05, 1.45), Vector2(-4.3, 1.2)], 0.1, Color("1c2a52"), MeshKit.at(Vector3.ZERO), 1, 0.01)
	var panel := _place(kit.to_mesh(), 0.0, Vector3.ZERO, {"rim": 0.0})
	panel.reparent(holder, false)
	var board := {}
	for item: Array in [["left", Vector3(-3.95, 0.85, 0.1), 80, Color("8fd8ff")], ["right", Vector3(3.95, 0.85, 0.1), 80, Color("ff9b7a")], ["middle", Vector3(0, -1.0, 0.1), 60, Color("fff3cf")]]:
		var text := Label3D.new()
		text.font = UiTheme.heading_font()
		text.font_size = item[2]
		text.pixel_size = 0.0085
		text.modulate = item[3]
		text.outline_size = 0
		text.position = item[1]
		text.shaded = false
		text.horizontal_alignment = {"left": HORIZONTAL_ALIGNMENT_LEFT, "right": HORIZONTAL_ALIGNMENT_RIGHT, "middle": HORIZONTAL_ALIGNMENT_CENTER}[item[0]]
		holder.add_child(text)
		board[item[0]] = text
	for team in 2:
		var bar := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(3.8, 0.42, 0.06)
		bar.mesh = box
		bar.material_override = Toon.material([Color("4fb6ff"), Color("ff6a45")][team], {"glow": 0.5, "rim": 0.0})
		bar.set_meta("pivot", Vector3(-3.95 if team == 0 else 3.95, 0.1, 0.1))
		holder.add_child(bar)
		board[team] = bar
	_boards.append(board)


func set_score(names: Array, ratios: Array, message: String) -> void:
	for board in _boards:
		board.left.text = names[0]
		board.right.text = names[1]
		board.middle.text = message
		for team in 2:
			var bar: MeshInstance3D = board[team]
			var k := maxf(ratios[team], 0.01)
			bar.scale.x = k
			bar.position = bar.get_meta("pivot") + Vector3((1.9 if team == 0 else -1.9) * k, 0, 0)


func _crowd() -> void:
	var body := MeshKit.new()
	body.lathe([Vector2(0, 0), Vector2(0.27, 0.02), Vector2(0.25, 0.35), Vector2(0.12, 0.58), Vector2(0, 0.6)], Color.WHITE, Transform3D.IDENTITY, 1.0, 0.8, 2, [], 10)
	var head := MeshKit.new()
	head.ball(Vector3(0, 0.76, 0), Vector3.ONE * 0.19, Color.WHITE, Vector3.ZERO, 10)
	var hair := MeshKit.new()
	hair.ball(Vector3(0, 0.83, -0.05), Vector3(0.21, 0.17, 0.2), Color.WHITE, Vector3.ZERO, 10)
	var palettes := [
		[Toon.VERMILION, Toon.CREAM, Toon.SEA, Color("ffc65c"), Toon.INDIGO, Toon.CORAL, Color("9cc5dd")],
		[Color("f3cfa8"), Color("e2b088"), Color("b57d57"), Color("8d5a3c")],
		[Color("2c2a3a"), Color("4a3328"), Color("7a4a2c"), Color("c9c3cf"), Toon.CREAM]]
	# Four groups cheer out of step, which reads as a wave for the price of a few nodes.
	var groups: Array[Array] = [[], [], [], []]
	for step in 5:
		var row := 10.35 + step * 1.35
		for side in 6:
			var turn := Basis(Vector3.UP, -TAU * side / 6.0)
			var seats := int(row * 1.15 / 0.78)
			for i in seats:
				if _rng.randf() < 0.13:
					continue
				var at := turn * Vector3((i - (seats - 1) * 0.5) * 0.78 + _rng.randf_range(-0.1, 0.1), 1.0 + step * 0.8, -row)
				groups[_rng.randi() % 4].append(Transform3D(turn.scaled(Vector3.ONE * _rng.randf_range(0.9, 1.15)), at))
	for g in 4:
		var holder := Node3D.new()
		add_child(holder)
		var kits := [body, head, hair]
		for layer in 3:
			var multi := MultiMesh.new()
			multi.transform_format = MultiMesh.TRANSFORM_3D
			multi.use_colors = true
			multi.mesh = kits[layer].to_mesh()
			multi.instance_count = groups[g].size()
			for i in groups[g].size():
				multi.set_instance_transform(i, groups[g][i])
				var tones: Array = palettes[layer]
				# Hazed so the public stays behind the duel.
				multi.set_instance_color(i, (tones[_rng.randi() % tones.size()] as Color).lerp(Color("c5cbe6"), 0.5).srgb_to_linear())
			var node := MultiMeshInstance3D.new()
			node.multimesh = multi
			node.material_override = Toon.material(Color.WHITE, {"outline": 0.0, "rim": 0.0})
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			holder.add_child(node)
		_movers.append(func(clock: float) -> void: holder.position.y = absf(sin(clock * 3.1 + g * 0.8)) * 0.1)


# --- Dock ---

func _dock() -> void:
	_sea(-1.1)
	var kit := MeshKit.new()
	for i in 23:
		kit.rbox(Vector3(0, -0.08, -7.7 + i * 0.7), Vector3(13.0, 0.16, 0.66), 0.03, [Color("b98a5e"), Color("a97b52"), Color("c39a6c")][_rng.randi() % 3])
	for x: float in [-6.3, 6.3]:
		for i in 5:
			var foot := Vector3(x, -2.0, -7.4 + i * 3.7)
			_drum_shape(kit, foot, 0.22, 2.9, Toon.WOOD, 0.2, 12)
			_drum_shape(kit, foot + Vector3.UP * 2.6, 0.25, 0.14, Toon.CREAM, -1.0, 12)
	_place(kit.to_mesh())
	kit = MeshKit.new()
	# Perpetua crates: cold porcelain grey with a closed ring, against the warm wood of the port.
	for box: Array in [[-4.8, -5.6, 1.5, 12], [-3.2, -6.3, 1.2, -8], [-4.6, -5.8, 1.0, 30, 1.5], [4.7, -6.1, 1.6, -14], [5.2, -3.6, 1.1, 20], [-5.4, 1.6, 1.2, 9]]:
		var size: float = box[2]
		var at := Vector3(box[0], (box[4] if box.size() > 4 else 0.0) + size * 0.5, box[1])
		kit.rbox(at, Vector3.ONE * size, 0.06, Color("dfe3ea"), Vector3(0, box[3], 0))
		kit.rbox(at, Vector3(size * 1.03, size * 0.16, size * 1.03), 0.03, Color("8f93b0"), Vector3(0, box[3], 0))
		kit.torus(MeshKit.at(at, Vector3(0, box[3], 0)) * MeshKit.at(Vector3(0, size * 0.27, size * 0.5), Vector3(90, 0, 0)), size * 0.13, size * 0.03, Color("63c98a"))
	for i in 3:
		_drum_shape(kit, Vector3(3.3 + i * 0.75, 0, -6.6 + (i % 2) * 0.6), 0.36, 0.95, Color("a5623a"), 0.34, 16)
		_annulus_at(kit, Vector3(3.3 + i * 0.75, 0.62, -6.6 + (i % 2) * 0.6), 0.37, Toon.BRASS)
	for x: float in [-6.3, 6.3]:
		kit.tube([Vector3(x, 0.4, -7.4), Vector3(x, 3.6, -7.4), Vector3(x, 4.4, -7.4)], [0.12, 0.1, 0.08], Toon.WOOD, 1.0, Vector3.BACK, 8, 1)
	_garland(kit, Vector3(-6.3, 4.2, -7.4), Vector3(6.3, 4.2, -7.4), 9, true)
	_place(kit.to_mesh())
	for item: Array in [[-10.0, -13.0, 1.3, Toon.VERMILION], [11.5, -17.0, -1.2, Toon.INDIGO], [1.5, -24.0, 1.8, Color("ffc65c")]]:
		_boat(Vector3(item[0], -1.05, item[1]), item[2], item[3])
	_hills(-1.4)


func _annulus_at(kit: MeshKit, at: Vector3, radius: float, color: Color) -> void:
	kit.torus(MeshKit.at(at), radius, 0.03, color)


func _boat(at: Vector3, yaw: float, sail: Color) -> void:
	var kit := MeshKit.new()
	kit.tube([Vector3(0, 0.55, -2.4), Vector3(0, 0.3, -1.2), Vector3(0, 0.25, 0.6), Vector3(0, 0.6, 2.1)], [0.05, 0.62, 0.66, 0.3], Color("9a6a45"), 0.7, Vector3.UP, 12)
	kit.tube([Vector3(0, 0.4, 0), Vector3(0, 2.6, 0), Vector3(0, 4.8, 0)], [0.09, 0.08, 0.05], Toon.WOOD, 1.0, Vector3.BACK, 8, 1)
	kit.plate([Vector2(0.12, 1.0), Vector2(1.9, 1.15), Vector2(1.5, 2.8), Vector2(0.12, 4.5)], 0.05, Toon.CREAM, MeshKit.at(Vector3.ZERO, Vector3(0, 90, 0)), 2)
	kit.plate([Vector2(0.12, 2.3), Vector2(1.68, 2.05), Vector2(1.5, 2.8), Vector2(0.12, 3.1)], 0.08, sail, MeshKit.at(Vector3.ZERO, Vector3(0, 90, 0)), 1)
	var node := _place(kit.to_mesh(), 2.0, at)
	node.rotation.y = yaw
	_movers.append(func(clock: float) -> void:
		node.position.y = at.y + sin(clock * 0.9 + at.x) * 0.08
		node.rotation.z = sin(clock * 0.8 + at.x) * 0.04)


func _hills(y: float) -> void:
	var kit := MeshKit.new()
	for i in 16:
		var a := TAU * i / 16.0
		kit.ball(_around(a, 95.0 + 12.0 * (i % 3), y), Vector3(17, 5.0 + 3.0 * ((i * 7) % 5), 9), Color("7fb6a4").lerp(Color("9ccbd6"), (i % 3) * 0.35), Vector3(0, -rad_to_deg(a), 0), 16)
	_place(kit.to_mesh(), 0.0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- Shrine ---

func _shrine() -> void:
	_plane(Color("8dbb6a"), Vector2(160, 160), -0.05)
	var kit := MeshKit.new()
	for x in 9:
		for z in 14:
			var size := Vector3(1.1, 0.1, 1.1)
			kit.rbox(Vector3((x - 4) * 1.16 + (0.3 if z % 2 else 0.0), -0.05, (z - 8) * 1.16), size, 0.04, STONE.lerp(PALE, _rng.randf_range(0.2, 0.75)))
	_place(kit.to_mesh(), 1.2)
	kit = MeshKit.new()
	for step in 3:
		kit.rbox(Vector3(0, 0.14 + step * 0.26, -10.6 - step * 0.45), Vector3(8.6, 0.3, 1.2), 0.04, STONE)
	kit.rbox(Vector3(0, 0.45, -13.6), Vector3(12, 0.9, 5.4), 0.06, STONE)
	kit.rbox(Vector3(0, 2.2, -14.0), Vector3(7.6, 2.7, 3.4), 0.05, Toon.CREAM)
	for x in 5:
		_drum_shape(kit, Vector3(-3.9 + x * 1.95, 0.9, -11.9), 0.17, 2.75, Toon.VERMILION, 0.16, 12)
	kit.rbox(Vector3(0, 1.9, -12.25), Vector3(2.6, 2.1, 0.12), 0.03, Toon.WOOD)
	# Layered roof that flares outwards.
	kit.lathe([Vector2(0, 3.5), Vector2(6.6, 3.62), Vector2(6.8, 3.85), Vector2(4.3, 4.6), Vector2(2.6, 6.0), Vector2(0.4, 6.5), Vector2(0, 6.5)], ROOF, MeshKit.at(Vector3(0, 0, -13.8)), 1.0, 0.62, 4, [Toon.WOOD, Toon.BRASS], 32)
	kit.rbox(Vector3(0, 6.55, -13.8), Vector3(3.4, 0.35, 0.5), 0.1, Toon.INK.lightened(0.1))
	# Straw rope with paper folds.
	kit.tube([Vector3(-2.2, 3.35, -11.7), Vector3(0, 2.85, -11.6), Vector3(2.2, 3.35, -11.7)], [0.1, 0.2, 0.1], Color("d9bd7a"), 1.0, Vector3.BACK, 10)
	for i in 3:
		kit.plate([Vector2(-0.13, 0), Vector2(0.13, 0), Vector2(0.26, -0.5), Vector2(0.05, -0.45), Vector2(0.14, -0.9), Vector2(-0.16, -0.4)], 0.02, Color.WHITE, MeshKit.at(Vector3(-1.1 + i * 1.1, 2.95, -11.45)), 1)
	_place(kit.to_mesh())
	kit = MeshKit.new()
	for x: float in [-3.4, 3.4]:
		kit.tube([Vector3(x * 1.06, 0, -8.4), Vector3(x, 2.4, -8.4), Vector3(x * 0.96, 4.7, -8.4)], [0.26, 0.23, 0.2], Toon.VERMILION, 1.0, Vector3.BACK, 12)
		_drum_shape(kit, Vector3(x * 1.06, 0, -8.4), 0.38, 0.4, Toon.INK, 0.34, 14)
	kit.rbox(Vector3(0, 3.7, -8.4), Vector3(7.8, 0.3, 0.26), 0.05, Toon.VERMILION)
	kit.tube([Vector3(-4.7, 5.05, -8.4), Vector3(0, 4.78, -8.4), Vector3(4.7, 5.05, -8.4)], [0.26, 0.24, 0.26], Toon.INK, 1.0, Vector3.BACK, 10)
	kit.rbox(Vector3(0, 4.25, -8.4), Vector3(0.7, 0.8, 0.2), 0.05, Toon.BRASS)
	for item: Array in [[-3.7, -5.0], [3.7, -5.0], [-3.9, -0.6], [3.9, -0.6], [-4.0, 4.2], [4.0, 4.2]]:
		var foot := Vector3(item[0], 0, item[1])
		_drum_shape(kit, foot, 0.36, 0.18, STONE, 0.3, 12)
		_drum_shape(kit, foot + Vector3.UP * 0.18, 0.14, 0.75, STONE, 0.13, 12)
		kit.rbox(foot + Vector3.UP * 1.12, Vector3.ONE * 0.44, 0.05, Color("ffe6a6"))
		kit.lathe([Vector2(0, 1.32), Vector2(0.46, 1.36), Vector2(0.3, 1.55), Vector2(0.06, 1.74), Vector2(0, 1.76)], STONE.darkened(0.12), MeshKit.at(foot), 1.0, 1.0, 2, [], 14)
	_place(kit.to_mesh())
	kit = MeshKit.new()
	for item: Array in [[-7.4, -6.0, 1.7], [7.8, -7.4, 1.9], [-8.6, -12.0, 2.3], [9.2, -13.0, 2.1], [-7.6, 0.6, 1.5], [8.0, 0.2, 1.6], [-12.0, -3.5, 2.2], [12.5, -4.0, 2.2], [-3.6, -19.5, 2.4], [4.6, -20.0, 2.6]]:
		_tree(kit, Vector3(item[0], 0, item[1]), item[2], Color("5c9f58") if int(item[1]) % 2 else Color("79b45e"))
	_place(kit.to_mesh())
	_hills(-2.0)


# --- Street plaza ---

func _plaza() -> void:
	_plane(Color("e2cfa8"), Vector2(160, 160), -0.05)
	var kit := MeshKit.new()
	for ring in 7:
		var stones := 8 + ring * 8
		for i in stones:
			var a := TAU * (i + 0.5 * (ring % 2)) / stones
			var r := 0.55 + ring * 0.92
			kit.rbox(_around(a, r, -0.04), Vector3(TAU * r / stones * 0.93, 0.08, 0.86), 0.03, [PALE, Color("e3d2b4"), Color("d9c7cb")][(_rng.randi() + ring) % 3], Vector3(0, -rad_to_deg(a), 0))
	_place(kit.to_mesh(), 1.0)
	# Canal behind the square with its low railing, then a row of houses.
	kit = MeshKit.new()
	kit.rbox(Vector3(0, -0.5, -8.3), Vector3(44, 1.0, 0.5), 0.06, STONE)
	for i in 15:
		kit.rbox(Vector3(-15.4 + i * 2.2, 0.42, -8.3), Vector3(0.16, 0.9, 0.16), 0.03, Toon.WOOD)
	for y: float in [0.45, 0.85]:
		kit.rbox(Vector3(0, y, -8.3), Vector3(32, 0.1, 0.1), 0.03, Toon.WOOD.lightened(0.12))
	kit.rbox(Vector3(0, -0.2, -13.6), Vector3(60, 1.0, 1.6), 0.06, STONE)
	_place(kit.to_mesh())
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 5.0)
	water.mesh = plane
	water.position = Vector3(0, 0.0, -11.0)
	water.material_override = ShaderMaterial.new()
	water.material_override.shader = preload("res://src/presentation/battle/sea.gdshader")
	add_child(water)
	var walls: Array[Color] = [Toon.CREAM, Color("f3c9a4"), Color("bcdcd4"), Color("f6ead2"), Color("e9b7a0"), Color("cfd6ea")]
	var x := -17.0
	var n := 0
	while x < 17.0:
		var wide := _rng.randf_range(3.6, 5.0)
		_house(Vector3(x + wide * 0.5, 0.3, -16.0), wide, _rng.randf_range(3.6, 5.8), walls[n % walls.size()], [Toon.VERMILION, ROOF, Toon.SEA][n % 3])
		x += wide + 0.15
		n += 1
	for side: float in [-1.0, 1.0]:
		for i in 3:
			_house(Vector3(side * 11.5, 0.0, -5.0 + i * 5.2), 4.8, 4.0 + i * 0.7, walls[(i + n) % walls.size()], [ROOF, Toon.VERMILION, Toon.SEA][i], -side * 90.0)
	kit = MeshKit.new()
	for item: Array in [[-5.9, -6.4], [5.9, -6.4], [-6.6, 3.5], [6.6, 3.5]]:
		var foot := Vector3(item[0], 0, item[1])
		kit.tube([foot, foot + Vector3.UP * 2.2, foot + Vector3.UP * 4.3], [0.11, 0.08, 0.06], Toon.INK.lightened(0.12), 1.0, Vector3.BACK, 8, 1)
		kit.rbox(foot + Vector3(-signf(foot.x) * 0.45, 4.3, 0), Vector3(1.1, 0.12, 0.3), 0.04, Toon.INK.lightened(0.12))
		kit.rbox(foot + Vector3(-signf(foot.x) * 0.55, 4.23, 0), Vector3(0.7, 0.06, 0.22), 0.02, Color("fff3c8"))
	_garland(kit, Vector3(-5.9, 4.2, -6.4), Vector3(5.9, 4.2, -6.4), 16, false)
	_garland(kit, Vector3(-5.9, 4.2, -6.4), Vector3(-6.6, 4.2, 3.5), 14, false)
	_garland(kit, Vector3(5.9, 4.2, -6.4), Vector3(6.6, 4.2, 3.5), 14, false)
	_tree(kit, Vector3(-7.6, 0, -4.6), 1.5)
	_tree(kit, Vector3(8.0, 0, -3.4), 1.3, Color("7dbb62"))
	for px: float in [-7.0, 7.4]:
		_drum_shape(kit, Vector3(px, 0, -1.2), 0.42, 0.6, Color("b5653f"), 0.52, 14)
		kit.ball(Vector3(px, 0.85, -1.2), Vector3(0.55, 0.42, 0.55), Toon.LEAF, Vector3.ZERO, 12)
	_place(kit.to_mesh())
	_hills(-2.0)


func _house(at: Vector3, wide: float, tall: float, wall: Color, awning: Color, yaw := 0.0) -> void:
	var kit := MeshKit.new()
	kit.rbox(Vector3(0, tall * 0.5, -1.6), Vector3(wide, tall, 3.2), 0.05, wall)
	# Flat roof with parapet, machinery and a mast.
	kit.rbox(Vector3(0, tall + 0.12, -1.55), Vector3(wide * 1.04, 0.36, 3.4), 0.06, wall.lerp(Toon.INK, 0.35))
	var side := 1.0 if int(tall * 10.0) % 2 else -1.0
	kit.rbox(Vector3(side * wide * 0.22, tall + 0.65, -1.4), Vector3(1.1, 0.75, 0.9), 0.08, Color("d5dbe7"))
	kit.torus(MeshKit.at(Vector3(side * wide * 0.22, tall + 0.65, -0.94), Vector3(90, 0, 0)), 0.24, 0.04, Color("6b7794"))
	kit.tube([Vector3(-side * wide * 0.3, tall, -1.4), Vector3(-side * wide * 0.3, tall + 1.9, -1.4)], [0.04, 0.03], Color("6b7794"), 1.0, Vector3.BACK, 6, 1)
	kit.rbox(Vector3(-side * wide * 0.3, tall + 1.45, -1.4), Vector3(0.7, 0.05, 0.05), 0.01, Color("6b7794"))
	for floor_y: float in [1.3, 3.2]:
		if floor_y + 0.8 > tall:
			continue
		for i in 2:
			var x := (i - 0.5) * wide * 0.46
			kit.rbox(Vector3(x, floor_y, 0.02), Vector3(wide * 0.36, 1.1, 0.12), 0.03, Color("46527a"))
			kit.rbox(Vector3(x, floor_y, 0.07), Vector3(wide * 0.36 - 0.14, 0.96, 0.08), 0.02, Color("a9dbe6") if floor_y > 2.0 else Color("d6f0f2"))
			kit.rbox(Vector3(x, floor_y, 0.12), Vector3(0.06, 0.96, 0.05), 0.01, Color("46527a"))
	kit.rbox(Vector3(0, 2.2, 0.45), Vector3(wide * 0.92, 0.1, 1.0), 0.03, awning, Vector3(20, 0, 0))
	for i in 4:
		kit.rbox(Vector3((i - 1.5) * wide * 0.23, 2.01, 0.93), Vector3(wide * 0.115, 0.3, 0.05), 0.02, Toon.CREAM)
	var node := _place(kit.to_mesh(), 2.0, at)
	node.rotation.y = deg_to_rad(yaw)


# --- Inside the lighthouse ---

func _lighthouse() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -28, 0)
	sun.light_color = Color("ffe2b0")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)
	var holder := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("2b3563")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8f98dc")
	env.ambient_light_energy = 0.72
	Toon.grade(env)
	holder.environment = env
	add_child(holder)
	var kit := MeshKit.new()
	_drum_shape(kit, Vector3(0, -0.2, 0), 9.2, 0.2, Color("a97b58"), -1.0, 48)
	_place(kit.to_mesh())
	kit = MeshKit.new()
	for i in 24:
		var a := TAU * i / 24.0
		kit.rbox(_around(a, 5.6, 0.0), Vector3(0.05, 0.02, 6.6), 0.005, Color("7d573c"), Vector3(0, -rad_to_deg(a), 0))
	_annulus(kit, 0.015, 2.35, 2.55, 0.02, Toon.BRASS)
	_annulus(kit, 0.015, 6.6, 6.9, 0.02, Toon.BRASS)
	_place(kit.to_mesh(), 0.0)
	# Wall as separate staves, so none of them blocks the camera side.
	kit = MeshKit.new()
	for i in 22:
		var a := TAU * i / 22.0
		var at := _around(a, 9.3, 5.0)
		if at.z > 5.5:
			continue
		var turn := Vector3(0, -rad_to_deg(a), 0)
		var open := i % 4 == 2
		if open:
			kit.rbox(Vector3(at.x, 0.8, at.z), Vector3(2.75, 1.6, 0.4), 0.05, Color("4d5c97"), turn)
			kit.rbox(Vector3(at.x, 8.6, at.z), Vector3(2.75, 3.6, 0.4), 0.05, Color("4d5c97"), turn)
			kit.rbox(Vector3(at.x, 1.65, at.z) * Vector3(0.98, 1, 0.98), Vector3(2.8, 0.18, 0.7), 0.04, Toon.BRASS, turn)
		else:
			kit.rbox(at, Vector3(2.75, 11, 0.4), 0.05, Color("5767a5") if i % 2 else Color("4d5c97"), turn)
		kit.rbox(Vector3(at.x, 0.25, at.z) * Vector3(0.98, 1, 0.98), Vector3(2.8, 0.5, 0.3), 0.05, Toon.WOOD, turn)
	_place(kit.to_mesh())
	kit = MeshKit.new()
	for i in 22:
		if i % 4 == 2:
			var a := TAU * i / 22.0
			if cos(a) > -0.6:
				kit.rbox(_around(a, 9.7, 4.2), Vector3(3.0, 6.0, 0.1), 0.02, Color("8fd3ea"), Vector3(0, -rad_to_deg(a), 0))
				kit.rbox(_around(a, 9.6, 3.1), Vector3(3.0, 1.2, 0.1), 0.02, Toon.SEA, Vector3(0, -rad_to_deg(a), 0))
	_place(kit.to_mesh(), 0.0)
	_clock_face()
	for item: Array in [[-5.2, 3.6, -6.6, 1.7, 14, 0.35, Toon.BRASS], [-3.2, 6.4, -7.6, 1.15, 10, -0.52, Color("b5653f")], [5.4, 3.2, -6.4, 1.45, 12, -0.4, Color("b5653f")],
			[4.2, 6.2, -7.3, 1.8, 15, 0.32, Toon.BRASS], [6.8, 6.6, -4.6, 1.2, 10, -0.5, Toon.BRASS], [-7.2, 6.8, -4.0, 1.4, 12, -0.4, Toon.BRASS], [-7.4, 2.2, -2.6, 1.0, 9, 0.6, Color("b5653f")], [7.5, 2.4, -2.2, 1.0, 9, -0.6, Toon.BRASS]]:
		_big_gear(Vector3(item[0], item[1], item[2]), item[3], item[4], item[5], item[6])


func _big_gear(at: Vector3, radius: float, teeth: int, speed: float, color: Color) -> void:
	var kit := MeshKit.new()
	kit.plate(BattleFx.gear_outline(teeth, 0.16), 0.22 / radius, color, MeshKit.at(Vector3.ZERO, Vector3.ZERO, Vector3(radius, radius, radius)), 1, 0.02)
	kit.torus(MeshKit.at(Vector3(0, 0, 0.12), Vector3(90, 0, 0)), radius * 0.62, 0.07, color.darkened(0.25))
	kit.torus(MeshKit.at(Vector3(0, 0, 0.12), Vector3(90, 0, 0)), radius * 0.24, 0.09, color.lightened(0.2))
	for i in 5:
		kit.rbox(Vector3(cos(TAU * i / 5.0), sin(TAU * i / 5.0), 0) * radius * 0.43 + Vector3(0, 0, 0.13), Vector3(radius * 0.34, 0.12, 0.07), 0.03, color.darkened(0.25), Vector3(0, 0, 360.0 * i / 5.0))
	var node := _place(kit.to_mesh(), 2.0, at, {"gloss": 0.5})
	var yaw := atan2(-at.x, -at.z)
	_movers.append(func(clock: float) -> void: node.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, clock * speed))


## The Great Clock seen from inside, stopped at 11:11.
func _clock_face() -> void:
	var centre := Vector3(0, 5.0, -8.6)
	var glass := MeshKit.new()
	glass.lathe([Vector2(0, 0), Vector2(3.0, 0), Vector2(3.0, 0.1), Vector2(0, 0.1)], Color("ffeec2"), MeshKit.at(centre, Vector3(90, 0, 0)), 1.0, 1.0, 1, [], 40)
	_place(glass.to_mesh(), 0.0, Vector3.ZERO, {"glow": 0.35})
	var kit := MeshKit.new()
	kit.torus(MeshKit.at(centre + Vector3(0, 0, 0.1), Vector3(90, 0, 0)), 3.05, 0.2, Toon.BRASS, 1.0, 1.0, 40)
	for i in 12:
		var a := TAU * i / 12.0
		kit.rbox(centre + Vector3(sin(a) * 2.55, cos(a) * 2.55, 0.16), Vector3(0.12, 0.5, 0.06), 0.02, Toon.INK, Vector3(0, 0, -rad_to_deg(a)))
	for hand: Array in [[(11.0 + 11.0 / 60.0) / 12.0, 1.4, 0.2], [11.0 / 60.0, 2.15, 0.12]]:
		var a: float = TAU * hand[0]
		kit.rbox(centre + Vector3(sin(a), cos(a), 0) * hand[1] * 0.45 + Vector3(0, 0, 0.22), Vector3(hand[2], hand[1], 0.07), 0.03, Toon.INK, Vector3(0, 0, -rad_to_deg(a)))
	kit.ball(centre + Vector3(0, 0, 0.25), Vector3.ONE * 0.22, Toon.VERMILION)
	_place(kit.to_mesh())
