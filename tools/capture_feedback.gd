extends SceneTree

## Captures muzzle, hit, reload, and elimination frames on the practice range.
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
	await create_timer(1.2).timeout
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
	player.global_position = dummy.global_position + Vector3(0.0, 0.0, 4.6)
	await process_frame
	_aim_at(player, dummy.global_position + Vector3(0.0, 1.15, 0.0))
	await process_frame
	player._fire()
	await process_frame
	await RenderingServer.frame_post_draw
	_save("/tmp/offscript_feedback_hit.png")
	player.ammo = 4
	player._begin_reload()
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	_save("/tmp/offscript_feedback_reload.png")
	dummy.apply_damage(400.0, player, false)
	await process_frame
	await RenderingServer.frame_post_draw
	_save("/tmp/offscript_feedback_elim.png")
	print("FEEDBACK_CAPTURE dummy_alive=", dummy.alive, " ammo=", player.ammo)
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
