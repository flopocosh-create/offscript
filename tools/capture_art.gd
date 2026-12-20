extends SceneTree

func _initialize() -> void:
	await process_frame
	var game = root.get_node("Game")
	game.hero = "Racket"
	game.mode = game.Mode.RANGE
	change_scene_to_file("res://scenes/match.tscn")
	await _settle()
	_save("/tmp/offscript_fp_racket.png")
	_hero_shot()
	await process_frame
	await process_frame
	_save("/tmp/offscript_hero_racket.png")
	game.hero = "Patch"
	game.mode = game.Mode.RANGE
	change_scene_to_file("res://scenes/match.tscn")
	await _settle()
	_save("/tmp/offscript_fp_patch.png")
	game.hero = "Static"
	change_scene_to_file("res://scenes/match.tscn")
	await _settle()
	_save("/tmp/offscript_fp_static.png")
	print("CAPTURE_OK")
	quit(0)


func _settle() -> void:
	await process_frame
	await create_timer(1.8).timeout
	for i in 10:
		await process_frame


func _hero_shot() -> void:
	var match_node = current_scene
	var dummy: Node3D = null
	for child in match_node.get_children():
		if child is Node3D and str(child.name).begins_with("Target"):
			dummy = child
			break
	if dummy == null:
		for child in match_node.get_children():
			if child.get("figure") != null or child.find_child("Figure", true, false) != null:
				if child.get("is_local_player") != true:
					dummy = child
					break
	if dummy == null:
		print("NO_DUMMY")
		return
	var cam := Camera3D.new()
	cam.fov = 40.0
	match_node.add_child(cam)
	var aim: Vector3 = dummy.global_position + Vector3(0, 1.05, 0)
	cam.global_position = dummy.global_position + Vector3(1.6, 1.35, 2.4)
	cam.look_at(aim, Vector3.UP)
	cam.current = true
	print("HERO_CAM dummy=", dummy.name, " at ", dummy.global_position)


func _save(path: String) -> void:
	var image := root.get_viewport().get_texture().get_image()
	image.save_png(path)
	print("WROTE ", path)
