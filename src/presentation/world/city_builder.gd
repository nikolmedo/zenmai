class_name CityBuilder
extends Node3D
## Builds Shiokaze, an original seaside canal town, entirely from code.
## Lighting belongs to the caller (Toon.add_daylight); pass its Environment to apply_sky().

const CHUNK := 40.0

var water := CityMesh.new()
var body: StaticBody3D
var seats: Array[Dictionary] = [] ## {at: Transform3D, pose: String}
var meetings: Array[Vector3] = [] ## open ground where a group can stand
var fitted: Array[Vector3] = [] ## where something is made fast to a prop: a line on a bollard or a cleat, cloths on a lamp
var rings: Array[Vector3] = [] ## centres of the duel rings, the plaza one first
var _layout := CityLayout.new()
var _chunks := {}
var _mirror: WaterMirror
var _built := false


func build() -> void:
	if _built:
		return
	_built = true
	body = StaticBody3D.new()
	body.name = "Solids"
	body.collision_layer = 1
	body.collision_mask = 0

	CityGround.new(_layout).build(self)
	var paving := _chunks
	_chunks = {}
	CityBuildings.doors.clear()
	CityBuildings.stalls.clear()
	CityBuildings.escapes.clear()
	CityBuildings.flank_openings.clear()
	var houses := CityBuildings.new()
	houses.lots = _layout.lots
	var shops := CityShops.new(houses)
	for lot in _layout.lots:
		var c := lot.center()
		if lot.kind in ["workshop", "bazaar", "boutique", "clinic", "ramen"]:
			shops.build(at(c.x, c.y), lot)
		else:
			houses.build(at(c.x, c.y), lot)
	var dials := CityMesh.new()
	CityLandmarks.lighthouse(at(CityLayout.LIGHTHOUSE.x, CityLayout.LIGHTHOUSE.z), dials)
	var teal := CityMesh.new()
	var coral := CityMesh.new()
	CityLandmarks.stadium(at(CityLayout.STADIUM.x, CityLayout.STADIUM.z), teal, coral)
	CityLandmarks.shrine(at(20, -110))
	for c in CityLayout.RINGS:
		CityLandmarks.duel_ring(at(c.x, c.y), houses.holo, c)
		rings.append(Vector3(c.x, 0.05, c.y))
	var viaduct := CityMesh.new()
	CityRail.build(self, _layout, viaduct)
	var line := CityMesh.new()
	CityLandmarks.cable_line(line)
	for b in _layout.bridges:
		CityLandmarks.bridge(at(CityLayout.canal_x(b.z), b.z), b)
	var props := CityProps.new()
	CityDressing.new(_layout, props, self).dress()

	var matte := CityMaterials.building_groups()
	var floor_paint := CityMaterials.variant(CityMaterials.GROUND)
	for key: Vector2i in _chunks:
		_add_mesh("Chunk_%d_%d" % [key.x, key.y], _chunks[key], matte, false)
		_add_caster(key, _chunks[key])
	for key: Vector2i in paving:
		_add_mesh("Ground_%d_%d" % [key.x, key.y], paving[key], floor_paint, false)
	for group: Dictionary in [_chunks, paving]:
		for key: Vector2i in group:
			var k: CityMesh = group[key]
			if k.fine_mesh:
				var trim := _add_mesh("Fine_%d_%d" % [key.x, key.y], k.fine_mesh, floor_paint if is_same(group, paving) else matte, false)
				trim.visibility_range_end = 58.0
			if k.shadow:
				var node := _add_mesh("Shade_%d_%d" % [key.x, key.y], k.shadow, CityMaterials.shade(), false)
				node.visibility_range_end = 80.0
	_add_mesh("CableLine", line, matte, true)
	_add_mesh("Viaduct", viaduct, matte, false)
	_add_mesh("Holograms", houses.holo, CityMaterials.barrier(), false)
	var uptown := CityMesh.new()
	CityGround.new(_layout).uptown(uptown)
	_add_mesh("Uptown", uptown, CityMaterials.far_surface(), false)
	_add_mesh("Dials", dials, Toon.material(Color("fff3d4"), {"glow": 0.5, "rim": 0.0}), false)
	_add_mesh("ArenaTeal", teal, Toon.material(Color("2fc4c4"), {"glow": 0.45, "rim": 0.0}), false)
	_add_mesh("ArenaCoral", coral, Toon.material(Color("ff7a5c"), {"glow": 0.4, "rim": 0.0}), false)
	var land := CityMesh.new()
	CityGround.new(_layout).terrain(land)
	_add_mesh("Terrain", land, CityMaterials.far_surface(), false)
	var far := CityMesh.new()
	CityGround.new(_layout).backdrop(far)
	_add_mesh("Backdrop", far, CityMaterials.backdrop(), false)
	var sea := ShaderMaterial.new()
	sea.shader = preload("res://src/presentation/world/water.gdshader")
	sea.set_shader_parameter("grain", CityMaterials.grain())
	_add_mesh("Water", water, sea, false)
	props.flush(self, body)
	var trains := RailTrains.new()
	_mirror = WaterMirror.new(sea)
	for node in get_children():
		var id := String(node.name).get_slice("_", 0)
		if id in ["Chunk", "Ground", "Viaduct", "Uptown", "Terrain", "Backdrop"] or id in ["tree", "tall", "blossom", "boat"]:
			_mirror.show_node(node)
	for node in trains.get_children():
		_mirror.show_flat(node)
	var solid: Array[CityMesh] = [teal, coral]
	solid.append_array(_chunks.values())
	CityCollision.new(_layout, self).build(solid)
	add_child(body)
	add_child(GondolaLine.new())
	add_child(trains)
	add_child(_mirror)
	_add_occluders()
	_chunks.clear()


