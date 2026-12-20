extends SceneTree

func _initialize() -> void:
	await process_frame
	var settings = root.get_node("Settings")
	settings.difficulty = 0
	var game = root.get_node("Game")
	game.mode = game.Mode.TEAM
	game.hero = "Racket"
	change_scene_to_file("res://scenes/match.tscn")
	await create_timer(1.2).timeout
	var player = current_scene.local_player
	var dir := DirAccess.open("/tmp")
	dir.make_dir_recursive("offscript_frames")
	Input.action_press("move_forward")
	Input.action_press("fire")
	for i in 72:
		if player != null and player.alive:
			player.yaw += 0.012 if i < 36 else -0.016
			if i == 24:
				Input.action_release("fire")
				Input.action_press("move_right")
			if i == 40:
				Input.action_release("move_right")
				Input.action_press("fire")
			if i == 56:
				Input.action_release("fire")
		await process_frame
		await process_frame
		var image := root.get_viewport().get_texture().get_image()
		image.save_png("/tmp/offscript_frames/frame_%03d.png" % i)
	Input.action_release("move_forward")
	Input.action_release("fire")
	print("RECORD_OK health=", player.health, " alive=", player.alive, " score=", current_scene.team_scores)
	quit(0)
