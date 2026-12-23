class_name UiFx
extends RefCounted
## Sound and short motion helpers. They do nothing outside the tree, so screens also build in tests.

static var quiet := false


static func play(sound: String) -> void:
	if not quiet and sound != "":
		Audio.play(sound)


static func nudge(node: Control) -> void:
	if not node.is_inside_tree():
		return
	node.pivot_offset = node.size * 0.5
	var tween := node.create_tween()
	tween.tween_property(node, "scale", Vector2(1.012, 1.03), 0.06)
	tween.tween_property(node, "scale", Vector2.ONE, 0.1)


static func appear(node: Control, from := Vector2(0, 14)) -> void:
	if not node.is_inside_tree():
		return
	var target := node.position
	node.modulate.a = 0.0
	node.position = target + from
	var tween := node.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(node, "modulate:a", 1.0, 0.18)
	tween.tween_property(node, "position", target, 0.2)


## Vermilion seal pressed on the page, for purchases and saves.
static func stamp(parent: Control, text: String) -> void:
	if not parent.is_inside_tree():
		return
	var seal := UiSeal.make(text)
	seal.top_level = true # containers would stretch it
	parent.add_child(seal)
	seal.size = seal.custom_minimum_size
	seal.global_position = parent.global_position + parent.size - seal.size - Vector2(30, 34)
	seal.pivot_offset = seal.size * 0.5
	seal.scale = Vector2(1.5, 1.5)
	var tween := seal.create_tween()
	tween.tween_property(seal, "scale", Vector2.ONE, 0.12).set_ease(Tween.EASE_IN)
	tween.tween_interval(0.9)
	tween.tween_property(seal, "modulate:a", 0.0, 0.2)
	tween.tween_callback(seal.queue_free)
