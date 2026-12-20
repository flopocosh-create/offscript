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
	await create_timer(0.8).timeout
	var match_node := current_scene
	if match_node == null or match_node.fighters.size() != 12:
		push_error("expected 12 fighters")
		quit(1)
		return
	for fighter in match_node.fighters:
		fighter.set_physics_process(false)
		if fighter.team == 0:
			fighter.global_position = Vector3(randf_range(-2.0, 2.0), 0.2, randf_range(-2.0, 2.0))
		else:
			fighter.global_position = Vector3(18, 0.2, -18)
	await create_timer(1.2).timeout
	if match_node.team_scores[0] < 1:
		push_error("holding the square did not score, score=%s" % str(match_node.team_scores))
		quit(1)
		return
	if match_node.team_scores[1] != 0:
		push_error("empty team scored")
		quit(1)
		return
	print("CONTROL_OK score=", match_node.team_scores[0])
	quit(0)
