extends SceneTree

func _initialize() -> void:
	await process_frame
	var game = root.get_node("Game")
	game.mode = game.Mode.TEAM
	game.hero = "Racket"
	change_scene_to_file("res://scenes/match.tscn")
	await create_timer(1.5).timeout
	for i in 6:
		await process_frame
	var image := root.get_viewport().get_texture().get_image()
	image.save_png("/tmp/offscript_team.png")
	print("TEAM_SHOT")
	quit(0)
