class_name WaterMirror
extends Node
## Engine 2.0 Planar Reflection for the canal, harbour, and bay: a mirrored camera beneath WATER_Y
## renders the town, boats, trees, trains, landmarks, and HDRI sky into an offscreen buffer that
## water.gdshader distorts with multi-octave wave normals and physical Schlick Fresnel.

const WIDTH := 960
const NEAR_CANAL := 28.0 ## metres from the canal axis at eye height; grows with camera height
const FADE := 4.0

var _view := SubViewport.new()
var _camera := Camera3D.new()
var _water: ShaderMaterial
var _skin := ShaderMaterial.new()
var _env: Environment
var _sun := DirectionalLight3D.new()
var _strength := 0.0


func _init(water: ShaderMaterial) -> void:
	name = "WaterMirror"
	_water = water
	_skin.shader = preload("res://src/presentation/world/mirror.gdshader")
	_skin.set_shader_parameter("level", CityLayout.WATER_Y)
	_skin.set_shader_parameter("sun_dir", CityMaterials.sun_dir())
	_view.own_world_3d = true
	_view.size = Vector2i(WIDTH, WIDTH * 9 / 16)
	_view.msaa_3d = Viewport.MSAA_2X
	_view.positional_shadow_atlas_size = 0
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var holder := WorldEnvironment.new()
	_env = Environment.new()
	CityBuilder.apply_sky(_env, CityMaterials.sun_dir())
	_env.sky.radiance_size = Sky.RADIANCE_SIZE_32
	_env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	_env.fog_enabled = false
	_env.glow_enabled = false
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color("9ab4dc")
	_env.ambient_light_energy = 0.68
	# Synchronize mirror sun with Toon.add_daylight so foliage & sky reflections match 1:1.
	_sun.rotation_degrees = Vector3(-42, 34, 0)
	_sun.light_color = Color("ffebd0")
	_sun.light_energy = 1.15
	_view.add_child(_sun)
	_view.add_child(holder)
	holder.environment = _env
	_view.add_child(_camera)
	add_child(_view)
	_water.set_shader_parameter("mirror", _view.get_texture())


## Synchronizes reflected sky and shading with the scene's active sun direction.
func set_sun(dir: Vector3) -> void:
	var d := dir.normalized()
	_skin.set_shader_parameter("sun_dir", d)
	if _env != null and _env.sky != null and _env.sky.sky_material is ShaderMaterial:
		(_env.sky.sky_material as ShaderMaterial).set_shader_parameter("sun_dir", d)


## Shares a drawn mesh or its copies with the mirrored world.
func show_node(node: GeometryInstance3D, keep_material := false) -> void:
	var twin: GeometryInstance3D
	if node is MultiMeshInstance3D:
		twin = MultiMeshInstance3D.new()
		twin.multimesh = node.multimesh
		if keep_material:
			twin.material_override = node.material_override
	else:
		twin = MeshInstance3D.new()
		twin.mesh = node.mesh
		if not keep_material:
			twin.material_override = _skin
	twin.transform = node.transform
	twin.custom_aabb = node.custom_aabb
	twin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_view.add_child(twin)


## Same twin for copies whose own material needs a light, such as trains.
func show_flat(node: MultiMeshInstance3D) -> void:
	show_node(node)
	(_view.get_child(-1) as GeometryInstance3D).material_override = _skin


func _process(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	var wanted := eye != null and _sees_water(eye)
	_strength = move_toward(_strength, 1.0 if wanted else 0.0, delta * FADE)
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE if _strength > 0.0 and eye else SubViewport.UPDATE_DISABLED
	_water.set_shader_parameter("mirrored", _strength)
	if _strength <= 0.0 or eye == null:
		return
	var screen := get_viewport().get_visible_rect().size
	var size := Vector2i(WIDTH, roundi(WIDTH * screen.y / maxf(screen.x, 1.0)))
	if _view.size != size:
		_view.size = size
	# The picture comes out upside down: mirroring two axes keeps the basis right-handed.
	var t := eye.get_camera_transform()
	var flip := func(v: Vector3) -> Vector3: return Vector3(v.x, -v.y, v.z)
	var at := t.origin
	at.y = 2.0 * CityLayout.WATER_Y - at.y
	_camera.global_transform = Transform3D(Basis(flip.call(t.basis.x), -flip.call(t.basis.y), flip.call(t.basis.z)), at)
	_camera.fov = eye.fov
	_camera.keep_aspect = eye.keep_aspect
	_camera.near = 0.3
	_camera.far = 480.0


static func _sees_water(eye: Camera3D) -> bool:
	var p := eye.global_position
	var reach := NEAR_CANAL + maxf(p.y - 2.5, 0.0) * 6.0
	var spots: Array[Vector3] = []
	if absf(CityLayout.canal_distance(Vector2(p.x, p.z))) < reach:
		for step in range(-4, 5):
			var z := clampf(p.z + step * 9.0, CityLayout.CANAL_START, CityLayout.QUAY_Z)
			for side: float in [-5.0, 0.0, 5.0]:
				var q := CityLayout.canal_offset(z, side)
				spots.append(Vector3(q.x, CityLayout.WATER_Y, q.y))
	if p.z > 62.0 - maxf(p.y - 2.5, 0.0) * 7.0:
		for x in range(-6, 7):
			spots.append(Vector3(p.x + x * 16.0, CityLayout.WATER_Y, 96.0))
			spots.append(Vector3(p.x + x * 42.0, CityLayout.WATER_Y, 190.0))
	for spot in spots:
		if eye.is_position_in_frustum(spot):
			return true
	return false
