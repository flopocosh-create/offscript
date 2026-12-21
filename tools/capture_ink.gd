extends SceneTree

## Captures body ink hits and a wall impact on the practice range.
## Visual check only. This machine has no sound device.


func _initialize() -> void:
	await process_frame
	var game = root.get_node("Game")
	game.mode = game.Mode.RANGE
	game.hero = "Racket"
	var err := change_scene_to_file("res://scenes/match.tscn")
	if err != OK:
		push_error("match failed to open")
		quit(1)
		return
	await process_frame
	await create_timer(1.1).timeout
	var match_node := current_scene
	var player = match_node.local_player
	if player == null:
		push_error("no local player")
		quit(1)
		return
	var dummy: Node3D = null
	for child in match_node.fighters:
		if child != player:
			dummy = child
			break
	if dummy == null:
		push_error("no practice dummy")
		quit(1)
		return
	player.global_position = dummy.global_position + Vector3(0.0, 0.0, 3.4)
	await process_frame
	_aim_at(player, dummy.global_position + Vector3(0.0, 1.2, 0.0))
	await process_frame
	player._fire()
	await process_frame
	await RenderingServer.frame_post_draw
	_save("/tmp/offscript_ink_body.png")
	print("BODY_HP ", dummy.health)
	# Let the close splat fade so the mid-range frame is only the 8 m hit.
	await create_timer(1.0).timeout
	player.global_position = dummy.global_position + Vector3(0.0, 0.0, 8.0)
	await process_frame
	_aim_at(player, dummy.global_position + Vector3(0.0, 1.2, 0.0))
	await process_frame
	player._fire()
	await process_frame
	await RenderingServer.frame_post_draw
	_save("/tmp/offscript_ink_body_mid.png")
	print("BODY_MID_HP ", dummy.health)
	# Cover wall used by the range gunplay check.
	player.global_position = Vector3(-6.0, 0.0, -1.2)
	await process_frame
	_aim_at(player, Vector3(-6.0, 1.5, -4.0))
	await process_frame
	player._fire()
	await process_frame
	await RenderingServer.frame_post_draw
	_save("/tmp/offscript_ink_wall.png")
	print("WALL_AMMO ", player.ammo)
	quit(0)


func _aim_at(player: Node, at: Vector3) -> void:
	var aim: Vector3 = at - player.eye_position()
	var flat := Vector3(aim.x, 0.0, aim.z)
	player.yaw = atan2(-flat.x, -flat.z)
	player.pitch = atan2(aim.y, max(flat.length(), 0.001))
	player._apply_look(0.016)


func _save(path: String) -> void:
	var image := root.get_viewport().get_texture().get_image()
	image.save_png(path)
	print("WROTE ", path)
