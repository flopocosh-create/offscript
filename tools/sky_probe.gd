extends SceneTree

func _initialize() -> void:
	await process_frame
	var game = root.get_node("Game")
	game.mode = game.Mode.TEAM
	change_scene_to_file("res://scenes/match.tscn")
	await create_timer(1.2).timeout
	var world = current_scene.world
	print("WORLD children ", world.get_child_count())
	var tex = load("res://assets/textures/sky.png")
	print("SKY TEX ", tex)
	for child in world.get_children():
		if child is MeshInstance3D and child.mesh is SphereMesh:
			print("DOME ", child.position, " visible ", child.visible, " mat ", child.material_override)
	quit(0)
