extends SceneTree

func _initialize() -> void:
	await process_frame
	var settings = root.get_node("Settings")
	settings.mouse_sensitivity = 0.21
	settings.fov = 96.0
	settings.difficulty = 2
	settings.voice_volume = 0.4
	settings.save_settings()
	settings.mouse_sensitivity = 0.05
	settings.load_settings()
	if abs(settings.mouse_sensitivity - 0.21) > 0.001 or abs(settings.fov - 96.0) > 0.1 or settings.difficulty != 2:
		push_error("settings did not persist")
		quit(1)
		return
	print("SETTINGS_OK")
	quit(0)
