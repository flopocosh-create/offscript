extends SceneTree

func _initialize() -> void:
	await process_frame
	var game = root.get_node("Game")
	game.mode = game.Mode.TEAM
	game.hero = "Racket"
	var err := change_scene_to_file("res://scenes/match.tscn")
	if err != OK:
		push_error("team match failed to open")
		quit(1)
		return
	await process_frame
	await create_timer(2.0).timeout
	var match_node := current_scene
	if match_node == null or match_node.fighters.size() != 12:
		push_error("expected 12 fighters, got %s" % (0 if match_node == null else match_node.fighters.size()))
		quit(1)
		return
	var player = match_node.local_player
	if player == null or not player.alive:
		push_error("local player missing")
		quit(1)
		return
	var start: Vector3 = player.global_position
	Input.action_press("move_forward")
	for i in 30:
		await physics_frame
	Input.action_release("move_forward")
	if player.global_position.distance_to(start) < 0.4:
		push_error("player did not move")
		quit(1)
		return
	print("TEAM_OK fighters=", match_node.fighters.size(), " moved=", player.global_position.distance_to(start), " fps=", Engine.get_frames_per_second())
	quit(0)
