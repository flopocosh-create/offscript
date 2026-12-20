extends SceneTree

func _initialize() -> void:
	var err := change_scene_to_file("res://scenes/match.tscn")
	if err != OK:
		push_error("match failed to load")
		quit(1)
		return
	await process_frame
	await create_timer(12.0).timeout
	var match_node := current_scene
	var player = match_node.local_player
	var rival = null
	for fighter in match_node.fighters:
		if fighter != player:
			rival = fighter
	print("SIM player_hp=", player.health, " player_alive=", player.alive, " player_kills=", player.kills, " player_pos=", player.global_position)
	if rival != null:
		print("SIM rival_hp=", rival.health, " rival_alive=", rival.alive, " rival_kills=", rival.kills, " rival_pos=", rival.global_position, " rival_ammo=", rival.ammo)
	print("SIM feed=", match_node.kill_feed)
	quit(0)
