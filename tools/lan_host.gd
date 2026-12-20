extends SceneTree

func _initialize() -> void:
	await process_frame
	get_root().get_node("Game").host_lan()
	await create_timer(7.0).timeout
	var match_node := current_scene
	if match_node == null:
		print("LAN_HOST_FAIL no scene")
		quit(1)
		return
	var rival = null
	for fighter in match_node.fighters:
		if fighter != match_node.local_player:
			rival = fighter
	var moved := false
	if rival != null:
		moved = rival.global_position.distance_to(match_node.world.spawn_points[1]) > 0.4
	print("LAN_HOST fighters=", match_node.fighters.size(), " peer=", match_node.remote_peer_id, " rival_pos=", rival.global_position if rival else Vector3.ZERO, " moved=", moved, " status=", match_node.status_text)
	quit(0 if rival != null and match_node.remote_peer_id > 1 else 1)
