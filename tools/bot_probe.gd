extends SceneTree

func _initialize() -> void:
	await process_frame
	var game = root.get_node("Game")
	game.mode = game.Mode.DUEL
	change_scene_to_file("res://scenes/match.tscn")
	await create_timer(0.5).timeout
	var rival = current_scene.fighters[1]
	for i in 8:
		await create_timer(0.5).timeout
		print("t=", i, " pos=", rival.global_position, " vel=", rival.velocity, " floor=", rival.is_on_floor(), " wish=", rival.wish, " alive=", rival.alive)
	quit(0)
