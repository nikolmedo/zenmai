extends SceneTree
## Confirms that development runs stay off screen, unfocused and silent.
func _initialize() -> void:
	for i in 20:
		await process_frame
	var area := Rect2i(DisplayServer.window_get_position(), DisplayServer.window_get_size())
	var visible := range(DisplayServer.get_screen_count()).any(func(i): return Rect2i(DisplayServer.screen_get_position(i), DisplayServer.screen_get_size(i)).intersects(area))
	print("CHECK area=", area, " on_screen=", visible, " focused=", DisplayServer.window_is_focused(), " audio=", AudioServer.get_driver_name())
	quit()
