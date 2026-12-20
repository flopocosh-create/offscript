extends SceneTree

func _initialize() -> void:
	await process_frame
	var game = root.get_node("Game")
	game.hero = "Racket"
	change_scene_to_file("res://scenes/main_menu.tscn")
	await _settle()
	_save("/tmp/offscript_menu.png")
	game.mode = game.Mode.RANGE
	change_scene_to_file("res://scenes/match.tscn")
	await _settle()
	_save("/tmp/offscript_range.png")
	game.mode = game.Mode.TEAM
	change_scene_to_file("res://scenes/match.tscn")
	await _settle()
	_save("/tmp/offscript_team.png")
	print("CAPTURE_OK")
	quit(0)


func _settle() -> void:
	await process_frame
	await create_timer(1.6).timeout
	for i in 8:
		await process_frame


func _save(path: String) -> void:
	var image := root.get_viewport().get_texture().get_image()
	image.save_png(path)
	print("WROTE ", path, " scene=", current_scene.name if current_scene else "none")
