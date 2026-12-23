class_name Battler
extends Node3D
## A fighter on stage. Keeps the values already shown, which lag behind the domain while events play.

const MODEL := "res://src/presentation/actors/karakuri_model.gd"

var fighter: Fighter
var model: Node3D
var home := Vector3.ZERO
var hp := {}
var winding := 0
var marks: Array[String] = [] ## guard, boost, focus, mark
var tint := Color.WHITE ## kokoro color
var fallen := false


static func make(from: Fighter, at: Vector3, facing: Vector3) -> Battler:
	var node := Battler.new()
	node.fighter = from
	node.home = at
	node.position = at
	node.rotation.y = atan2(-facing.x, -facing.z)
	node.tint = Color(from.kokoro.color)
	node.model = load_actor(MODEL)
	node.add_child(node.model)
	if node.model.has_method("build"):
		node.model.call("build", from.families, node.tint)
	node.sync()
	for slot in Catalog.SLOTS:
		if not from.works(slot):
			node.set_broken(slot, true)
	if not from.alive():
		node.fallen = true
		node.play("defeat")
	return node


## Actors belong to another module; a plain capsule stands in when one is missing.
static func load_actor(path: String) -> Node3D:
	if ResourceLoader.exists(path):
		var script := load(path) as GDScript
		if script and script.can_instantiate():
			return script.new()
	var stand_in := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.height = 1.1
	capsule.radius = 0.25
	capsule.material = Toon.material(Toon.CREAM)
	stand_in.mesh = capsule
	stand_in.position.y = 0.55
	return stand_in


func sync() -> void:
	winding = fighter.winding
	for slot in Catalog.SLOTS:
		hp[slot] = fighter.parts[slot].hp
	marks.clear()
	for status in ["guard", "boost", "focus", "mark"]:
		if fighter.get(status) > 0.0:
			marks.append(status)


func play(anim: String) -> void:
	if model.has_method("play") and (not fallen or anim == "defeat"):
		model.call("play", anim)


func use_arm(slot: String) -> void:
	if slot in ["arm_r", "arm_l"]:
		model.set("lead_arm", slot)


func set_broken(slot: String, broken: bool) -> void:
	if model.has_method("set_broken"):
		model.call("set_broken", slot, broken)


func spot(slot: String) -> Vector3:
	if model.has_method("slot_position"):
		return model.call("slot_position", slot)
	return global_position + Vector3.UP * 0.6


## Where a shot leaves an arm: the far end of whatever is mounted on it, since barrels differ in length.
func muzzle(slot: String, way: Vector3) -> Vector3:
	var from := spot(slot)
	var joints: Variant = model.get("joints")
	var joint := "fore_r" if slot == "arm_r" else "fore_l"
	var tip := from + way * 0.12
	var reach := 0.12
	if joints is Dictionary and joints.has(joint):
		for node: Node in (joints[joint] as Node).find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			if not mesh.is_visible_in_tree():
				continue
			# Arms hang along -Y, so the far end of a mesh is the middle of its bottom face.
			var box := mesh.get_aabb()
			var end := mesh.global_transform * Vector3(box.get_center().x, box.position.y, box.get_center().z)
			if (end - from).dot(way) > reach:
				reach = (end - from).dot(way)
				tip = end
	return tip


func forward() -> Vector3:
	return -global_basis.z


func set_pace(value: float, frozen: bool) -> void:
	model.set("tempo", value)
	model.set_process(not frozen)


func ratio() -> float:
	var now := 0.0
	var full := 0.0
	for slot in Catalog.SLOTS:
		now += hp[slot]
		full += fighter.parts[slot].max_hp
	return now / full
