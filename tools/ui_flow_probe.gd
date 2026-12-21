extends SceneTree

func _initialize() -> void:
	await process_frame
	var game = root.get_node("Game")
	game.hero = "Racket"
	change_scene_to_file("res://scenes/main_menu.tscn")
	await _settle()
	Input.warp_mouse(Vector2(20, 20))
	await process_frame
	_save("/tmp/offscript_menu.png")

	current_scene._go("play")
	await _settle()
	_save("/tmp/offscript_play.png")

	current_scene._go("heroes")
	await _settle()
	_save("/tmp/offscript_heroes.png")
	game.hero = "Patch"
	current_scene.hero_category = "SUPPORT"
	current_scene._rebuild()
	await _settle()
	_save("/tmp/offscript_heroes_patch.png")
	game.hero = "Brute"
	current_scene.hero_category = "TANK"
	current_scene._rebuild()
	await _settle()
	_save("/tmp/offscript_heroes_tank.png")
	for shot in [["Boiler", "TANK", "boiler"], ["Smudge", "DAMAGE", "smudge"], ["Hush", "DAMAGE", "hush"], ["Jinx", "DAMAGE", "jinx"], ["Hex", "DAMAGE", "hex"], ["Static", "TANK", "static"]]:
		game.hero = str(shot[0])
		current_scene.hero_category = str(shot[1])
		current_scene._rebuild()
		await _settle()
		_save("/tmp/offscript_heroes_%s.png" % str(shot[2]))
	game.hero = "Racket"
	current_scene.hero_category = "DAMAGE"

	current_scene._go("home")
	await _settle()
	current_scene._open_settings()
	await _settle()
	_save("/tmp/offscript_settings.png")

	game.mode = game.Mode.RANGE
	change_scene_to_file("res://scenes/match.tscn")
	await _settle()
	_save("/tmp/offscript_range.png")
	Input.action_press("scoreboard")
	await process_frame
	await process_frame
	await create_timer(0.2).timeout
	_save("/tmp/offscript_scoreboard_range.png")
	Input.action_release("scoreboard")

	game.mode = game.Mode.TEAM
	change_scene_to_file("res://scenes/match.tscn")
	await _settle()
	_save("/tmp/offscript_team.png")
	Input.action_press("scoreboard")
	await process_frame
	await process_frame
	await create_timer(0.25).timeout
	_save("/tmp/offscript_scoreboard_team.png")
	Input.action_release("scoreboard")

	print("UI_FLOW_OK")
	quit(0)


func _settle() -> void:
	await process_frame
	await create_timer(1.2).timeout
	for i in 6:
		await process_frame


func _save(path: String) -> void:
	var image := root.get_viewport().get_texture().get_image()
	image.save_png(path)
	print("WROTE ", path)
