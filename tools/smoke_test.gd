extends SceneTree

func _initialize() -> void:
	var err := change_scene_to_file("res://scenes/match.tscn")
	if err != OK:
		push_error("Could not open match scene: %s" % err)
		quit(1)
		return
	await process_frame
	await process_frame
	await create_timer(2.5).timeout
	var match_node := current_scene
	if match_node == null:
		push_error("Match scene did not load")
		quit(1)
		return
	var fighters = match_node.get("fighters")
	if fighters == null or fighters.size() < 2:
		push_error("Expected a player and at least one rival")
		quit(1)
		return
	var player = match_node.get("local_player")
	if player == null or not player.alive:
		push_error("Local player missing or not alive")
		quit(1)
		return
	print("SMOKE_OK fighters=", fighters.size(), " health=", player.health, " ammo=", player.ammo)
	quit(0)
