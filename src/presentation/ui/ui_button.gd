class_name UiButton
extends Button
## Themed button: paper by default, vermilion stamp for the main action. Plays its own sounds.

var sound := "accept"


static func make(caption: String, action: Callable, stamp := false) -> UiButton:
	var node := UiButton.new()
	node.text = UiTheme.t(caption)
	node.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	node.custom_minimum_size = Vector2(120, 54)
	if stamp:
		node.theme_type_variation = "StampButton"
	node.pressed.connect(action)
	return node


func _init() -> void:
	focus_entered.connect(_on_focus)
	pressed.connect(func() -> void: UiFx.play(sound))
	mouse_entered.connect(func() -> void:
		if not disabled and focus_mode == Control.FOCUS_ALL:
			grab_focus())


func _on_focus() -> void:
	UiFx.play("move")
	UiFx.nudge(self)
