extends SceneTree

func _initialize() -> void:
	await process_frame
	change_scene_to_file("res://scenes/main_menu.tscn")
	for i in 8:
		await process_frame
	print("SCENE ", current_scene)
	if current_scene:
		print("CHILDREN ", current_scene.get_child_count())
		for child in current_scene.get_children():
			print(" ", child.name, " ", child.get_class())
	await create_timer(0.8).timeout
	var image := root.get_viewport().get_texture().get_image()
	image.save_png("/tmp/menu_probe.png")
	print("SIZE ", image.get_width(), "x", image.get_height())
	quit(0)
