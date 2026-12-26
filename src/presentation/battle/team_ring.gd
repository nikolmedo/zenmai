class_name TeamRing
extends MeshInstance3D
## Whose side a robot is on, painted on the floor under it. The shapes differ as well as the colours: the player's
## team stands in a whole ring with an arrow to the front, the rivals in a double one, cut in four.

const TONES: Array[Color] = [Color("1f9bff"), Color("ff4a36")]
const INNER := 0.5
const OUTER := 0.62
const HEIGHT := 0.024 ## over the painted floors and the shade at the feet
const ARC := 6 ## degrees per step of a curve

static var _meshes: Array[ArrayMesh] = [null, null]

var _paint := StandardMaterial3D.new()
var _tone := Color.WHITE


static func make(team: int) -> TeamRing:
	var ring := TeamRing.new()
	if _meshes[team] == null:
		_meshes[team] = _draw_ring(team)
	ring.mesh = _meshes[team]
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring._tone = TONES[team]
	ring._paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring._paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring._paint.vertex_color_use_as_albedo = true
	ring._paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	ring.material_override = ring._paint
	return ring


## Under the body wherever it goes. `strength` is how much it stands out: 0 gone, 1 at rest, more for who is playing.
func follow(body: Node3D, strength: float) -> void:
	position = Vector3(body.position.x, HEIGHT, body.position.z)
	rotation.y = body.rotation.y
	scale = Vector3.ONE * (1.0 + 0.08 * maxf(strength - 1.0, 0.0))
	visible = strength > 0.01
	_paint.albedo_color = Color(_tone.lightened(0.25 * maxf(strength - 1.0, 0.0)), clampf(strength, 0.0, 1.0))


static func _draw_ring(team: int) -> ArrayMesh:
	var kit := SurfaceTool.new()
	kit.begin(Mesh.PRIMITIVE_TRIANGLES)
	# A thin wash inside, so the side is read even when the legs hide the front of the ring.
	_band(kit, 0.0, INNER, 0, 360, 0.26)
	if team == 0:
		_band(kit, INNER, OUTER, 0, 360, 0.95)
		_corner(kit, [Vector2(-0.17, -OUTER - 0.05), Vector2(0.17, -OUTER - 0.05), Vector2(0.0, -OUTER - 0.25)], 0.95)
	else:
		_band(kit, INNER - 0.05, INNER - 0.02, 0, 360, 0.95)
		for i in 4:
			_band(kit, INNER + 0.02, OUTER + 0.03, i * 90 + 12, i * 90 + 78, 0.95)
	return kit.commit()


static func _band(kit: SurfaceTool, from: float, to: float, start: int, end: int, alpha: float) -> void:
	var at := start
	while at < end:
		var next := mini(at + ARC, end)
		var a := Vector2(sin(deg_to_rad(at)), -cos(deg_to_rad(at)))
		var b := Vector2(sin(deg_to_rad(next)), -cos(deg_to_rad(next)))
		_corner(kit, [a * from, a * to, b * to], alpha)
		if from > 0.0:
			_corner(kit, [a * from, b * to, b * from], alpha)
		at = next


static func _corner(kit: SurfaceTool, points: Array, alpha: float) -> void:
	for p: Vector2 in points:
		kit.set_color(Color(1, 1, 1, alpha))
		kit.add_vertex(Vector3(p.x, 0, p.y))
