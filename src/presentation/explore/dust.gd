class_name Dust
extends MultiMeshInstance3D
## Ring of flat-shaded dust clouds for landings. One draw call; removes itself.

const LIFE := 0.55
const CLOUDS := 9

static var _shape: ArrayMesh

var _age := 0.0
var _spread := PackedVector3Array() ## direction and reach on the ground; y is the size


## `at` is in the space of `parent`.
static func puff(parent: Node3D, at: Vector3) -> void:
	var dust := Dust.new()
	dust.position = at
	parent.add_child(dust)


func _init() -> void:
	if _shape == null:
		var k := MeshKit.new()
		k.ball(Vector3(0, 0.35, 0), Vector3(1.0, 0.8, 0.9), Color.WHITE, Vector3.ZERO, 10)
		_shape = k.to_mesh(false)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _shape
	multimesh.instance_count = CLOUDS
	material_override = Toon.material(Color("efe2c8"), {"rim": 0.0})
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in CLOUDS:
		var a := TAU * (i + randf_range(-0.25, 0.25)) / CLOUDS
		var reach := randf_range(0.3, 0.52)
		_spread.append(Vector3(cos(a) * reach, randf_range(0.055, 0.105), sin(a) * reach))
	_place()


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFE:
		queue_free()
		return
	_place()


## Clouds burst outwards, slow down, rise a little and shrink away: no transparency needed.
func _place() -> void:
	var t := _age / LIFE
	var out := 1.0 - pow(1.0 - t, 3.0)
	var size := smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(0.35, 1.0, t))
	for i in CLOUDS:
		var s := _spread[i]
		var at := Vector3(s.x, 0.0, s.z) * (0.35 + 0.65 * out) + Vector3(0, 0.09 * t * (1.0 + i % 3), 0)
		multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 1.7).scaled(Vector3.ONE * maxf(s.y * size, 0.0001)), at))