func _enter_tree() -> void:
	get_viewport().use_occlusion_culling = true


## Building cores hide whatever stands behind them; this pays for the street density.
func _add_occluders() -> void:
	for lot in _layout.lots:
		if lot.kind == "ramen":
			continue # Open counter: the box would hide what stands under its roof.
		var h := CityBuildings.GROUND_H + (lot.floors - 1) * CityBuildings.FLOOR_H - 0.2
		var node := OccluderInstance3D.new()
		var core := BoxOccluder3D.new()
		core.size = Vector3(lot.width - 0.4, h, lot.depth - 0.4)
		node.occluder = core
		node.transform = Transform3D(lot.transform().basis, Vector3(lot.center().x, h / 2, lot.center().y))
		add_child(node)


func _add_caster(key: Vector2i, k: CityMesh) -> void:
	if k.is_empty():
		return
	var node := MeshInstance3D.new()
	node.name = "Caster_%d_%d" % [key.x, key.y]
	node.mesh = k.caster()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(node)


## Buffer of the chunk that owns a ground position.
func at(x: float, z: float) -> CityMesh:
	var key := Vector2i(floori(x / CHUNK), floori(z / CHUNK))
	if not _chunks.has(key):
		_chunks[key] = CityMesh.new()
	return _chunks[key]


func solid_box(center: Vector3, size: Vector3, basis := Basis()) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = Transform3D(basis, center)
	body.add_child(node)


## Shop and landmark points look away from their door; -Z is the facing side.
func point(id: String) -> Transform3D:
	return global_transform_or_local() * (_layout.points.get(id, Transform3D.IDENTITY) as Transform3D)


func has_point(id: String) -> bool:
	return _layout.points.has(id)


func point_ids() -> Array[String]:
	var out: Array[String] = []
	out.assign(_layout.points.keys())
	return out


## Closed loops: after the last vertex walkers return to the first one.
func routes() -> Array[PackedVector3Array]:
	return _layout.walks


## Invisible walls people cannot cross, as pairs of points (x, z).
var limits: Array = []


func map_shapes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.append({"kind": "park", "rect": CityLayout.PARK})
	out.append({"kind": "park", "rect": CityLayout.PROMONTORY})
	out.append({"kind": "park", "rect": Rect2(6, -127, 28, 51)})
	for r in CityLayout.ROADS:
		out.append({"kind": "road", "rect": r})
	for r: Rect2 in [CityLayout.QUAY, CityLayout.PLAZA, CityLayout.FORECOURT, CityLayout.LANE]:
		out.append({"kind": "road", "rect": r})
	for r in CityLayout.ARCADES:
		out.append({"kind": "road", "rect": r})
	var z := CityLayout.CANAL_START
	while z < CityLayout.QUAY_Z:
		var half := CityLayout.CANAL_HALF / CityLayout.canal_normal(z + 2).x
		out.append({"kind": "water", "rect": Rect2(CityLayout.canal_x(z + 2) - half, z, half * 2, minf(4.0, CityLayout.QUAY_Z - z))})
		z += 4.0
	out.append({"kind": "water", "rect": Rect2(-130, 92, 214, 38)})
	out.append({"kind": "water", "rect": Rect2(118, 92, 12, 38)})
	for r in CityLayout.PIERS:
		out.append({"kind": "road", "rect": r})
	for b in _layout.bridges:
		out.append({"kind": "road", "rect": Rect2(CityLayout.canal_x(b.z) - b.half_length, b.z - b.width / 2, b.half_length * 2, b.width)})
	for lot in _layout.lots:
		var c := lot.corners()
		var box := Rect2(c[0], Vector2.ZERO)
		for p in c:
			box = box.expand(p)
		out.append({"kind": "building", "rect": box})
	var s := CityLayout.STADIUM
	var r := CityLayout.STADIUM_R
	out.append({"kind": "building", "rect": Rect2(s.x - r, s.z - r, r * 2, r * 2)})
	out.append({"kind": "building", "rect": Rect2(CityLayout.LIGHTHOUSE.x - 10, CityLayout.LIGHTHOUSE.z - 10, 20, 20)})
	out.append({"kind": "building", "rect": Rect2(84.4, 60.4, 15.2, 11.2)})
	return out


## Replaces a flat background with the painted sky and adds light distance haze.
static func apply_sky(env: Environment) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/presentation/world/sky/sky.gdshader")
	mat.set_shader_parameter("clouds", preload("res://src/presentation/world/sky/clouds.png"))
	var sky := Sky.new()
	sky.sky_material = mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_light_color = CityMaterials.HAZE
	env.fog_light_energy = 1.0
	env.fog_density = 0.00025
	env.fog_sky_affect = 0.0


func global_transform_or_local() -> Transform3D:
	return global_transform if is_inside_tree() else transform


## `paint` is one material or the groups of CityMaterials.building_groups().
func _add_mesh(id: String, k: CityMesh, paint: Variant, shadows: bool) -> MeshInstance3D:
	if k.is_empty():
		return null
	var node := MeshInstance3D.new()
	node.name = id
	node.mesh = k.to_split_mesh(paint) if paint is Array else k.to_mesh(paint)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node
