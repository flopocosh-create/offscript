extends SceneTree

func _initialize() -> void:
	await process_frame
	await create_timer(1.0).timeout
	get_root().get_node("Game").join_lan("127.0.0.1")
	await create_timer(5.0).timeout
	if current_scene != null and current_scene.local_player != null:
		current_scene.local_player.global_position += Vector3(2.5, 0, 0)
	await create_timer(1.0).timeout
	var match_node := current_scene
	if match_node == null:
		print("LAN_CLIENT_FAIL no scene")
		quit(1)
		return
	print("LAN_CLIENT fighters=", match_node.fighters.size(), " waiting=", match_node.waiting_for_peer, " status=", match_node.status_text, " player=", match_node.local_player != null)
	quit(0 if match_node.local_player != null and match_node.fighters.size() >= 2 else 1)
