extends SceneTree

## Fires at a practice dummy and saves the frame while the hit effect is alive.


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
	player.global_position = dummy.global_position + Vector3(0.0, 0.0, 6.5)
	await process_frame
	var aim: Vector3 = dummy.global_position + Vector3(0.0, 1.15, 0.0) - player.eye_position()
	var flat := Vector3(aim.x, 0.0, aim.z)
	player.yaw = atan2(-flat.x, -flat.z)
	player.pitch = atan2(aim.y, max(flat.length(), 0.001))
	player._apply_look(0.016)
	await process_frame
	player._fire()
	await process_frame
	var image := root.get_viewport().get_texture().get_image()
	var path := "/tmp/offscript_range_hit.png"
	image.save_png(path)
	print("HIT_CAPTURE ", path, " ammo=", player.ammo, " dummy_hp=", dummy.health)
	quit(0)
