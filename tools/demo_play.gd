extends SceneTree

func _initialize() -> void:
	await process_frame
	var game = root.get_node("Game")
	game.mode = game.Mode.TEAM
	game.hero = "Racket"
	change_scene_to_file("res://scenes/match.tscn")
	await create_timer(1.0).timeout
	var player = current_scene.local_player
	Input.action_press("move_forward")
	Input.action_press("fire")
	await create_timer(2.4).timeout
	Input.action_release("fire")
	player.yaw -= 0.55
	Input.action_press("move_right")
	await create_timer(1.6).timeout
	Input.action_release("move_right")
	Input.action_release("move_forward")
	player.yaw += 0.9
	Input.action_press("move_forward")
	Input.action_press("fire")
	await create_timer(2.0).timeout
	Input.action_release("fire")
	Input.action_release("move_forward")
	player.yaw -= 0.35
	Input.action_press("move_left")
	await create_timer(1.4).timeout
	Input.action_release("move_left")
	print("DEMO health=", player.health, " ammo=", player.ammo, " score=", current_scene.team_scores, " fps=", Engine.get_frames_per_second())
	await create_timer(6.0).timeout
	quit(0)
