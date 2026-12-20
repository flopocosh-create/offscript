extends SceneTree

func _initialize() -> void:
	await process_frame
	var game = root.get_node("Game")
	game.mode = game.Mode.RANGE
	change_scene_to_file("res://scenes/match.tscn")
	await process_frame
	await create_timer(1.0).timeout
	var player = current_scene.local_player
	var gun = player.view_gun
	print("GUN pos ", gun.position, " rot ", gun.rotation_degrees, " scale ", gun.scale)
	_dump(gun, 0)
	var cam = player.camera
	print("CAM ", cam.global_position, " fov ", cam.fov)
	print("MENU children check later")
	quit(0)

func _dump(node: Node, depth: int) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var aabb := mi.get_aabb()
		print("  ".repeat(depth), mi.name, " aabb ", aabb, " global ", mi.global_position)
	for child in node.get_children():
		_dump(child, depth + 1)
